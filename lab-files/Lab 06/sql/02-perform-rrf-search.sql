-- Lab 6, Task 2, step 1 (PDF page 10). Run against ProjectClearPath.
-- Requires script 01. Makes one billable embedding request.

DECLARE @ClinicalQuery nvarchar(4000) =
    'Patient: 58 year old male
     Chief Complaint: Chest tightness and shortness of breath on exertion
     Symptoms: Progressive dyspnea, mild chest pressure, fatigue, occasional palpitations
     Medical History: Type 2 diabetes, hypertension, 30 pack-year smoking history';

DECLARE @Keywords nvarchar(4000) =
    '"chest tightness" OR "shortness of breath" OR "dyspnea"
     OR "chest pressure" OR "fatigue" OR "palpitations"
     OR "diabetes" OR "hypertension"';

EXECUTE dbo.usp_RRFSearchClinicalCases
    @QueryText = @ClinicalQuery,
    @KeywordSearch = @Keywords,
    @TopN = 10,
    @EmbeddingType = N'FullCase',
    @VectorWeight = 0.6,
    @KeywordWeight = 0.4,
    @RRF_K = 60;
