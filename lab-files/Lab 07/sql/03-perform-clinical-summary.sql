-- Lab 7, Task 3, step 1 (PDF page 11). Run against ProjectClearPath.
-- STOP: requires a ready chat deployment named gpt-5.1 in the configured resource.
-- Requires script 02 and Lab 6's RRF procedure.
-- Makes billable embedding and chat requests; does not update clinical data.

EXEC dbo.usp_ClearPath_RAG_Search
    @PatientDescription = '58 year old male presenting with chest tightness,
    shortness of breath, and pain radiating to the left arm over the past 24 hours.',
    @KeywordSearch = '"chest tightness" OR "shortness of breath" OR "chest pain"';
