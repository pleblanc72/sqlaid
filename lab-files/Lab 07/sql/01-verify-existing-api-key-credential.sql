-- Lab 7, Task 1, steps 10-11 (PDF page 6), adapted for the existing API-key setup.
-- Run against ProjectClearPath. Reuse the Lab 3 credential; do not create a duplicate.
-- This checks metadata only, not key validity or chat-deployment availability.

IF DB_NAME() <> N'ProjectClearPath'
    THROW 50001, 'Select ProjectClearPath before running this script.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_scoped_credentials
    WHERE name = N'https://aoai-vector-lab-pleblanc-20261020.openai.azure.com'
)
    THROW 50002, 'The Lab 3 credential was not found or is not visible. Complete or verify Lab 3 first.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_scoped_credentials
    WHERE name = N'https://aoai-vector-lab-pleblanc-20261020.openai.azure.com'
      AND credential_identity = N'HTTPEndpointHeaders'
)
    THROW 50003, 'The existing credential is not configured for the expected API-key header authentication.', 1;

SELECT name, credential_identity
FROM sys.database_scoped_credentials
WHERE name = N'https://aoai-vector-lab-pleblanc-20261020.openai.azure.com';
