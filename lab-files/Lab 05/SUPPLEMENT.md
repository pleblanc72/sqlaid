# Lab 5 supplement: vector search student walkthrough

**VS Code alternative:** Open the [Lab 5 SQL notebook](./notebook/lab-05.ipynb) with the SQL Server extension's **MSSQL** kernel and select `ProjectClearPath`. It includes all numbered scripts with guidance before each cell. Run one cell at a time, not Run All, and review the prerequisites and billable-request cautions below. This is an alternative to the SQL files, not an extra set of exercises.

Use this guide alongside the [original Lab 5 PDF](./Lab%2005%20-%20SQL%20AI%20-%20Vector%20and%20Hybrid%20Search%20Capability.pdf). The PDF is unchanged.

## Scope and prerequisites

The student SQL has been extracted into numbered files. The PDF's query inputs, filters, procedure signature, output columns, and model references are preserved; changes are formatting, comments, and statement terminators only.

No Lab 5 SQL was executed during preparation. No stored procedure was created, no model was called, and no Azure resources were changed.

Before starting:

1. Connect to `sqlaiad-pleblanc-20261020.database.windows.net` using Microsoft Entra authentication.
2. Select `ProjectClearPath` in every query window. The files do not switch databases automatically.
3. Complete [Lab 3's credential and external-model setup](../Lab%2003/SUPPLEMENT.md). The model must be named `embedding_openai_text3_small`.
4. Complete [Lab 4](../Lab%2004/SUPPLEMENT.md), including embedding coverage checks and the cosine vector index. The unchanged source dataset should have 207 FullCase and 207 SymptomsOnly embeddings.
5. For the CONTAINS and FREETEXT comparisons, complete [Lab 1's full-text catalog and index](../Lab%2001/Lab%2001%20-%20SQLAI%20-%20Search%20Quality%20Problems.pdf). Full-text population must have completed.

Run each file separately in numeric order. No deployment scripts or credentials are included.

## Numbered student scripts

| Order | Script | PDF location | Effect when you run it |
| --- | --- | --- | --- |
| 01 | [Find similar cases](./sql/01-find-similar-cases.sql) | Task 1, pages 5-6 | Embeds the sample narrative and performs the baseline vector search. |
| 02 | [Find similar cases with a filter](./sql/02-find-similar-cases-with-filter.sql) | Task 2, pages 6-7 | Repeats the search with the male-patient predicate. |
| 03 | [Approximate search](./sql/03-find-similar-cases-approximate.sql) | Task 3, pages 8-9 | Adds `WITH APPROXIMATE` for comparison with script 02. |
| 04 | [Create search procedure](./sql/04-create-find-similar-cases-procedure.sql) | Task 4, pages 10-11 | Creates or alters `dbo.usp_FindSimilarClinicalCases`. Does not make an embedding request until the procedure is called. |
| 05 | [Heart attack: LIKE](./sql/05-heart-attack-like.sql) | Task 5, Example 1, pages 11-12 | Text search only. |
| 06 | [Heart attack: CONTAINS](./sql/06-heart-attack-contains.sql) | Task 5, Example 1, page 12 | Full-text search only. |
| 07 | [Heart attack: vector search](./sql/07-heart-attack-vector.sql) | Task 5, Example 1, page 12 | Calls the procedure with the heart-attack query. |
| 08 | [Cannot breathe: LIKE](./sql/08-cant-breathe-like.sql) | Task 5, Example 2, page 12 | Text search only. |
| 09 | [Cannot breathe: FREETEXT](./sql/09-cant-breathe-freetext.sql) | Task 5, Example 2, page 12 | Full-text search only. |
| 10 | [Cannot breathe: vector search](./sql/10-cant-breathe-vector.sql) | Task 5, Example 2, pages 12-13 | Calls the procedure with the breathing query. |
| 11 | [Stroke: LIKE](./sql/11-stroke-like.sql) | Task 5, Example 3, page 13 | Text search only. |
| 12 | [Stroke: CONTAINS](./sql/12-stroke-contains.sql) | Task 5, Example 3, page 13 | Full-text search only. |
| 13 | [Stroke: vector search](./sql/13-stroke-vector.sql) | Task 5, Example 3, page 13 | Calls the procedure with the stroke query. |

## Execution guidance

### Tasks 1-3: compare the searches

- Scripts 01-03 each make one billable query-embedding request. They do not regenerate stored case embeddings or change clinical data.
- All three scripts use FullCase embeddings. Scripts 02 and 03 also filter to male patients.
- Compare script 02 with script 03 to keep the narrative and predicate the same while changing the approximate-search option.
- To inspect execution plans in SSMS, enable **Include Actual Execution Plan** before running the query. Every rerun makes another embedding request.
- Do not assume that approximate search is faster on this small dataset or that its plan must exactly match the PDF screenshot. Platform version, index version, filtering behavior, and optimizer decisions affect the actual plan and result count.
- `TOP 5` limits the result to at most five rows; it does not guarantee that five qualifying rows will be returned. Approximate results and ranking can differ from exact search.
- This lab's Task 2 uses "hybrid" to mean vector search with a relational predicate. The keyword-plus-vector reciprocal-rank-fusion workflow is introduced in Lab 6.

### Task 4: create the stored procedure

Script 04 preserves the PDF's procedure:

- Name: `dbo.usp_FindSimilarClinicalCases`.
- Required input: `@CaseText`.
- Defaults: `@TopK = 5` and `@EmbeddingType = N'FullCase'`.
- Existing validation: nonempty case text and a TopK between 1 and 100.
- Search: approximate cosine search, joined back to the clinical-case table.

`CREATE OR ALTER PROCEDURE` must start its batch. Run the complete file in its own query window or batch, against the correct database. The final `GO` is an SSMS/sqlcmd batch separator.

Rerunning script 04 replaces the existing procedure definition. Review any local procedure edits before doing so. Do not delete existing embeddings or recreate the vector index to rerun this lab.

The original procedure does not add an explicit NULL-result guard after generating its query vector. That behavior has been preserved rather than silently changing the exercise. If a vector request fails or produces unexpected results, stop and investigate; do not treat an empty result set alone as proof of successful model inference.

### Task 5: compare text and semantic results

Run each group of three files together in order: 05-07, 08-10, and 11-13.

- Compare the actual returned cases and their relevance, not just the number of rows.
- The PDF's zero-row and particular-match examples describe its dataset and environment; they are not universal guarantees.
- The model-call files are 07, 10, and 13. Each embeds its search text once and reads existing FullCase vectors through the procedure.
- Diagnosis, treatment, demographics, and severity are retrieved from `ClinicalCases`; running these searches does not alter those values.
- These are workshop retrieval demonstrations, not validated medical recommendations or diagnostic tools.

## Cost and rerun summary

- Scripts 01, 02, 03, 07, 10, and 13 each make one logical embedding request. Running all six once makes six logical requests; service-level retries can add attempts.
- Scripts 05, 06, 08, 09, 11, and 12 perform only SQL reads and make no model requests.
- Script 04 changes the stored procedure definition but does not execute it.
- No real API keys are needed in these files. The external model uses the database credential configured in Lab 3.
- Search scripts can be rerun without rebuilding stored embeddings, but each model-backed rerun is billable.

## If something fails

1. Stop and keep the filename and full error text, excluding any secrets.
2. Check that the query window is connected to `ProjectClearPath`.
3. If the procedure is missing, complete script 04 before the procedure-call scripts.
4. If the embedding table or vector index is missing or incomplete, return to the [Lab 4 checks](../Lab%2004/SUPPLEMENT.md). Do not rebuild automatically.
5. For CONTAINS or FREETEXT errors, check the Lab 1 full-text setup and population.
6. For model/HTTP errors, use the [Lab 3 verification guidance](../Lab%2003/SUPPLEMENT.md), including endpoint, key validity, networking, and rate-limit checks.
7. If newer vector syntax is rejected, confirm the server/platform capabilities and preserve the exact error before modifying the query.

Offline checks can compare the extraction with the PDF, but the installed local parser does not recognize all newer AI/vector syntax. Runtime validation is deliberately left to the student walkthrough.
