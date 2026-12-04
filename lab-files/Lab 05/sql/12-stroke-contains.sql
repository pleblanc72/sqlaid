-- Lab 5, Task 5, Example 3 (PDF page 13). Run against ProjectClearPath.
-- Requires the Lab 1 full-text index. No model call.

SELECT CaseID, ChiefComplaint, Diagnosis
FROM ClinicalCases
WHERE CONTAINS(Diagnosis, '"stroke" OR "cerebral infarction"');
