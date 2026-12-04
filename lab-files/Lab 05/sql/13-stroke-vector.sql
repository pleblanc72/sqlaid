-- Lab 5, Task 5, Example 3 (PDF page 13). Run against ProjectClearPath.
-- Requires script 04. Makes one billable embedding request.

EXEC dbo.usp_FindSimilarClinicalCases
    @CaseText = 'patient showing signs of stroke or brain attack';
