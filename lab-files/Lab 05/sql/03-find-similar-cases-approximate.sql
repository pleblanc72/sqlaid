-- Lab 5, Task 3, step 1 (PDF pages 8-9). Run against ProjectClearPath.
-- Makes one billable embedding request; compare its execution plan with script 02.

DECLARE @new_case nvarchar(max) =
    'Patient: 65 year old male
     Chief Complaint: Crushing chest pain
     Symptoms: Pain radiating to jaw and left arm, severe sweating, nausea, shortness of breath
     Medical History: High blood pressure, high cholesterol, former smoker';

DECLARE @query_vector vector(1536) = AI_GENERATE_EMBEDDINGS(
    @new_case
    USE MODEL [embedding_openai_text3_small]
);

SELECT TOP 5 WITH APPROXIMATE
    c.CaseID,
    c.PatientAge,
    c.Gender,
    c.ChiefComplaint,
    c.Diagnosis,
    c.Severity,
    c.TreatmentPlan,
    1 - s.distance AS Similarity
FROM VECTOR_SEARCH(
    TABLE = dbo.ClinicalCaseEmbeddings AS t,
    COLUMN = CaseEmbedding,
    SIMILAR_TO = @query_vector,
    METRIC = 'cosine'
) AS s
INNER JOIN dbo.ClinicalCases c ON t.CaseID = c.CaseID
WHERE t.EmbeddingType = 'FullCase' AND Gender = 'Male'
ORDER BY s.distance ASC;
