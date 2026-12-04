-- Lab 4, Task 2, step 2 (PDF pages 7-8), with a missing-case check.
-- Run against ProjectClearPath after script 02. Read-only.

IF DB_NAME() <> N'ProjectClearPath'
    THROW 50001, 'Select ProjectClearPath before running this script.', 1;

SELECT
    'Embeddings Summary' AS Report,
    COUNT(*) AS TotalEmbeddings,
    COUNT(DISTINCT CaseID) AS UniqueCases,
    COUNT(DISTINCT EmbeddingType) AS EmbeddingTypes,
    MIN(CreatedDate) AS FirstEmbedding,
    MAX(CreatedDate) AS LastEmbedding
FROM dbo.ClinicalCaseEmbeddings
WHERE EmbeddingType = N'FullCase';

SELECT c.CaseID AS MissingFullCaseID
FROM dbo.ClinicalCases c
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.ClinicalCaseEmbeddings e
    WHERE e.CaseID = c.CaseID AND e.EmbeddingType = N'FullCase'
)
ORDER BY c.CaseID;

IF EXISTS (
    SELECT 1
    FROM dbo.ClinicalCases c
    WHERE NOT EXISTS (
        SELECT 1
        FROM dbo.ClinicalCaseEmbeddings e
        WHERE e.CaseID = c.CaseID AND e.EmbeddingType = N'FullCase'
    )
)
    THROW 50005, 'FullCase embeddings are incomplete. Resolve the missing cases before continuing.', 1;

IF EXISTS (
    SELECT 1
    FROM dbo.ClinicalCaseEmbeddings
    WHERE EmbeddingType = N'FullCase'
      AND (CaseEmbedding IS NULL OR VECTORPROPERTY(CaseEmbedding, 'Dimensions') <> 1536)
)
    THROW 50006, 'FullCase embeddings contain an invalid vector.', 1;
