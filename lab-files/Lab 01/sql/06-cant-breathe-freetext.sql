-- Lab 1, Task 3, Example 2, step 5 (PDF page 9).
-- Run against ProjectClearPath after creating the full-text index.

-- FREETEXT Search: Can't Breathe
SELECT CaseID, ChiefComplaint, Diagnosis
FROM ClinicalCases
WHERE FREETEXT((ChiefComplaint, Symptoms), 'patient cannot breathe struggling to get air');
