-- Lab 5, Task 5, Example 1 (PDF page 12). Run against ProjectClearPath.
-- Requires script 04. Makes one billable embedding request.

EXEC dbo.usp_FindSimilarClinicalCases
    @CaseText = 'patient presenting with heart attack symptoms';
