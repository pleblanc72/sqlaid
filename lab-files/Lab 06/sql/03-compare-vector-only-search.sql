-- Lab 6, Task 3, step 1 (PDF pages 10-11). Run against ProjectClearPath.
-- Makes one billable embedding request. Compare with script 04.

DECLARE @CompareQuery nvarchar(4000) =
    'Patient: 45 year old female
     Chief Complaint: Severe abdominal pain
     Symptoms: Right lower quadrant pain, fever, nausea, rebound tenderness
     Medical History: No prior surgeries, no known allergies';

DECLARE @CompareVector vector(1536) = AI_GENERATE_EMBEDDINGS(
    CAST(@CompareQuery AS nvarchar(4000))
    USE MODEL [embedding_openai_text3_small]
);

SELECT TOP 10
    c.CaseID,
    c.ChiefComplaint,
    c.Diagnosis,
    c.Severity,
    1 - VECTOR_DISTANCE('cosine', e.CaseEmbedding, @CompareVector) AS Similarity
FROM dbo.ClinicalCaseEmbeddings e
INNER JOIN dbo.ClinicalCases c ON e.CaseID = c.CaseID
WHERE e.EmbeddingType = 'FullCase'
ORDER BY VECTOR_DISTANCE('cosine', e.CaseEmbedding, @CompareVector) ASC;
