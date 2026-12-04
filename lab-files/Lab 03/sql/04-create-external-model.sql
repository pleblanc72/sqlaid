-- Lab 3, Task 2, steps 1-6 (PDF pages 7-8), using the deployed resource endpoint.
-- Run against ProjectClearPath after 02-create-api-key-credential.sql.

IF DB_NAME() <> N'ProjectClearPath'
    THROW 50001, 'Select ProjectClearPath before running this script.', 1;

CREATE EXTERNAL MODEL [embedding_openai_text3_small]
WITH (
    LOCATION = 'https://aoai-vector-lab-pleblanc-20261020.openai.azure.com/openai/deployments/text-embedding-3-small/embeddings?api-version=2024-02-01',
    API_FORMAT = 'Azure OpenAI',
    MODEL_TYPE = EMBEDDINGS,
    MODEL = 'text-embedding-3-small',
    CREDENTIAL = [https://aoai-vector-lab-pleblanc-20261020.openai.azure.com]
);
