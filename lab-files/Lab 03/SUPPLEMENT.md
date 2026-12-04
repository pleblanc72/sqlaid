# Lab 3 supplement: API-key credential and SQL embedding connection

**VS Code alternative:** Open the [Lab 3 SQL notebook](./notebook/lab-03.ipynb) with the SQL Server extension's **MSSQL** kernel and select `ProjectClearPath`. It includes all numbered scripts with guidance before each cell. Run one cell at a time, not Run All. Never enter a real API key in the notebook; perform that setup in an unsaved SQL query window as instructed. Skip credential/model creation when those objects already exist.

Use this supplement alongside the [original Lab 3 PDF](./Lab%2003%20-%20SQLAI%20-%20Creating%20External%20Model%20and%20setup%20for%20success.pdf) and the [Lab 2 supplement](../Lab%2002/SUPPLEMENT.md). The original PDF is unchanged.

## Current environment and completion status

Setup and SQL-side verification were completed on October 20, 2026. This records the successful setup; it is not a new live health check.

| Setting | Configured value |
| --- | --- |
| SQL server | `sqlaiad-pleblanc-20261020.database.windows.net` |
| Database | `ProjectClearPath` |
| SQL sign-in | Microsoft Entra authentication |
| AI resource | `aoai-vector-lab-pleblanc-20261020` |
| Database credential name | `https://aoai-vector-lab-pleblanc-20261020.openai.azure.com` |
| Credential identity | `HTTPEndpointHeaders` |
| External model name | `embedding_openai_text3_small` |
| Deployment / model name | `text-embedding-3-small` |
| Verified vector | 1,536 dimensions, `float32` |

The database master key, API-key credential, and external model already exist. All 207 clinical cases were preserved.

**For review, run scripts 03, 05, and optionally 06. Do not rerun credential/model creation against the existing objects.** Script 06 makes one small billable inference request without changing clinical data.

## Adjustments to the original lab

| Original location | Adjustment |
| --- | --- |
| Task 1, page 5: SQL connection | Connect to the server and `ProjectClearPath` using Microsoft Entra MFA, or the client's equivalent interactive Entra sign-in option. Do not use the workshop SQL username/password instructions for this environment. |
| Task 1, page 6: master key | Use script 01. It checks for an existing key and uses Azure SQL's password-optional `CREATE MASTER KEY` syntax instead of a shared hard-coded password. |
| Task 1, page 6: credential | Use script 02 with the API-key pattern from the author's [sample credential](../../scripts/sample-scoped-credential.sql). Replace `Managed Identity` and its `resourceid` secret with `HTTPEndpointHeaders` and an `api-key` header. |
| Task 1, page 7: credential inspection | Expect `HTTPEndpointHeaders`, not `Managed Identity`. |
| Task 2, pages 7-8: external model | Use the actual `openai.azure.com` resource hostname in both the credential and model location. Keep the model settings and name required by later labs. |
| Connectivity objective | Add script 06. Catalog inspection proves registration; an actual embedding request verifies SQL-to-Azure-OpenAI connectivity and authentication. |

The first five SQL files implement the PDF's SQL activities with these adaptations. Script 06 is an explicitly supplemental connectivity check.

## Why the API-key credential is correct

The author's sample uses a supported SQL external-model authentication pattern:

- `IDENTITY = 'HTTPEndpointHeaders'` tells SQL to supply HTTP headers.
- The credential secret is JSON containing an `api-key` property with the resource key.
- The credential's URL identifies the endpoint to which those credentials apply.
- The database master key protects the stored credential secret.

[Script 02](./sql/02-create-api-key-credential.sql) constructs this same credential DDL dynamically because its secret must be supplied as a literal. It escapes the key and does not print the generated SQL. This does not make the key safe to publish or exempt the query from organizational monitoring policies.

The script contains only `<YOUR_AZURE_OPENAI_API_KEY>` and refuses to execute with that placeholder unchanged. During automated setup, the real key was substituted only in memory, not written into the saved file.

API-key authentication here is an environment-specific alternative, not a claim that managed identity is unsupported by Azure or by all Microsoft tenants. See the [Lab 2 authentication explanation](../Lab%2002/SUPPLEMENT.md#why-this-environment-uses-an-api-key).

## Correct endpoint and model settings

Credential name:

```text
https://aoai-vector-lab-pleblanc-20261020.openai.azure.com
```

External model location:

```text
https://aoai-vector-lab-pleblanc-20261020.openai.azure.com/openai/deployments/text-embedding-3-small/embeddings?api-version=2024-02-01
```

The credential must have a matching scheme and hostname, and its path must cover the called endpoint. Do not put the `api-version` query string in the credential name. Do not mix an `openai.azure.com` model location with a credential named for a different hostname.

Keep these settings:

- External model name: `embedding_openai_text3_small`, referenced by later labs.
- `API_FORMAT = 'Azure OpenAI'`; using an `openai.azure.com` hostname is not a reason to change this to `OpenAI`.
- `MODEL_TYPE = EMBEDDINGS`.
- `MODEL = 'text-embedding-3-small'`.
- Deployment route: the deployment name from Lab 2, not an assumed project name.
- API version: `2024-02-01`, used in the successful tests for this environment.

Do not replace the URL with `ai.azure.com` or a Foundry project URL. Other resource/API combinations can use different endpoints, so obtain the endpoint from Azure rather than applying a global hostname replacement.

## Numbered student scripts

Run all scripts against `ProjectClearPath`.

| Order | Script | Behavior and rerun guidance |
| --- | --- | --- |
| 01 | [Create database master key](./sql/01-create-database-master-key.sql) | Creates a key only if missing. Safe to rerun in this Azure SQL database. |
| 02 | [Create API-key credential](./sql/02-create-api-key-credential.sql) | Fresh-setup step. Requires a privately supplied key. Does not overwrite an existing credential; creation fails if it already exists. |
| 03 | [Inspect database credentials](./sql/03-inspect-database-scoped-credentials.sql) | Read-only. Confirm the URL and `HTTPEndpointHeaders` identity. The catalog does not return the secret. |
| 04 | [Create external model](./sql/04-create-external-model.sql) | Fresh-setup step. Requires script 02 to have succeeded. Creation fails if the model already exists. |
| 05 | [Inspect external models](./sql/05-inspect-external-models.sql) | Read-only. Check the model name, location, credential association, and API format. |
| 06 | [Verify SQL embedding connection](./sql/06-verify-sql-embedding-connection.sql) | Makes one billable request. Returns the model name, dimensions, and base type without changing clinical data. |

The scripts are configured for this specific workshop environment. Before using a fresh environment, update the connection/database guards and resource URLs consistently as appropriate. Do not change the external model name unless later labs are updated too.

### Reviewing the existing setup

1. Connect to the SQL server in SSMS using your Microsoft Entra account.
2. Select `ProjectClearPath` in the query window's database selector.
3. Run script 03 and confirm the credential URL and `HTTPEndpointHeaders` identity.
4. Run script 05 and confirm `embedding_openai_text3_small` and the expected location.
5. Optionally run script 06. Expect:

   | ExternalModelName | Dimensions | BaseType |
   | --- | --- | --- |
   | `embedding_openai_text3_small` | `1536` | `float32` |

No credential key needs to be viewed or copied to perform these review steps.

### Running against a fresh database

1. Finish the approved Lab 2 resource/model setup and confirm inference is available.
2. Connect to the intended database with the necessary permissions. Credential and master-key creation require database `CONTROL` permission.
3. Run script 01. Password-optional master-key creation is specific to Azure SQL Database and supported Azure platforms; do not assume this script applies unchanged to on-premises SQL Server.
4. Copy script 02 into a new, unsaved query window. Obtain the resource key through an approved secret-handling process and replace only the placeholder.
5. Execute the credential creation once. Do not print the key or generated credential DDL. Close and discard the secret-bearing query afterward; do not save it over the template.
6. Remember that an unsaved query window is not a guarantee that a client cannot persist query history or recovery data. Follow the organization's approved tooling and secret-handling requirements.
7. Run scripts 03, 04, 05, and 06 in that order.

Do not use the generic [sample credential](../../scripts/sample-scoped-credential.sql) as an additional setup step after script 02. It illustrates the same credential pattern, and its resource URL must not be used literally.

## Troubleshooting and key rotation

| Symptom | Action |
| --- | --- |
| Script 01, 02, or 04 reports the wrong database | Select `ProjectClearPath` before execution. For a different environment, review the database guard intentionally rather than removing it blindly. |
| Script 02 requests a key | Its saved placeholder guard is working. For an existing setup, use script 03 instead. For fresh setup, supply the key only through an approved private workflow. |
| Credential or external model already exists | Do not delete it just to replay the lab. Use scripts 03 and 05 to inspect the existing objects. |
| Credential cannot be associated with the endpoint | Check the credential URL's scheme, hostname, and path against the model location. A query string must not be part of the credential name. |
| HTTP 401 | Check that key authentication is allowed and the stored key is current and belongs to the endpoint's resource. |
| HTTP 403, timeout, or connection error | Review the detailed error, resource networking, and organizational restrictions. A successful request from the student's computer alone does not prove SQL-side access. |
| HTTP 404 / deployment not found | Check the actual endpoint, deployment name, route, API version, and deployment readiness. |
| HTTP 429 | Respect request/token limits. Avoid repeated verification loops; investigate capacity or retry after the indicated delay. |
| Verification reports an unexpected vector size | Confirm the model deployment and any dimensions overrides. Later labs expect 1,536 dimensions. |

For rotation, securely update the existing credential using `ALTER DATABASE SCOPED CREDENTIAL` and an alternate valid resource key, run script 06 successfully, then regenerate the previously used key. Coordinate with other key consumers. Do not drop the external model or regenerate the active key before updating its consumers.

Do not put real keys in this document, saved SQL scripts, screenshots, chat, or source control.

## Microsoft references

- [CREATE EXTERNAL MODEL: API-key examples and credential URL rules](https://learn.microsoft.com/sql/t-sql/statements/create-external-model-transact-sql?view=azuresqldb-current)
- [CREATE DATABASE SCOPED CREDENTIAL](https://learn.microsoft.com/sql/t-sql/statements/create-database-scoped-credential-transact-sql?view=azuresqldb-current)
- [CREATE MASTER KEY: Azure SQL password-optional syntax](https://learn.microsoft.com/sql/t-sql/statements/create-master-key-transact-sql?view=azuresqldb-current)
- [AI_GENERATE_EMBEDDINGS](https://learn.microsoft.com/sql/t-sql/functions/ai-generate-embeddings-transact-sql?view=azuresqldb-current)
- [VECTORPROPERTY](https://learn.microsoft.com/sql/t-sql/functions/vectorproperty-transact-sql?view=azuresqldb-current)
