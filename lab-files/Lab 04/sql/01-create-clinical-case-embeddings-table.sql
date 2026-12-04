-- Lab 4, Task 1, step 4 (PDF pages 5-6). Run against ProjectClearPath.
-- Existing embeddings are never dropped automatically.

IF DB_NAME() <> N'ProjectClearPath'
    THROW 50001, 'Select ProjectClearPath before running this script.', 1;

IF OBJECT_ID(N'dbo.ClinicalCaseEmbeddings', N'U') IS NOT NULL
    THROW 50002, 'ClinicalCaseEmbeddings already exists. Skip creation and inspect the existing table.', 1;

CREATE TABLE dbo.ClinicalCaseEmbeddings (
    EmbeddingID int IDENTITY(1,1) PRIMARY KEY,
    CaseID int NOT NULL,
    EmbeddingType nvarchar(50) NOT NULL
        CONSTRAINT CHK_EmbeddingType CHECK (
            EmbeddingType IN ('FullCase', 'SymptomsOnly', 'DiagnosisOnly', 'TreatmentOnly', 'OutcomeOnly')
        ),
    CaseEmbedding vector(1536) NOT NULL,
    ModelUsed nvarchar(100) NOT NULL DEFAULT 'text-embedding-3-small',
    CreatedDate datetime2 NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_ClinicalCaseEmbeddings_ClinicalCases
        FOREIGN KEY (CaseID) REFERENCES dbo.ClinicalCases(CaseID)
        ON DELETE CASCADE,
    CONSTRAINT UQ_CaseID_EmbeddingType UNIQUE (CaseID, EmbeddingType),
    INDEX IX_ClinicalCaseEmbeddings_CaseID (CaseID),
    INDEX IX_ClinicalCaseEmbeddings_EmbeddingType (EmbeddingType)
);
