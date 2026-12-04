-- Lab 1, Task 2, step 3 (PDF pages 7-8).
-- Run against ProjectClearPath after 01-create-fulltext-catalog.sql.

CREATE FULLTEXT INDEX ON [dbo].[ClinicalCases]
(
    [ChiefComplaint]     LANGUAGE 1033,
    [Symptoms]           LANGUAGE 1033,
    [MedicalHistory]     LANGUAGE 1033,
    [Diagnosis]          LANGUAGE 1033,
    [TreatmentPlan]      LANGUAGE 1033,
    [Outcome]            LANGUAGE 1033
)
KEY INDEX PK_ClinicalCases -- your clustered primary key
ON ClinicalCasesFTCatalog
WITH STOPLIST = SYSTEM,
CHANGE_TRACKING AUTO;
