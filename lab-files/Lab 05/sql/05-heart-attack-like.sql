-- Lab 5, Task 5, Example 1 (PDF pages 11-12). Run against ProjectClearPath.
-- Read-only text search; no model call.

SELECT CaseID, ChiefComplaint, Diagnosis
FROM ClinicalCases
WHERE ChiefComplaint LIKE '%heart attack%'
   OR Symptoms LIKE '%heart attack%';
