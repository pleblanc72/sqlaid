# Lab 2 supplement: Azure OpenAI with API-key authentication

Use this supplement alongside the [original Lab 2 PDF](./Lab%2002%20-%20SQLAI%20-%20Deploying%20the%20vector%20search%20model.pdf). It documents the environment-specific adjustments used for this workshop; it does not replace or modify the PDF.

## Current environment and completion status

Setup was completed and verified on October 20, 2026. These values describe that deployment, not a new live health check.

| Setting | Configured value |
| --- | --- |
| Subscription | `AzureSQLPMDemos_adbadram` |
| Existing resource group | `pleblanc_pm` |
| Resource name | `aoai-vector-lab-pleblanc-20261020` |
| Resource type / pricing tier | Azure OpenAI (`OpenAI`) / `S0` |
| Region | East US 2 |
| Model / deployment name | `text-embedding-3-small` |
| Model version | `1` |
| Deployment type | Global Standard |
| Token rate limit | 20,000 tokens per minute |
| Model-call authentication | Resource API key |
| Resource endpoint | `https://aoai-vector-lab-pleblanc-20261020.openai.azure.com/` |

An API-key-authenticated embedding request returned HTTP 200 and one 1,536-dimensional vector. The key was not written into workspace files.

**If using this existing environment, do not create another resource or deployment.** Review the configuration and continue to the [Lab 3 supplement](../Lab%2003/SUPPLEMENT.md).

## Why this environment uses an API key

The PDF's default path grants the SQL server's managed identity the `Cognitive Services OpenAI User` role on the AI resource.

The role assignments visible during setup gave the signed-in account subscription-level `Contributor` access. Contributor can manage resources but does not grant permission to assign Azure RBAC roles. That is a potential blocker to completing the PDF's role-assignment step without administrator assistance.

This is **not evidence that managed identity is unsupported throughout the Microsoft tenant**. Managed identity remains a supported option when the necessary permissions and organizational approvals are available.

For this environment:

- Model requests use the resource API key instead of the SQL server's managed identity.
- The SQL-server-to-AI role assignment is not required for API-key requests.
- Azure resource management still uses the signed-in Microsoft Entra account.
- Signing into SQL also continues to use Microsoft Entra authentication; the OpenAI key does not replace the SQL login.
- The SQL server's existing managed identity can remain enabled.

API keys must be permitted by organizational policy. A resource with `disableLocalAuth` set to `true` does not accept API-key authentication. Do not bypass an enforced policy; seek an approved exception or use an approved environment.

## Adjustments to the original lab

| Original location | Adjustment for this environment |
| --- | --- |
| Task 1, pages 4-7: resource/project creation | Use the existing dedicated Azure OpenAI resource in `pleblanc_pm`. A Foundry project is not required for the SQL-to-Azure-OpenAI embedding endpoint integration used here. The portal screens may differ from the PDF's Foundry project workflow. |
| Task 2, pages 7-10: model deployment | Keep `text-embedding-3-small`, Global Standard, and 20,000 TPM. These are already configured. |
| Task 3, pages 10-11: capture connection details | Copy the actual resource endpoint and deployment name from Azure. Do not assume a hostname suffix or substitute the model catalog name for a differently named deployment. |
| Task 4, pages 12-16: managed identity/RBAC | Skip the SQL managed-identity role assignment for the API-key path. Capture a resource key securely instead. |
| Page 10: CLI quota workaround | The PDF contains an unfinished placeholder, not an executable workaround. CLI cannot bypass real quota limits. Request quota or select an approved region/deployment type with available capacity if needed. |

## Student walkthrough for the existing deployment

1. Sign in to the Azure portal with the account authorized for the subscription.
2. Open resource group `pleblanc_pm`, then `aoai-vector-lab-pleblanc-20261020`.
3. Review the resource endpoint under **Keys and Endpoint**, or the equivalent current portal section.
4. Review deployment `text-embedding-3-small` in the model deployment view. Confirm the model, version, Global Standard type, and 20,000 TPM rate limit.
5. Record only the non-secret endpoint and deployment name in workshop notes.
6. If creating the Lab 3 credential in a fresh database, obtain a resource key from **Keys and Endpoint** using approved secret-handling procedures. The configured database already has its credential, so viewing or copying a key is unnecessary for ordinary review.
7. Continue with the [Lab 3 supplement](../Lab%2003/SUPPLEMENT.md). Do not perform the PDF's managed-identity role assignment for this authentication path.

No student-run SQL, PowerShell, or CLI scripts are included in Lab 2. Its activities are portal-based setup and configuration. No deployment scripts or empty script folders have been added.

## Endpoint clarification

Use the endpoint returned for the resource you actually deployed:

| URL form | Purpose |
| --- | --- |
| `https://<resource>.openai.azure.com/` | Azure OpenAI inference endpoint; this is the form used and verified here. |
| `https://<resource>.services.ai.azure.com/...` | Foundry endpoints; the route and authentication depend on the API. A project endpoint is not interchangeable with an embeddings endpoint. |
| `https://<resource>.cognitiveservices.azure.com/` | Used by certain Azure AI resource endpoints and examples. It is not universally invalid. |
| `https://cognitiveservices.azure.com` | Also used as an Entra token audience for Azure OpenAI. It is not the resource-specific hostname above. |
| `https://ai.azure.com` | Foundry portal and an authentication audience for some Foundry APIs; it is not this deployment's embedding endpoint. |

Do not globally replace `cognitiveservices` with `ai`. In the API-key path, the managed-identity `resourceid` secret is replaced entirely by an `api-key` header.

## Key handling, networking, and cost

- Never put a real key in saved student scripts, Markdown documents, source control, screenshots, or chat.
- Use the resource key for the resource whose endpoint is being called. Do not substitute an Azure SQL credential, subscription ID, or portal sign-in token.
- API-key authentication does not bypass networking restrictions. SQL must be able to reach the inference endpoint under the approved network configuration.
- Rotate keys using a staged process: update the SQL credential to the alternate valid resource key, verify SQL inference, then regenerate the previously used key. Coordinate this with other consumers of the resource.
- Embedding requests are billable. Avoid duplicate resources or unneeded test loops.
- At workshop cleanup, remove only approved lab-specific resources. Do not delete the shared `pleblanc_pm` resource group.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Unable to add the managed-identity role assignment | Contributor alone cannot assign Azure RBAC roles. Use this approved API-key path or ask an authorized administrator to complete the managed-identity path. |
| Keys unavailable or key authentication rejected | Check key-access permissions, `disableLocalAuth`, and organizational policies. Do not weaken an enforced policy without approval. |
| HTTP 401 | Confirm the key is current, belongs to the resource being called, and key authentication is enabled. |
| HTTP 403 or connection failure | Inspect the error details, resource networking, and applicable policy/access restrictions. A valid key alone does not guarantee network access. |
| HTTP 404 / deployment not found | Confirm the resource hostname, deployment name, route, API version, and deployment readiness. |
| HTTP 429 | Check token/request limits and quota. Wait or use an approved capacity adjustment; changing tools does not bypass the limits. |

## Microsoft references

- [Create and deploy an Azure OpenAI resource](https://learn.microsoft.com/azure/ai-foundry/openai/how-to/create-resource?tabs=azure-cli)
- [Contributor role permissions](https://learn.microsoft.com/azure/role-based-access-control/built-in-roles/privileged#contributor)
- [Local authentication and key-access policy](https://learn.microsoft.com/azure/ai-services/disable-local-auth)
- [Foundry SDKs and endpoints](https://learn.microsoft.com/azure/foundry/how-to/develop/sdk-overview)
- [SQL external models and API-key credentials](https://learn.microsoft.com/sql/t-sql/statements/create-external-model-transact-sql?view=azuresqldb-current#examples-with-remote-endpoints)
