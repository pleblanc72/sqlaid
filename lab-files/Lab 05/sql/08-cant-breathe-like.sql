-- Lab 5, Task 5, Example 2 (PDF page 12). Run against ProjectClearPath.
-- Read-only text search; no model call.

SELECT CaseID, ChiefComplaint, Diagnosis
FROM ClinicalCases
WHERE Symptoms LIKE '%can%t breathe%'
   OR ChiefComplaint LIKE '%can%t breathe%';
