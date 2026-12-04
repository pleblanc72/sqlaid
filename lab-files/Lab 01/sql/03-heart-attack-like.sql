-- Lab 1, Task 3, Example 1, step 1 (PDF page 8).
-- Run against ProjectClearPath.

-- LIKE Search: Heart Attack
SELECT CaseID, ChiefComplaint, Diagnosis
FROM ClinicalCases
WHERE ChiefComplaint LIKE '%heart attack%'
   OR Symptoms LIKE '%heart attack%';
