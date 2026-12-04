-- Lab 1, Task 3, Example 2, step 4 (PDF page 9).
-- Run against ProjectClearPath.

-- LIKE Search: Can't Breathe
SELECT CaseID, ChiefComplaint, Diagnosis
FROM ClinicalCases
WHERE Symptoms LIKE '%can%t breathe%'
   OR ChiefComplaint LIKE '%can%t breathe%';
