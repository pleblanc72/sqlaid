-- Lab 1, Task 3, Example 3, step 6 (PDF page 9).
-- Run against ProjectClearPath.

-- LIKE Search: Stroke
SELECT CaseID, ChiefComplaint, Diagnosis
FROM ClinicalCases
WHERE Diagnosis LIKE '%stroke%';
