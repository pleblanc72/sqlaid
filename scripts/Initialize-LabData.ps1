[CmdletBinding()]
param(
    [string]$ServerInstance = 'sqlaiad-pleblanc-20261020.database.windows.net',
    [string]$DatabaseName = 'ProjectClearPath',
    [string]$CsvPath = (Join-Path $PSScriptRoot '..\data\ClinicalCases (2).csv')
)

$ErrorActionPreference = 'Stop'
Import-Module SqlServer -MinimumVersion 22.0.0

$rows = @(Import-Csv -LiteralPath $CsvPath -Encoding utf8)
if ($rows.Count -eq 0) {
    throw 'The clinical case CSV is empty.'
}

$columns = @(
    'CaseID', 'PatientAge', 'Gender', 'ChiefComplaint', 'Symptoms',
    'MedicalHistory', 'Diagnosis', 'TreatmentPlan', 'Outcome', 'Severity',
    'LengthOfStay', 'CostOfCare', 'CreatedDate', 'UpdatedDate'
)
$differences = Compare-Object -ReferenceObject $columns -DifferenceObject @($rows[0].PSObject.Properties.Name)
if ($differences) {
    throw "Unexpected CSV columns: $($differences | Out-String)"
}

foreach ($row in $rows) {
    if ([string]::IsNullOrWhiteSpace($row.UpdatedDate)) {
        $row.UpdatedDate = $null
    }
}
$json = ConvertTo-Json -InputObject $rows -Depth 3 -Compress

$query = @'
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF OBJECT_ID(N'dbo.ClinicalCases', N'U') IS NOT NULL
    THROW 50001, 'dbo.ClinicalCases already exists. No existing data was changed.', 1;

DECLARE @cases nvarchar(max) = N'__CLINICAL_CASES_JSON__';
DECLARE @expected int = (SELECT COUNT(*) FROM OPENJSON(@cases));

BEGIN TRY
    BEGIN TRANSACTION;

    CREATE TABLE dbo.ClinicalCases (
        CaseID int NOT NULL CONSTRAINT PK_ClinicalCases PRIMARY KEY CLUSTERED,
        PatientAge int NOT NULL,
        Gender nvarchar(50) NOT NULL,
        ChiefComplaint nvarchar(max) NOT NULL,
        Symptoms nvarchar(max) NOT NULL,
        MedicalHistory nvarchar(max) NOT NULL,
        Diagnosis nvarchar(max) NOT NULL,
        TreatmentPlan nvarchar(max) NOT NULL,
        Outcome nvarchar(max) NOT NULL,
        Severity nvarchar(50) NOT NULL,
        LengthOfStay int NOT NULL,
        CostOfCare decimal(18, 2) NOT NULL,
        CreatedDate datetime2(7) NOT NULL,
        UpdatedDate datetime2(7) NULL
    );

    INSERT INTO dbo.ClinicalCases (
        CaseID, PatientAge, Gender, ChiefComplaint, Symptoms, MedicalHistory,
        Diagnosis, TreatmentPlan, Outcome, Severity, LengthOfStay, CostOfCare,
        CreatedDate, UpdatedDate
    )
    SELECT
        CaseID, PatientAge, Gender, ChiefComplaint, Symptoms, MedicalHistory,
        Diagnosis, TreatmentPlan, Outcome, Severity, LengthOfStay, CostOfCare,
        CreatedDate, UpdatedDate
    FROM OPENJSON(@cases)
    WITH (
        CaseID int,
        PatientAge int,
        Gender nvarchar(50),
        ChiefComplaint nvarchar(max),
        Symptoms nvarchar(max),
        MedicalHistory nvarchar(max),
        Diagnosis nvarchar(max),
        TreatmentPlan nvarchar(max),
        Outcome nvarchar(max),
        Severity nvarchar(50),
        LengthOfStay int,
        CostOfCare decimal(18, 2),
        CreatedDate datetime2(7),
        UpdatedDate datetime2(7)
    );

    IF (SELECT COUNT(*) FROM dbo.ClinicalCases) <> @expected
        THROW 50002, 'Imported row count does not match the CSV.', 1;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT
    DB_NAME() AS DatabaseName,
    COUNT(*) AS ImportedCases,
    MIN(CaseID) AS FirstCaseID,
    MAX(CaseID) AS LastCaseID
FROM dbo.ClinicalCases;
'@
$query = $query.Replace('__CLINICAL_CASES_JSON__', $json.Replace("'", "''"))

$token = az account get-access-token --resource https://database.windows.net/ --query accessToken --output tsv
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($token)) {
    throw 'Could not obtain an Azure SQL access token. Run az login and confirm the active subscription.'
}

try {
    Invoke-Sqlcmd -ServerInstance $ServerInstance -Database $DatabaseName `
        -AccessToken $token -Encrypt Mandatory -Query $query `
        -DisableVariables -QueryTimeout 120 -AbortOnError -ErrorAction Stop
}
finally {
    Remove-Variable token
}
