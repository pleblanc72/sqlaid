-- Lab 5, Task 5, Example 3 (PDF page 13). Run against ProjectClearPath.
-- Read-only text search; no model call.

SELECT CaseID, ChiefComplaint, Diagnosis
FROM ClinicalCases
WHERE Diagnosis LIKE '%stroke%';
