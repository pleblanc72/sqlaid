-- Lab 4, Task 3, step 2 (PDF page 9), with coverage and vector checks.
-- Run against ProjectClearPath after script 04. Read-only.

IF DB_NAME() <> N'ProjectClearPath'
    THROW 50001, 'Select ProjectClearPath before running this script.', 1;

SELECT
    'Embeddings Summary' AS Report,
    EmbeddingType,
    COUNT(*) AS TotalEmbeddings,
    COUNT(DISTINCT CaseID) AS UniqueCases,
    COUNT(DISTINCT EmbeddingType) AS EmbeddingTypes,
    MIN(CreatedDate) AS FirstEmbedding,
    MAX(CreatedDate) AS LastEmbedding
FROM dbo.ClinicalCaseEmbeddings
GROUP BY EmbeddingType;

SELECT c.CaseID, required.EmbeddingType AS MissingEmbeddingType
FROM dbo.ClinicalCases c
CROSS JOIN (VALUES (N'FullCase'), (N'SymptomsOnly')) required(EmbeddingType)
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.ClinicalCaseEmbeddings e
    WHERE e.CaseID = c.CaseID AND e.EmbeddingType = required.EmbeddingType
)
ORDER BY c.CaseID, required.EmbeddingType;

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
    THROW 50005, 'Embeddings are incomplete. Resolve the missing case/type pairs before creating the index.', 1;

IF EXISTS (
    SELECT 1
    FROM dbo.ClinicalCaseEmbeddings
    WHERE CaseEmbedding IS NULL
       OR VECTORPROPERTY(CaseEmbedding, 'Dimensions') <> 1536
       OR ModelUsed <> N'text-embedding-3-small'
)
    THROW 50006, 'An embedding has an invalid vector or unexpected model.', 1;

IF EXISTS (
    SELECT CaseID, EmbeddingType
    FROM dbo.ClinicalCaseEmbeddings
    GROUP BY CaseID, EmbeddingType
    HAVING COUNT(*) > 1
)
    THROW 50007, 'Duplicate case/type pairs were found.', 1;
