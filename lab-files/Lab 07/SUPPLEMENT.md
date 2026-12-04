# Lab 7 supplement: AI-generated output student walkthrough

**VS Code alternative:** Open the [Lab 7 SQL notebook](./notebook/lab-07.ipynb) with the SQL Server extension's **MSSQL** kernel and select `ProjectClearPath`. It includes all numbered scripts with guidance before each cell. Run one cell at a time, not Run All. Verify the separate `gpt-5.1` chat deployment before the summary cell and use the NULL-summary troubleshooting below if needed.

Use this guide alongside the [original Lab 7 PDF](./Lab%2007%20-%20SQL%20AI%20-%20AI%20Generated%20Intelligent%20Output.pdf). The PDF is unchanged.

## Chat-model setup and verified resolution

During the October 20, 2026 walkthrough, the resource initially contained only `text-embedding-3-small`. Running the summary returned NULL because the separate `gpt-5.1` chat deployment was missing. A diagnostic request from SQL confirmed HTTP 404 with error code `DeploymentNotFound`.

The student then deployed `gpt-5.1` through the portal and reported that rerunning the summary worked. The portal walkthrough and NULL-summary troubleshooting below document this resolution.

**For a fresh environment, do not run script 03 until the required chat deployment is available.** The embedding model does not provide chat completions. Reusing its resource and key does not deploy a chat model.

Preparing these files did not deploy a model or execute the student SQL. The later troubleshooting included a diagnostic API request from SQL; deployment was performed by the student. No deployment scripts have been added.

## Prerequisites

1. Connect to `sqlaiad-pleblanc-20261020.database.windows.net` using Microsoft Entra authentication.
2. Select `ProjectClearPath` in each query window. The scripts do not switch databases automatically.
3. Complete [Lab 3](../Lab%2003/SUPPLEMENT.md), including its API-key credential and `embedding_openai_text3_small` external model.
4. Complete [Lab 4](../Lab%2004/SUPPLEMENT.md), including both embedding strategies and the cosine vector index.
5. Complete the [Lab 1 full-text setup](../Lab%2001/Lab%2001%20-%20SQLAI%20-%20Search%20Quality%20Problems.pdf).
6. Complete [Lab 6](../Lab%2006/SUPPLEMENT.md), including `dbo.usp_RRFSearchClinicalCases`, and verify its search before wrapping it in the RAG procedure.
7. Complete the approved chat-model deployment in the same Azure OpenAI resource, following the PDF's portal steps and the adjustments below.

## Numbered student scripts

| Order | Script | PDF location | Effect when run |
| --- | --- | --- | --- |
| 01 | [Verify existing API-key credential](./sql/01-verify-existing-api-key-credential.sql) | Replaces Task 1, steps 10-11, page 6 | Reads credential metadata and checks its identity. Does not create or overwrite a credential, expose its secret, or verify a live chat request. |
| 02 | [Create ClearPath RAG procedure](./sql/02-create-clearpath-rag-procedure.sql) | Task 1, steps 12-13, pages 6-10 | Creates or alters `dbo.usp_ClearPath_RAG_Search`, pointing at the existing resource and credential. Does not call either model until executed. |
| 03 | [Perform clinical summary](./sql/03-perform-clinical-summary.sql) | Task 3, page 11 | Retrieves cases through Lab 6, then makes a chat request. Requires the separate ready `gpt-5.1` deployment. |

Task 2 reviews the procedure already defined in script 02; it contains no additional executable block to extract. Portal deployment instructions are not converted into deployment scripts.

## Adjustments to the original lab

### Task 1, pages 4-6: deploy the chat model

The PDF reuses the earlier AI resource and asks for `gpt-5.1` at 30,000 TPM.

- Use resource `aoai-vector-lab-pleblanc-20261020` in resource group `pleblanc_pm`.
- Confirm that the model and a suitable deployment type are available under the subscription's current access, region, quota, and policy constraints before creating a billable deployment.
- The procedure's payload specifies `'model': 'gpt-5.1'`. For this API, that value must identify the deployment. Use deployment name `gpt-5.1`, or deliberately update the payload to the approved deployment name.
- Do not substitute the embedding model or assume a different chat model supports identical parameters and behavior.
- The PDF's CLI quota workaround is an unfinished placeholder. No workaround command has been invented, and CLI does not bypass real quota restrictions.
- Portal and Foundry screens can differ from the PDF. Confirm the target resource, deployment readiness, and actual endpoint rather than relying on screenshot placement.

#### Portal walkthrough: deploy the missing chat model

1. Sign in to [Microsoft Foundry](https://ai.azure.com). If shown, turn off the **New Foundry** toggle to use the classic interface described here.
2. Select **View all resources**. The home page's short recent-resource list might not include the lab resource.
3. Open **aoai-vector-lab-pleblanc-20261020** in **East US 2**, not another similarly named resource. Do not create a new resource.
4. If prompted to upgrade the resource to Foundry, select **Cancel**; an upgrade is not required for this walkthrough.
5. Open **Deployments** under **Shared resources**. The main page may be labeled **Model deployments** or **Models + endpoints**. Leave the existing `text-embedding-3-small` deployment unchanged.
6. Select **Deploy model** > **Deploy base model**, search for **gpt-5.1**, select that exact model rather than a differently named variant, and select **Confirm**.
7. Review the deployment settings:

   | Setting | Lab value |
   | --- | --- |
   | Deployment name | `gpt-5.1`, exactly as referenced by the SQL payload |
   | Deployment type | Global Standard, subject to organizational data-processing policy |
   | AI resource | `aoai-vector-lab-pleblanc-20261020` |
   | Resource location | East US 2 |
   | Capacity | 30,000 tokens per minute (30K TPM), as requested by the PDF |
   | Content safety | Keep DefaultV2 for this walkthrough |

8. Under **Deployment details**, select **Customize** to adjust capacity. In the walkthrough, the portal initially offered **100K TPM**; change it to **30K TPM**. TPM is a rate limit, not a prepaid token allowance.
9. Review the displayed model version, availability, quota, and usage pricing before selecting **Deploy**. Global Standard requests can be processed globally; use only approved workshop data. If the model or capacity is unavailable, stop and review access/quota rather than silently substituting another model.
10. Wait for provisioning state **Succeeded**. If a request immediately returns `DeploymentNotFound`, allow a few minutes for the new deployment to become available before retrying.
11. If scripts 01 and 02 already completed successfully with this resource and deployment name, rerun only [script 03](./sql/03-perform-clinical-summary.sql). There is no need to recreate the credential, recreate the procedure, rebuild embeddings, or rerun earlier labs merely because the chat deployment was added.
12. Confirm that the results include retrieved cases and a nonempty `ClinicalSummary`.

The existing API-key credential covers this same-resource chat deployment. Do not paste a resource key into the procedure or change to managed identity for this step.

### Task 1, page 6: reuse the API-key credential

The original PDF creates a new managed-identity credential named for the resource's `openai.azure.com` URL. This environment already uses the following Lab 3 credential:

```text
https://aoai-vector-lab-pleblanc-20261020.openai.azure.com
```

Its identity is `HTTPEndpointHeaders`, and its secret supplies the resource's `api-key` header.

Because the chat endpoint uses the same resource hostname and the credential is scoped to the base URL, it can authenticate both embedding and chat requests. A separate credential per model is unnecessary for this same-resource configuration. The v1 chat API supports the `api-key` header.

Script 01 checks the existing credential instead of creating a duplicate or replacing it with managed identity. Do not run the PDF's managed-identity CREATE statement against the existing credential.

This check does not prove that the stored key is current, key authentication is enabled, or the chat deployment exists. A successful model request is a separate validation.

If an approved chat deployment is placed in another resource, its hostname, matching credential, and key must be configured deliberately. Do not reuse a key for a different resource or change only the endpoint while leaving a mismatched credential.

### Task 1, pages 7-10: configure the RAG procedure

The extracted procedure uses:

```text
https://aoai-vector-lab-pleblanc-20261020.openai.azure.com/openai/v1/chat/completions
```

It references the same base-URL credential verified by script 01. This is the v1 chat route, not the deployment-specific embedding route from Lab 3. Do not append the embedding API version or replace it with the Foundry portal URL.

The remaining procedure logic is preserved from the PDF: parameters, prompts, temporary-table schema, RRF call, context assembly, payload, 4,000 maximum completion tokens, 230-second request timeout, response parsing, and returned result sets. Formatting, comments, statement terminators, and PDF-wrapped narrative whitespace have been cleaned up.

## Running the student walkthrough

1. Verify that the chat prerequisite has been completed through an approved setup process.
2. Run script 01 against `ProjectClearPath`. Expect the resource URL and `HTTPEndpointHeaders`.
3. Run script 02 as a complete, separate batch. `CREATE OR ALTER PROCEDURE` must begin its batch; `GO` is an SSMS/sqlcmd batch separator.
4. Review the procedure as requested by Task 2 of the PDF.
5. Run script 03 only after Lab 6 retrieval works and the chat deployment is ready.
6. Review both result sets:
   - Retrieved cases with vector distance, keyword score, and fused score.
   - The generated `ClinicalSummary`.
7. Treat an error, an unexpectedly empty retrieval result, or a NULL/empty summary as something to investigate, not as a completed successful lab.

The RAG procedure creates and removes only its session-local `#SimilarCases` table when executed. It does not update the source clinical cases or stored embeddings. Preparing the procedure file does not create that temporary table.

Rerunning script 02 replaces the existing procedure definition. Review local edits before doing so. Rerunning script 03 repeats the billable model calls; it does not require rebuilding embeddings or indexes.

## Preserved behavior and limitations

This is an extraction with the necessary authentication and resource-URL adjustments, not a redesign:

- The temporary table's ten columns and their order match the Lab 6 procedure output. If you change that result shape, review this `INSERT ... EXEC` integration too.
- Temporary text-column lengths are preserved from the PDF. Larger or different source data may require reviewing those limits before running the procedure.
- The PDF's context-string assembly and prompts are retained. Retrieved case text is data, not a guarantee that generated output is correct or immune to misleading content.
- The original procedure does not explicitly check for no retrieved cases, inspect the REST return/HTTP status before parsing, or throw on a missing/empty chat response. Those behaviors have not been silently changed. A returned row with NULL ClinicalSummary is not proof of success.
- Model output can vary, and Markdown formatting is not guaranteed.
- Keep the prompt's physician-review wording. Use only approved workshop data. This demonstration is not a validated diagnostic tool and must not be treated as clinical advice.
- Do not send real patient or other sensitive data without the required organizational approvals.

## Cost and secret handling

- Script 01 performs only SQL reads.
- Script 02 changes the procedure definition; it does not make model calls.
- Script 03 normally makes one logical embedding request through Lab 6 and one logical chat-completion request. Retries can add attempts.
- Both embedding and chat usage are billable; chat input includes the patient description and retrieved case context.
- The saved scripts contain no API keys. Calls use the existing encrypted database-scoped credential.
- Do not add real keys to scripts, screenshots, chat, or source control.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Script 01 cannot find the credential | Confirm `ProjectClearPath`, metadata permissions, and the Lab 3 setup. Do not overwrite a working credential. |
| RRF procedure missing or retrieval fails | Finish and verify Lab 6 first, including the full-text and vector prerequisites. |
| Chat deployment not found / HTTP 404 | Confirm a ready deployment named `gpt-5.1` exists in the configured resource. Follow the portal walkthrough above; allow a few minutes after a new deployment if necessary. |
| HTTP 401 | Confirm the credential holds a current key for this resource and key authentication is allowed. |
| HTTP 403 or connection failure | Review network access and applicable policy restrictions. Credential metadata alone does not prove network access. |
| HTTP 429 | Review the chat deployment's request/token limits and other usage. Do not repeatedly rerun the procedure to bypass throttling. |
| NULL or empty ClinicalSummary | First check the chat deployment using the steps below. Inspect the REST response/status through an approved diagnostic workflow if needed; the original parser can return NULL when the expected response structure is absent. Do not publish a secret-bearing diagnostic script or assume the chat call succeeded. |
| Data truncation while retrieving cases | Compare the Lab 6 result values with the temporary table's original text-column lengths. |
| Unhelpful or inconsistent output | Review the retrieved cases, context, deployment, and prompt. Similarity and fused scores are not clinical confidence estimates. |

### If ClinicalSummary is NULL

A NULL summary does not necessarily mean retrieval or embeddings failed. The preserved procedure parses `$.result.choices` and `$.message.content` without checking the REST return code or HTTP status first. An API error response has no summary at that path, so the summary variable can remain NULL without a useful SQL error.

For the failure confirmed in this walkthrough:

| Diagnostic field | Observed value |
| --- | --- |
| REST return code | 404 |
| HTTP status | 404 |
| API error code | `DeploymentNotFound` |
| API error message | The API deployment for this resource does not exist. |
| Requested deployment | `gpt-5.1` |
| Existing deployment before the fix | Only `text-embedding-3-small` |

To resolve that specific failure:

1. Verify that the resource named in the procedure URL has a separate deployment named exactly `gpt-5.1`.
2. If missing, use the portal walkthrough above to deploy it into the same resource.
3. Wait for **Succeeded**, then rerun script 03. For a very recent deployment, allow a few minutes if the API still reports it missing.
4. Verify a nonempty summary. The student reported this resolved the failure on October 20, 2026.

If the summary is still NULL, do not assume the missing-deployment diagnosis applies. Inspect the REST return code, HTTP status, API error code/message, and returned choices through an approved diagnostic workflow. Check authentication, throttling, content filtering, and response structure as indicated by the actual response. Do not expose API keys, request headers, or sensitive prompt/response content when sharing diagnostics.

Explicit HTTP/API error handling and an empty-summary guard would improve the procedure, but this documentation update does not change the extracted SQL or the live procedure.

Offline extraction and syntax checks alone do not prove deployment readiness or end-to-end runtime behavior. The successful summary noted here was reported by the student after deployment.

## References

- [Lab 2 API-key and endpoint supplement](../Lab%2002/SUPPLEMENT.md)
- [Lab 3 database credential supplement](../Lab%2003/SUPPLEMENT.md)
- [Lab 6 RRF supplement](../Lab%2006/SUPPLEMENT.md)
- [Azure OpenAI v1 chat API and authentication](https://learn.microsoft.com/rest/api/microsoft-foundry/azureopenai/chat)
- [Deploy a model in Microsoft Foundry (classic)](https://learn.microsoft.com/azure/foundry-classic/openai/how-to/create-resource#deploy-a-model)
- [sp_invoke_external_rest_endpoint](https://learn.microsoft.com/sql/relational-databases/system-stored-procedures/sp-invoke-external-rest-endpoint-transact-sql?view=azuresqldb-current)
