-- Supplemental verification for Lab 3's connectivity objective.
-- Run against ProjectClearPath after 04-create-external-model.sql.
-- Makes one billable embedding request; does not modify clinical data.

DECLARE @embedding vector(1536) =
    AI_GENERATE_EMBEDDINGS(
        N'Lab 3 SQL connectivity verification.'
        USE MODEL [embedding_openai_text3_small]
    );

IF @embedding IS NULL
    THROW 50003, 'The embedding request returned no vector.', 1;

IF VECTORPROPERTY(@embedding, 'Dimensions') <> 1536
    THROW 50004, 'Expected a 1536-dimensional embedding.', 1;

SELECT
    N'embedding_openai_text3_small' AS ExternalModelName,
    VECTORPROPERTY(@embedding, 'Dimensions') AS Dimensions,
    VECTORPROPERTY(@embedding, 'BaseType') AS BaseType;
