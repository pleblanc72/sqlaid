# ClearPath Case Explorer

A standalone presenter app that tells the SQL AI in a Day story in three chapters: opening text search, the Lab 5/6 semantic and hybrid reveal, and the Lab 7 review brief. It leaves the seven labs, data, stored procedures, and deployments unchanged.

## Run locally

Requirements: .NET 10 SDK, Azure CLI signed into an identity with access to the lab database, and the existing lab database/network prerequisites.

```powershell
az login
dotnet run --project 'C:\git\sqlaiad\app\ClearPath' --urls http://localhost:5087
```

Open <http://localhost:5087>. The default connection uses Entra authentication through `Active Directory Default`; it can use the signed-in Azure CLI identity. No resource key belongs in the application.

To target another prepared lab environment, set a process-local connection string before running:

```powershell
$env:ConnectionStrings__ClearPath = 'Server=tcp:YOUR-SERVER.database.windows.net,1433;Database=ProjectClearPath;Authentication=Active Directory Default;Encrypt=True;TrustServerCertificate=False;Connect Timeout=30'
```

The configured SQL connection is in [appsettings.json](./ClearPath/appsettings.json). Do not put passwords or tokens into saved settings. This is a **local presenter tool**, not a production deployment: keep it bound to localhost. It has no user authentication, tenant isolation, or production concurrency controls.

## Prerequisites and behavior

- Opening: `dbo.ClinicalCases`, completed Lab 1 full-text index population for the full-text methods, and SELECT permission on the table.
- Reveal: completed Labs 1-6, including `dbo.usp_FindSimilarClinicalCases`, `dbo.usp_RRFSearchClinicalCases`, ready query-embedding connectivity, both embedding strategies, and the vector index. The app needs EXECUTE permission for both procedures and their required nested access.
- Capstone: completed Labs 2-7, ready embedding/chat deployments, and EXECUTE permission on `dbo.usp_ClearPath_RAG_Search`. Existing SQL permissions and external credential access must allow its nested operations.
- The app does not create objects, run setup, generate stored case embeddings, deploy models, or change clinical data.
- Search inputs are SQL parameters. LIKE wraps input in `%`; SQL wildcard characters remain active. CONTAINS wraps a phrase in double quotes and rejects embedded double quotes. FREETEXT uses the original input with SQL linguistic processing. All three search complaint and symptoms.
- The opening breathing button searches `can't breathe`; the original lab's LIKE script uses `%can%t breathe%`. Use “Show the SQL” to explain this deliberate free-input app variation.
- Reveal runs the same query through a selectable text baseline and the two existing stored procedures. Each column runs only when explicitly clicked; semantic and hybrid each normally make one billable query-embedding request, with no chat call. Inputs and reveal buttons are disabled while a request runs.
- Reveal defaults to SymptomsOnly embeddings for semantic/hybrid; FullCase is explicitly selectable. Lab 6's unchanged keyword branch searches complaint, symptoms, diagnosis, and treatment regardless of embedding selection. No controlled benchmark or universal relevance improvement is claimed.
- Editing the shared query, text baseline, or embedding selection clears all comparison results to prevent stale comparisons. Editing only the hybrid keyword expression clears just hybrid results. Pinning carries the exact opening query and text method into the reveal on first entry; "Use my pinned search" reapplies it later.
- Semantic score details show the procedure's cosine similarity, not a confidence percentage. Hybrid cards show whether a case is present in the vector and/or keyword candidate branches, based on nullable returned scores (including valid zero scores). These are candidate-presence indicators, not generated explanations.
- Capstone uses the original procedure, requests five cases, and retains its FullCase embedding and RRF defaults. Its full-text keyword expression is intentionally visible and editable; malformed expressions fail explicitly.
- Each capstone click normally makes one logical query-embedding request and one chat request, both billable. The UI disables duplicate clicks while waiting. There are no automatic application retries.
- The procedure returns its cases only after generation. The UI does not pretend to stream or measure individual retrieval/generation stages.
- A NULL/empty summary is an explicit error. See [Lab 7 troubleshooting](../lab-files/Lab%2007/SUPPLEMENT.md) for SQL/model failures; errors have a trace reference and details in the local server log. No fabricated fallback summaries or replay data are included.
- Source and summary content is rendered as text, never HTML. Model-produced Markdown is displayed literally.
- Long case lists and generated summaries scroll inside labeled, keyboard-focusable panels capped at 65% of the viewport height. Scroll inside a panel with the mouse wheel/touch, or focus it with Tab and use the arrow keys. Scrolling past the panel boundary continues scrolling the page, keeping the footer and chapter content reachable. New results start at the top of their panel.
- The original procedure labels prompt context with ordinal case numbers, not database IDs. Capstone cards show retrieval position and database ID separately to avoid confusing the two. The procedure does not provide verified citations; ranking ties and generated references still need review.
- Pinning retains query/method/result count in page memory only, through chapter switches; refreshing clears it. It does not retain patient data in browser storage.
- `/api/health` checks the web process, **not** SQL or model readiness.
- Package versions are pinned. The direct `System.Security.Cryptography.Pkcs` reference overrides a vulnerable transitive version from the SQL client dependency chain; do not remove it without checking the resolved dependency audit.

## Rehearse the opening (3-4 minutes)

1. Open “The search problem.” Search **heart attack** using LIKE.
2. Ask: “Missing data, or missing meaning?” Try phrase-based full-text, then FREETEXT. Show the actual outcome; linguistic full-text is not just substring matching.
3. Try **chest pain**. Explain that the records did not change, but the vocabulary did.
4. Return to the desired morning query and **Pin this search for the closing**.
5. Open “Show the SQL.” Connect the screen to Lab 1. Return to the middle chapter after students complete Lab 5.

Do not claim that full-text always fails, or that any returned rows are automatically relevant.

## Rehearse the reveal (Labs 5 and 6)

1. Select **Meaning + keywords**. On first entry, a pinned opening query and text method are carried forward automatically. Otherwise use the default `heart attack`, or select **Use my pinned search**.
2. Keep **SymptomsOnly** selected. Run the text baseline, then **Search by meaning**. The input stays identical; show actual historical cases rather than promising specific diagnoses or result order.
3. Expand the semantic SQL drawer: it calls the Lab 5 procedure with `@TopK = 5`. The procedure uses approximate search and may return fewer than five cases. Similarity is not clinical confidence.
4. After Lab 6, keep the literal keyword phrase first and select **Run hybrid search**. Look at which retrieved cases participate in the keyword and vector candidate branches.
5. Add `OR "chest pain"` to the keyword expression and rerun only hybrid. The retained semantic/text results still use the same query; the changed expression is explicit. Explain why keywords still matter without pretending they use the same fields as the baseline.
6. Optionally switch to FullCase. All results clear because the represented information changed. Show the content-scope warning before rerunning.
7. Continue to the capstone. Opening, reveal, and successful capstone results remain in page memory when switching chapters. Refreshing clears them.

The text baseline returns all matches in database-ID order; semantic/hybrid request five ranked cases. Raw scores across methods are not directly comparable. End-to-end timing includes database connection and model calls; more matches or a shorter duration alone does not establish better relevance.

## Rehearse the closing (3-5 minutes)

1. Select “The review brief.” The default description and keywords follow Lab 7.
2. Explain the billable request, then select **Generate review brief** once. Allow a few minutes; the SQL command timeout is five minutes.
3. Show the retrieved case IDs, recorded diagnoses/treatments, and generated summary side by side. Physician review remains required.
4. Expand “Show the SQL”: one existing stored procedure, two result sets.
5. Close with: “You built the SQL that makes this application useful.”

The morning phrase and closing narrative differ. FullCase embeddings include historical diagnosis, treatment, and outcome, whereas opening text search reads complaint/symptoms only. This is a story progression, **not a controlled relevance benchmark**. The reveal aligns the query and defaults to SymptomsOnly; a formal evaluation would still need agreed relevance judgments and matching information scopes, particularly for the hybrid keyword branch.

## Validate

```powershell
dotnet test 'C:\git\sqlaiad\app\ClearPath.Tests'
dotnet build 'C:\git\sqlaiad\app\ClearPath' --no-restore
```

Automated tests use explicit fixtures, not live SQL or model requests. They cover input validation, typed retrieval procedure parameters, semantic/hybrid result shapes, nullable candidate scores, two-result-set parsing, missing summaries, cross-origin rejection, and the API output contract. Rehearse the actual opening searches, reveal, and capstone separately against your prepared database.

Use approved workshop data only. This application is an educational retrieval demonstration, not a validated medical tool. Ranking scores are not diagnostic confidence, and showing retrieved cases does not establish claim-level citations.

## Live rehearsal observations (October 21, 2026)

Against the configured lab database:

| Opening query | Method | Returned cases |
| --- | --- | --- |
| heart attack | LIKE | 0 |
| heart attack | CONTAINS phrase | 0 |
| patient cannot breathe struggling to get air | FREETEXT | 41 |
| chest pain | LIKE | 13 |

The Lab 5/6 reveal was also exercised live with `heart attack`:

- SymptomsOnly semantic retrieval returned five cases while the identical LIKE query returned zero.
- Hybrid with `"heart attack"` returned five cases with vector participation and no keyword participation.
- Expanding the visible expression to `"heart attack" OR "chest pain"` returned five cases participating in both branches.
- FullCase semantic and hybrid modes each returned five cases as well.
- These checks establish connectivity, returned shapes, and candidate indicators, not clinical relevance. In particular, semantic results include related cardiac presentations, not only recorded infarctions.
- Browser checks covered pin transfer, chapter navigation, input-driven result invalidation, zero-valued candidate scores, explicit failures, text-only rendering, and desktop/mobile widths.

The first capstone call returned five cases and a nonempty 4,181-character summary in approximately 10.6 seconds. Timing, generated text, relevance, and approximate retrieval order are not guarantees for future runs.

With explicit approval, a single-IP firewall rule named `ClearPathPresenter-20261021` was added to the existing lab SQL server in `pleblanc_pm`. Other firewall rules were unchanged. Remove that rule when presenter access is no longer needed:

```powershell
az sql server firewall-rule delete --resource-group pleblanc_pm --server sqlaiad-pleblanc-20261020 --name ClearPathPresenter-20261021
```
