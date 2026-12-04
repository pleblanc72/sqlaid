-- Lab 7, Task 1, steps 12-13 (PDF pages 6-10), using the existing resource URL.
-- Run against ProjectClearPath after script 01.
-- Creates or replaces the procedure; does not execute it or deploy gpt-5.1.

CREATE OR ALTER PROCEDURE dbo.usp_ClearPath_RAG_Search
    @PatientDescription nvarchar(4000),
    @KeywordSearch nvarchar(4000),
    @TopN int = 5,
    @EmbeddingType nvarchar(50) = N'FullCase',
    @VectorWeight float = 0.6,
    @KeywordWeight float = 0.4,
    @RRF_K int = 60
AS
BEGIN
    SET NOCOUNT ON;

    CREATE TABLE #SimilarCases (
        CaseID int,
        PatientAge int,
        Gender nvarchar(10),
        ChiefComplaint nvarchar(1000),
        Diagnosis nvarchar(500),
        Severity nvarchar(100),
        TreatmentPlan nvarchar(1000),
        VectorDistance float,
        KeywordScore int,
        HybridScore float
    );

    INSERT INTO #SimilarCases
    EXEC dbo.usp_RRFSearchClinicalCases
        @QueryText = @PatientDescription,
        @KeywordSearch = @KeywordSearch,
        @TopN = @TopN,
        @EmbeddingType = @EmbeddingType,
        @VectorWeight = @VectorWeight,
        @KeywordWeight = @KeywordWeight,
        @RRF_K = @RRF_K;

    DECLARE @CasesContext nvarchar(max) = '';

    SELECT @CasesContext = @CasesContext +
        'Case ' + CAST(ROW_NUMBER() OVER (ORDER BY HybridScore DESC)
                    AS nvarchar(10)) + ':' + CHAR(13) +
        '  Age: ' + CAST(PatientAge AS nvarchar(10)) + CHAR(13) +
        '  Gender: ' + ISNULL(Gender, 'Unknown') + CHAR(13) +
        '  Chief Complaint: ' + ISNULL(ChiefComplaint, 'N/A') + CHAR(13) +
        '  Diagnosis: ' + ISNULL(Diagnosis, 'N/A') + CHAR(13) +
        '  Severity: ' + ISNULL(Severity, 'N/A') + CHAR(13) +
        '  Treatment Plan: ' + ISNULL(TreatmentPlan, 'N/A') + CHAR(13) +
        '  Hybrid Score: ' + CAST(ROUND(HybridScore, 4) AS nvarchar(20)) + CHAR(13) + CHAR(13)
    FROM #SimilarCases
    ORDER BY HybridScore DESC;

    DECLARE @SystemPrompt nvarchar(max) =
        'You are a clinical decision support assistant for the ClearPath system. ' +
        'Based on the similar cases retrieved from the database, provide a concise ' +
        'clinical summary and suggest possible diagnostic pathways for the new patient. ' +
        'Do not make a definitive diagnosis. Always recommend physician review.';

    DECLARE @UserPrompt nvarchar(max) =
        'New Patient Description: ' + @PatientDescription + CHAR(13) + CHAR(13) +
        'Similar Cases Retrieved from ClearPath Database: ' + CHAR(13) +
        @CasesContext +
        'Based on these similar cases, provide a clinical summary and ' +
        'suggested next steps for the clinician to consider.';

    DECLARE @Payload nvarchar(max);

    SET @Payload = JSON_OBJECT(
        'model': 'gpt-5.1',
        'messages': JSON_ARRAY(
            JSON_OBJECT('role': 'system', 'content': @SystemPrompt),
            JSON_OBJECT('role': 'user', 'content': @UserPrompt)
        ),
        'max_completion_tokens': 4000
    );

    DECLARE @Response nvarchar(max);

    EXEC sp_invoke_external_rest_endpoint
        @url = 'https://aoai-vector-lab-pleblanc-20261020.openai.azure.com/openai/v1/chat/completions',
        @method = 'POST',
        @credential = [https://aoai-vector-lab-pleblanc-20261020.openai.azure.com],
        @payload = @Payload,
        @timeout = 230,
        @response = @Response OUTPUT;

    DECLARE @ClinicalSummary nvarchar(max);

    SELECT @ClinicalSummary = [content]
    FROM OPENJSON(@Response, '$.result.choices')
    WITH ([content] nvarchar(max) '$.message.content');

    SELECT
        CaseID,
        PatientAge,
        Gender,
        ChiefComplaint,
        Diagnosis,
        Severity,
        TreatmentPlan,
        VectorDistance,
        KeywordScore,
        ROUND(HybridScore, 4) AS HybridScore
    FROM #SimilarCases
    ORDER BY HybridScore DESC;

    SELECT @ClinicalSummary AS ClinicalSummary;

    DROP TABLE #SimilarCases;
END;
GO
