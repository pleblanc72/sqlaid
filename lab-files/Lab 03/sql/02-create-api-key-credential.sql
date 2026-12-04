-- Lab 3, Task 1, step 5 (PDF page 6), adapted for API-key authentication.
-- Run against ProjectClearPath after 01-create-database-master-key.sql.
-- Replace the placeholder in an UNSAVED query window only. Never save a real key.

IF DB_NAME() <> N'ProjectClearPath'
    THROW 50001, 'Select ProjectClearPath before running this script.', 1;

DECLARE @apiKey nvarchar(256) = N'<YOUR_AZURE_OPENAI_API_KEY>';

IF @apiKey LIKE N'<%>' OR LEN(@apiKey) = 0
    THROW 50002, 'Supply the Azure OpenAI resource API key in an unsaved query window.', 1;

DECLARE @secret nvarchar(max) =
    N'{"api-key":"' + STRING_ESCAPE(@apiKey, 'json') + N'"}';

-- Credential DDL requires a literal secret, so construct it without printing it.
DECLARE @sql nvarchar(max) =
    N'CREATE DATABASE SCOPED CREDENTIAL
        [https://aoai-vector-lab-pleblanc-20261020.openai.azure.com]
      WITH IDENTITY = ''HTTPEndpointHeaders'',
           SECRET = N''' + REPLACE(@secret, N'''', N'''''') + N''';';

EXEC sys.sp_executesql @sql;
