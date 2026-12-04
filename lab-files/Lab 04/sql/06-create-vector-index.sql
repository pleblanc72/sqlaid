-- Lab 4, Task 4, step 1 (PDF pages 9-10).
-- Run against ProjectClearPath only after script 05 succeeds.

IF DB_NAME() <> N'ProjectClearPath'
    THROW 50001, 'Select ProjectClearPath before running this script.', 1;

IF EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.ClinicalCaseEmbeddings')
      AND name = N'clinical_case_vector_index'
)
    THROW 50002, 'The vector index already exists. Do not recreate it just to replay the lab.', 1;

IF EXISTS (
    SELECT 1
    FROM dbo.ClinicalCases c
    CROSS JOIN (VALUES (N'FullCase'), (N'SymptomsOnly')) required(EmbeddingType)
    WHERE NOT EXISTS (
        SELECT 1
        FROM dbo.ClinicalCaseEmbeddings e
        WHERE e.CaseID = c.CaseID AND e.EmbeddingType = required.EmbeddingType
    )
)
    THROW 50005, 'Finish both embedding strategies and run script 05 before creating the index.', 1;

IF (SELECT COUNT(*) FROM dbo.ClinicalCaseEmbeddings WHERE CaseEmbedding IS NOT NULL) < 100
    THROW 50008, 'At least 100 non-NULL vectors are required to create the vector index.', 1;

CREATE VECTOR INDEX clinical_case_vector_index
ON dbo.ClinicalCaseEmbeddings (CaseEmbedding)
WITH (METRIC = 'cosine');
