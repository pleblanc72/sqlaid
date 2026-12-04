-- Lab 6, Task 3, step 2 (PDF page 11). Run against ProjectClearPath.
-- Requires script 01. Makes one billable embedding request.

DECLARE @CompareQuery2 nvarchar(4000) =
    'Patient: 45 year old female
     Chief Complaint: Severe abdominal pain
     Symptoms: Right lower quadrant pain, fever, nausea, rebound tenderness
     Medical History: No prior surgeries, no known allergies';

DECLARE @CompareKeywords nvarchar(4000) =
    '"abdominal pain" OR "fever" OR "nausea"
     OR "rebound tenderness" OR "appendicitis"';

EXECUTE dbo.usp_RRFSearchClinicalCases
    @QueryText = @CompareQuery2,
    @KeywordSearch = @CompareKeywords,
    @TopN = 10,
    @EmbeddingType = N'FullCase',
    @VectorWeight = 0.6,
    @KeywordWeight = 0.4,
    @RRF_K = 60;
