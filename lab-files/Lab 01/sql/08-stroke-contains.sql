-- Lab 1, Task 3, Example 3, step 7 (PDF page 9).
-- Run against ProjectClearPath after creating the full-text index.

-- Full-Text Search: Stroke
SELECT CaseID, ChiefComplaint, Diagnosis
FROM ClinicalCases
WHERE CONTAINS(Diagnosis, '"stroke" OR "cerebral infarction"');
