-- Lab 1, Task 3, Example 1, step 2 (PDF page 8).
-- Run against ProjectClearPath after creating the full-text index.

-- Full-Text Search: Heart Attack
SELECT CaseID, ChiefComplaint, Diagnosis
FROM ClinicalCases
WHERE CONTAINS((ChiefComplaint, Symptoms), '"heart attack"');
