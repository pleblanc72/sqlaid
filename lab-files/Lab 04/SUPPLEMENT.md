# Lab 4 supplement: generate, validate, then insert

**VS Code alternative:** Open the [Lab 4 SQL notebook](./notebook/lab-04.ipynb) with the SQL Server extension's **MSSQL** kernel and select `ProjectClearPath`. It includes all numbered scripts with guidance before each cell. Run one cell at a time, not Run All; inspect existing objects before creation and run only one embedding loader at a time. The same prerequisites, validation, and billable-request cautions below apply.

Use this supplement alongside the [original Lab 4 PDF](./Lab%2004%20-%20SQLAI%20-%20Generating%20Embeddings.pdf). The original PDF is unchanged.

## Student execution only

These files have been prepared for the student walkthrough. Preparing them does not create the embeddings table, generate vectors, or create the vector index. No Lab 4 SQL was executed as part of preparing these files.

Connect to `sqlaiad-pleblanc-20261020.database.windows.net` using Microsoft Entra authentication and select `ProjectClearPath`. Complete the [Lab 3 configuration and connectivity check](../Lab%2003/SUPPLEMENT.md) first.

Run the files below individually, in numeric order. Stop on an error and keep the case ID and original error message for troubleshooting. Do not run all the files as one combined batch.

## Script order

| Order | Script | Original location | Expected behavior |
| --- | --- | --- | --- |
| 01 | [Create embedding table](./sql/01-create-clinical-case-embeddings-table.sql) | Task 1, step 4, pages 5-6 | Creates `dbo.ClinicalCaseEmbeddings` with `CaseEmbedding VECTOR(1536) NOT NULL`. Refuses to overwrite an existing table. |
| 02 | [Generate FullCase embeddings](./sql/02-generate-full-case-embeddings.sql) | Task 2, step 1, pages 6-7 | Generates, validates, and inserts one missing FullCase embedding at a time. Billable. |
| 03 | [Verify FullCase embeddings](./sql/03-verify-full-case-embeddings.sql) | Task 2, step 2, pages 7-8 | Read-only summary and missing-case checks. Expect 207 FullCase rows for the supplied dataset and no missing case IDs. |
| 04 | [Generate SymptomsOnly embeddings](./sql/04-generate-symptoms-only-embeddings.sql) | Task 3, step 1, pages 8-9 | Generates, validates, and inserts one missing SymptomsOnly embedding at a time. Billable. |
| 05 | [Verify both strategies](./sql/05-verify-all-embeddings.sql) | Task 3, step 2, page 9 | Read-only summary, missing case/type pairs, model, vector, and duplicate checks. |
| 06 | [Create vector index](./sql/06-create-vector-index.sql) | Task 4, step 1, pages 9-10 | Creates the cosine vector index after both strategies are complete and script 05 succeeds. |

The scripts derive coverage from the current source table rather than hard-coding 207. If the source dataset changes, expected counts change with it.

## What changed from the PDF

### Keep the original fields and embedding strategies

No source columns have been removed.

- `FullCase`: PatientAge, Gender, ChiefComplaint, Symptoms, MedicalHistory, Diagnosis, TreatmentPlan, and Outcome, with the same narrative labels and order as the PDF.
- `SymptomsOnly`: ChiefComplaint and Symptoms, with the same narrative labels and order as the PDF.

The table name, columns, model name, unique case/type constraint, and `FullCase` / `SymptomsOnly` values remain compatible with later labs. No new `ClinicalPresentation` strategy has been introduced.

### Keep the final vector column NOT NULL

The PDF inserts the embedding function's result directly into the final table. Direct embedding calls in INSERT statements are supported, but the adapted scripts separate the stages to improve validation and failure reporting:

1. Select a case that does not already have the requested embedding type.
2. Build its original narrative.
3. Generate the vector into a local `VECTOR(1536)` variable.
4. Reject a NULL result and verify the dimensions. An incompatible vector assignment also raises an error rather than silently changing its dimensions.
5. Insert only the validated variable.

The destination column remains `NOT NULL`. There is no insert-NULL-then-delete cleanup, no fabricated fallback vector, and no silent skipping of failed cases.

### Preserve completed work and surface failures

- Script 01 no longer drops an existing table. If it already exists, inspect it and continue only if its schema matches this lab.
- Scripts 02 and 04 skip case/type pairs already stored, so a retry does not regenerate completed embeddings.
- Each successful insert commits independently in the required autocommit mode. The loaders refuse to run inside an existing transaction or with implicit transactions enabled.
- On failure, the loader prints the current case ID and strategy, closes its cursor, and rethrows the original SQL error. It stops rather than claiming that the load completed.
- After resolving the failure, rerun the same generation script. Previously committed pairs remain present and are skipped.
- Run only one loader at a time. Do not edit source cases during loading. The unique constraint remains the final protection against duplicate pairs.
- Existing rows are not automatically refreshed when source text changes; updating source cases requires a separate, deliberate regeneration workflow.

### Bounded retries and conservative pacing

The generation scripts request up to three built-in retries for eligible transient HTTP failures through `sql_rest_options.retry_count`. The option applies to these calls and does not alter the Lab 3 external-model configuration.

There is a one-second pause between cases, in addition to model-call time. This is conservative pacing, not a guarantee against all throttling. Token usage, other consumers, and request limits can still cause throttling. Allow several minutes per generation script, potentially longer with retries or service delays.

Authentication and configuration errors are not repaired by retrying. Inspect the original error and correct its cause. Successful embedding requests are billable.

### Verify coverage, not just a plausible row count

For the unchanged supplied dataset, successful completion means:

- 207 FullCase rows and 207 SymptomsOnly rows: 414 total.
- Every source CaseID has both required embedding types.
- No missing case/type pairs, duplicate pairs, or NULL vectors.
- Vectors have 1,536 dimensions and use `text-embedding-3-small`.

Script 05's missing-pair result set should be empty. A summary can be returned before a later check raises an error; the entire script must finish without errors before continuing.

### Create the index last

Run script 06 only after script 05 succeeds. It checks coverage, the minimum of 100 non-NULL vectors required for index creation, and whether the named index already exists.

Do not drop and recreate the index or embedding table simply to replay the lab. Vector-index DML behavior can differ by index version; finish loading before index creation, and review the current platform guidance before later maintenance.

## If an error occurs

1. Stop at the failing script. Note the file, case ID if reported, and complete error text; do not include API keys.
2. For scripts 02 or 04, successful earlier inserts remain committed. Do not delete them.
3. Confirm the selected database and the Lab 3 model/credential configuration.
4. For an HTTP error, inspect authentication, endpoint, deployment readiness, network access, and quota/rate limits as appropriate.
5. Correct the cause and rerun the failed generation script, then its verification script.
6. Do not relax `NOT NULL`, delete failed cases silently, or proceed to the index while coverage is incomplete.

## References

- [Lab 3 supplement](../Lab%2003/SUPPLEMENT.md)
- [AI_GENERATE_EMBEDDINGS and per-call retry options](https://learn.microsoft.com/sql/t-sql/functions/ai-generate-embeddings-transact-sql?view=azuresqldb-current)
- [VECTORPROPERTY](https://learn.microsoft.com/sql/t-sql/functions/vectorproperty-transact-sql?view=azuresqldb-current)
- [CREATE VECTOR INDEX and minimum data requirements](https://learn.microsoft.com/sql/t-sql/statements/create-vector-index-transact-sql?view=azuresqldb-current)
