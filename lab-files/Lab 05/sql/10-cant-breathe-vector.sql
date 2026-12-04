-- Lab 5, Task 5, Example 2 (PDF pages 12-13). Run against ProjectClearPath.
-- Requires script 04. Makes one billable embedding request.

EXEC dbo.usp_FindSimilarClinicalCases
    @CaseText = 'patient cannot breathe struggling to get air';
