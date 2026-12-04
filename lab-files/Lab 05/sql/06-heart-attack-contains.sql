-- Lab 5, Task 5, Example 1 (PDF page 12). Run against ProjectClearPath.
-- Requires the Lab 1 full-text index. No model call.

SELECT CaseID, ChiefComplaint, Diagnosis
FROM ClinicalCases
WHERE CONTAINS((ChiefComplaint, Symptoms), '"heart attack"');
