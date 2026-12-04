-- Lab 4, Task 2, step 1 (PDF pages 6-7), adapted to validate before insertion.
-- Run against ProjectClearPath after script 01. Calls are billable.
-- Run one loader at a time, without an enclosing transaction.

SET NOCOUNT ON;

IF DB_NAME() <> N'ProjectClearPath'
    THROW 50001, 'Select ProjectClearPath before running this script.', 1;

IF @@TRANCOUNT > 0 OR (2 & @@OPTIONS) = 2
    THROW 50002, 'Use autocommit mode with no active transaction before running this loader.', 1;

DECLARE @caseId int;
DECLARE @caseText nvarchar(max);
DECLARE @embedding vector(1536);
DECLARE @options json = N'{"sql_rest_options":{"retry_count":3}}';
DECLARE @processed int = 0;
DECLARE @started datetime2 = SYSDATETIME();

DECLARE full_case_cursor CURSOR LOCAL FAST_FORWARD FOR
SELECT c.CaseID,
       CONCAT(
           'Patient: ', c.PatientAge, ' year old ', c.Gender, '. ',
           'Chief Complaint: ', c.ChiefComplaint, '. ',
           'Symptoms: ', c.Symptoms, '. ',
           'Medical History: ', c.MedicalHistory, '. ',
           'Diagnosis: ', c.Diagnosis, '. ',
           'Treatment: ', c.TreatmentPlan, '. ',
           'Outcome: ', c.Outcome
       )
FROM dbo.ClinicalCases c
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.ClinicalCaseEmbeddings e
    WHERE e.CaseID = c.CaseID AND e.EmbeddingType = N'FullCase'
)
ORDER BY c.CaseID;

BEGIN TRY
    OPEN full_case_cursor;
    FETCH NEXT FROM full_case_cursor INTO @caseId, @caseText;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @embedding = NULL;
        SET @embedding = AI_GENERATE_EMBEDDINGS(
            @caseText USE MODEL [embedding_openai_text3_small] PARAMETERS @options
        );

        IF @embedding IS NULL
            THROW 50003, 'FullCase generation returned a NULL embedding. No row was inserted for this case.', 1;

        IF VECTORPROPERTY(@embedding, 'Dimensions') <> 1536
            THROW 50004, 'FullCase generation returned an unexpected vector size.', 1;

        INSERT INTO dbo.ClinicalCaseEmbeddings (CaseID, EmbeddingType, CaseEmbedding, ModelUsed)
        VALUES (@caseId, N'FullCase', @embedding, N'text-embedding-3-small');

        SET @processed += 1;
        RAISERROR(N'FullCase: inserted CaseID %d (%d inserted this run).', 10, 1, @caseId, @processed) WITH NOWAIT;

        FETCH NEXT FROM full_case_cursor INTO @caseId, @caseText;
        IF @@FETCH_STATUS = 0
            WAITFOR DELAY '00:00:01';
    END;

    CLOSE full_case_cursor;
    DEALLOCATE full_case_cursor;
END TRY
BEGIN CATCH
    IF CURSOR_STATUS('local', 'full_case_cursor') >= 0
        CLOSE full_case_cursor;
    IF CURSOR_STATUS('local', 'full_case_cursor') >= -1
        DEALLOCATE full_case_cursor;

    PRINT CONCAT('FullCase loader failed at CaseID ', COALESCE(CONVERT(nvarchar(20), @caseId), N'(not fetched)'),
                 '. Previously committed rows are preserved. Resolve the error and rerun this script.');
    THROW;
END CATCH;

SELECT @processed AS InsertedThisRun,
       DATEDIFF(SECOND, @started, SYSDATETIME()) AS ElapsedSeconds;
