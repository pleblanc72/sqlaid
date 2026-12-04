# Lab 6 supplement: reciprocal rank fusion student walkthrough

**VS Code alternative:** Open the [Lab 6 SQL notebook](./notebook/lab-06.ipynb) with the SQL Server extension's **MSSQL** kernel and select `ProjectClearPath`. It includes all numbered scripts with guidance before each cell. Run one cell at a time, not Run All, and review the prerequisites and billable-request cautions below. This is an alternative to the SQL files, not an extra set of exercises.

Use this guide alongside the [original Lab 6 PDF](./Lab%2006%20-%20SQL%20AI%20-%20Reciprocal%20Rank%20Fusion%20Search%20Design%20Pattern.pdf). The PDF is unchanged.

## Scope and prerequisites

The four student SQL blocks have been extracted into numbered files. The procedure signature, model, search columns, candidate limits, scoring expressions, and output columns are preserved. Formatting, comments, statement terminators, and PDF-wrapped narrative whitespace have been cleaned up.

No Lab 6 SQL was executed during preparation. No procedure was created, no embeddings were generated, and no Azure resources or Lab 5 files were changed.

Before starting:

1. Connect to `sqlaiad-pleblanc-20261020.database.windows.net` using Microsoft Entra authentication.
2. Select `ProjectClearPath` in each query window. These scripts do not switch databases automatically.
3. Complete [Lab 3](../Lab%2003/SUPPLEMENT.md), including the `embedding_openai_text3_small` external model and its credential.
4. Complete [Lab 4](../Lab%2004/SUPPLEMENT.md), including embedding coverage verification and the cosine vector index.
5. Complete the [Lab 1 full-text setup](../Lab%2001/Lab%2001%20-%20SQLAI%20-%20Search%20Quality%20Problems.pdf), and allow index population to finish. Lab 6's keyword branch searches ChiefComplaint, Symptoms, Diagnosis, and TreatmentPlan.
6. Finish the [Lab 5 walkthrough](../Lab%2005/SUPPLEMENT.md) for the vector-search comparison background. Lab 6 creates its own procedure; it does not call Lab 5's `usp_FindSimilarClinicalCases`.

Run each file separately, in numeric order. No resource-deployment scripts or API keys are included.

## Numbered student scripts

| Order | Script | PDF location | Effect when run |
| --- | --- | --- | --- |
| 01 | [Create RRF search procedure](./sql/01-create-rrf-search-procedure.sql) | Task 1, pages 6-9 | Creates or alters `dbo.usp_RRFSearchClinicalCases`. Does not call the model until the procedure is executed. |
| 02 | [Perform RRF search](./sql/02-perform-rrf-search.sql) | Task 2, page 10 | Runs the chest-symptom example using the vector and keyword branches. Makes one logical embedding request. |
| 03 | [Vector-only comparison](./sql/03-compare-vector-only-search.sql) | Task 3, step 1, pages 10-11 | Embeds the abdominal-pain narrative and ranks FullCase vectors directly with cosine distance. Makes one logical embedding request. |
| 04 | [RRF comparison](./sql/04-compare-rrf-search.sql) | Task 3, step 2, page 11 | Uses the same abdominal-pain narrative plus the PDF's keyword terms through the RRF procedure. Makes one logical embedding request. |

## Task 1: create the procedure

Run script 01 as a complete, separate batch in `ProjectClearPath`. `CREATE OR ALTER PROCEDURE` must start its batch; `GO` is an SSMS/sqlcmd batch separator.

The procedure:

1. Validates nonempty narrative and keyword inputs and a TopN between 1 and 100.
2. Generates the query vector through the existing Lab 3 external model.
3. Retrieves up to 50 approximate vector candidates for the selected embedding type.
4. Retrieves up to 50 full-text candidates from the four keyword-search columns.
5. Assigns ranks within each branch and combines candidates by CaseID.
6. Returns up to TopN rows ordered by the fused score.

The defaults are preserved:

- `@TopN = 10`
- `@EmbeddingType = N'FullCase'`
- `@VectorWeight = 0.6`
- `@KeywordWeight = 0.4`
- `@RRF_K = 60`

The PDF's CAST around the query text is retained. It should not be interpreted as a general rule that `AI_GENERATE_EMBEDDINGS` cannot accept a variable; the preceding labs also use variables directly.

Rerunning script 01 replaces the existing procedure definition. Review any local procedure edits before doing so. Its name and output column order are retained for Lab 7's retrieval integration.

## Task 2: run the hybrid example

Run script 02 after script 01 succeeds.

- `@QueryText` is the natural-language input sent for embedding.
- `@KeywordSearch` is a separate full-text search condition, such as `"chest tightness" OR "dyspnea"`.
- Use the supplied keyword syntax initially. A nonempty string is not necessarily a valid full-text search condition.
- The vector branch filters on `@EmbeddingType`. The keyword branch searches source cases independently; it does not require a matching embedding row.
- Consequently, keyword-only candidates can appear. They can have NULL VectorDistance, while vector-only candidates can have NULL KeywordScore. These NULL score fields do not mean that the stored CaseEmbedding is NULL.
- HybridScore is a weighted reciprocal-rank score, not a probability or a clinical confidence estimate.

The PDF's scoring formula is preserved, including its rank-9999 fallback for a case absent from one branch. This gives that absent branch a small nonzero contribution rather than exactly zero. No change to that scoring convention has been made during extraction.

## Task 3: compare vector-only and RRF

Run script 03, then script 04.

- Both use the same abdominal-pain narrative and FullCase embeddings.
- Script 03 uses direct `VECTOR_DISTANCE` ranking.
- Script 04 combines approximate vector candidates with full-text candidates. Its keyword input also includes `appendicitis`, as in the PDF, although that word is not in the narrative.
- Compare CaseIDs, ordering, and the relevance of the returned historical cases.
- This is the PDF's end-to-end workflow comparison, not a controlled test of only the fusion formula: candidate selection and keyword information differ too.
- Do not numerically compare Similarity from script 03 with HybridScore from script 04. They are different measures.
- Results can differ from screenshots because of dataset changes, approximate retrieval, index/platform behavior, and rank ties or unspecified candidate ordering. TOP 10 is a limit, not a guarantee of ten returned rows.
- Improved relevance is something to evaluate, not a guarantee that RRF always outperforms vector-only search.

These are workshop search demonstrations, not validated diagnostic tools or medical recommendations.

## Preserved behavior and rerun guidance

The goal here is to extract the lab, not silently redesign its procedure:

- No embedding strategy, stored vector, source column, search weight, or scoring expression has been changed.
- The original procedure does not explicitly guard against a NULL generated query vector or validate every possible weight, smoothing constant, or embedding-type value. Start with the supplied parameters; stop and inspect failures or unexpected results rather than assuming these cases are handled.
- The keyword branch's original candidate-selection and tie-ordering behavior is unchanged.
- Scripts 02-04 read existing data; they do not regenerate stored case embeddings.
- Each of scripts 02-04 makes one logical billable embedding request. Running all three once makes three logical requests; retries can add attempts.
- No real keys are needed in the student files. The external model uses the credential configured in Lab 3.
- Do not rebuild the embedding table, vector index, or full-text index just to rerun these searches.

## Troubleshooting

1. Stop at the failing file and capture the complete error, excluding any secrets.
2. Check the query window's database. Missing-object errors can simply mean the wrong database is selected.
3. If `usp_RRFSearchClinicalCases` is missing, complete script 01 before scripts 02 and 04.
4. For full-text errors, verify the Lab 1 index includes ChiefComplaint, Symptoms, Diagnosis, and TreatmentPlan, and check keyword syntax.
5. For missing or incomplete vector data, return to the [Lab 4 coverage checks](../Lab%2004/SUPPLEMENT.md).
6. For embedding/HTTP errors, follow the [Lab 3 verification guidance](../Lab%2003/SUPPLEMENT.md). Verify endpoint, credential, networking, deployment readiness, and rate limits.
7. For rejected AI/vector syntax, retain the exact error and verify current platform capabilities before modifying the query.

Extraction and supported syntax can be checked locally, but the installed offline parser does not understand all newer AI/vector syntax. Full database execution is intentionally left to the student walkthrough.
