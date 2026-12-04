# SQL AI in a Day

A hands-on workshop that takes SQL search from keyword matching to semantic retrieval, hybrid search, and AI-generated review briefs.

The seven labs use **ProjectClearPath**, a database of 207 synthetic clinical cases. You build the SQL integration with Azure OpenAI, generate and index embeddings, compare retrieval methods, and assemble a retrieval-augmented generation (RAG) workflow. The optional **ClearPath Case Explorer** app presents those capabilities through a browser.

> This is an educational demonstration, not a validated medical or diagnostic tool. Use only approved synthetic workshop data. Generated output requires review, and retrieval scores are not clinical confidence estimates.

## What's included

| Location | Contents |
| --- | --- |
| [lab-files](./lab-files/) | Original workshop PDFs, lab supplements, numbered SQL scripts, and SQL notebooks |
| [data](./data/) | Synthetic clinical-case CSV |
| [scripts](./scripts/) | Database data initializer and an illustrative credential template |
| [app](./app/) | ClearPath presenter application, automated tests, and presenter instructions |
| [Workshop slides](./lab-files/SQL%20AI%20in%20a%20Day_v2.pdf) | PDF version of the workshop presentation |

The oversized PowerPoint and generated build/editor files are excluded from source control.

## Prerequisites

- An Azure subscription with permission and quota for the lab resources.
- An Azure SQL Database supporting the SQL AI and vector features used by the exercises: external models, `AI_GENERATE_EMBEDDINGS`, `VECTOR(1536)`, vector indexes, approximate vector search, and full-text search. Confirm availability in your target environment before starting; the scripts are not a portable setup for every SQL Server version.
- A database named `ProjectClearPath`, with approved network access from your workstation and from SQL to the Azure OpenAI endpoints.
- A Microsoft Entra identity authorized to connect to the database and create the required objects. Lab 3 master-key and credential creation require database `CONTROL` permission.
- Azure OpenAI access for an embedding deployment using `text-embedding-3-small`. Lab 7 also requires a separate chat deployment named `gpt-5.1`, or a deliberately adapted procedure for another approved deployment.
- Visual Studio Code with the **MSSQL extension**, or SQL Server Management Studio, to execute the SQL exercises.
- Azure CLI and PowerShell with the **SqlServer module version 22 or later** for the data initializer.
- **.NET 10 SDK** if you want to run the optional ClearPath application.

Azure resources and inference requests incur charges. Follow your organization's authentication, network, data-processing, and resource-cleanup policies.

## Get started

### 1. Clone the repository

```powershell
git clone https://github.com/pleblanc72/sqlaid.git
cd .\sqlaid
```

### 2. Prepare your environment

Provision or obtain access to your approved Azure SQL database and Azure OpenAI resource. This repository does not provide an automated deployment of the complete environment.

Read the [Lab 2 supplement](./lab-files/Lab%2002/SUPPLEMENT.md) before configuring Azure OpenAI. The original PDFs describe a managed-identity path; the supplements document an environment-specific API-key alternative. Use the path approved for your environment.

**Existing hostnames and resource names are examples from the author's workshop deployment, not public services or shared credentials.** Before using your own environment, update database guards, server settings, credential URLs, embedding endpoints, and the Lab 7 chat endpoint consistently. Keep the external model name `embedding_openai_text3_small` unless you also update its dependent scripts.

### 3. Load the synthetic cases

For a fresh, existing `ProjectClearPath` database, sign in to Azure and run the initializer from the repository root:

```powershell
az login
az account set --subscription '<YOUR_SUBSCRIPTION_ID>'

# Install only if the required module is not already available.
Install-Module SqlServer -MinimumVersion 22.0.0 -Scope CurrentUser

.\scripts\Initialize-LabData.ps1 `
    -ServerInstance '<YOUR_SQL_SERVER>.database.windows.net' `
    -DatabaseName 'ProjectClearPath'
```

The script reads the included CSV, obtains an Azure SQL access token from Azure CLI, and creates and populates `dbo.ClinicalCases` in a transaction. It validates the imported row count and reports the case-ID range.

It **does not create the database** and **refuses to overwrite an existing `dbo.ClinicalCases` table**. If you are using a prepared workshop database, inspect the existing data instead of replaying the import.

### 4. Connect and work through the labs

Connect to your SQL server using an authorized Microsoft Entra account and select `ProjectClearPath` in each query window or notebook.

- Follow the original PDF alongside the supplement where one is provided.
- Run numbered SQL files individually, in order.
- Alternatively, open the lab notebook with the **MSSQL kernel** and select the target database. These are SQL notebooks, not Python notebooks.
- Run one notebook cell at a time, **not Run All**. Notebooks and SQL files are alternative ways to perform the same exercises; running both repeats the work and any billable calls.
- Stop on errors. Inspect existing objects before creation, and do not delete working objects simply to replay a lab.
- Run each complete procedure-definition script in its own batch. `GO` is a client batch separator.

## Lab guide

| Lab | What you build or investigate | Start here |
| --- | --- | --- |
| **1: Search quality problems** | Full-text catalog/index and comparisons using `LIKE`, `CONTAINS`, and `FREETEXT` | [PDF](./lab-files/Lab%2001/Lab%2001%20-%20SQLAI%20-%20Search%20Quality%20Problems.pdf), [SQL](./lab-files/Lab%2001/sql/), [notebook](./lab-files/Lab%2001/notebook/lab-01.ipynb) |
| **2: Deploy the embedding model** | Azure OpenAI resource, embedding deployment, endpoint, and authentication configuration | [Supplement and PDF link](./lab-files/Lab%2002/SUPPLEMENT.md) |
| **3: Connect SQL to the model** | Database master key, scoped credential, external model, and a live embedding connectivity check | [Supplement](./lab-files/Lab%2003/SUPPLEMENT.md), [SQL](./lab-files/Lab%2003/sql/), [notebook](./lab-files/Lab%2003/notebook/lab-03.ipynb) |
| **4: Generate embeddings** | FullCase and SymptomsOnly vectors, coverage validation, and a cosine vector index | [Supplement](./lab-files/Lab%2004/SUPPLEMENT.md), [SQL](./lab-files/Lab%2004/sql/), [notebook](./lab-files/Lab%2004/notebook/lab-04.ipynb) |
| **5: Semantic retrieval** | Vector search, relational filtering, approximate search, and `dbo.usp_FindSimilarClinicalCases` | [Supplement](./lab-files/Lab%2005/SUPPLEMENT.md), [SQL](./lab-files/Lab%2005/sql/), [notebook](./lab-files/Lab%2005/notebook/lab-05.ipynb) |
| **6: Hybrid search** | Keyword and vector candidate retrieval combined through reciprocal rank fusion in `dbo.usp_RRFSearchClinicalCases` | [Supplement](./lab-files/Lab%2006/SUPPLEMENT.md), [SQL](./lab-files/Lab%2006/sql/), [notebook](./lab-files/Lab%2006/notebook/lab-06.ipynb) |
| **7: Generated review brief** | A separate chat deployment and `dbo.usp_ClearPath_RAG_Search`, returning retrieved cases and an AI-generated summary | [Supplement](./lab-files/Lab%2007/SUPPLEMENT.md), [SQL](./lab-files/Lab%2007/sql/), [notebook](./lab-files/Lab%2007/notebook/lab-07.ipynb) |

Lab 2 is portal-based and has no SQL notebook. Complete the labs in order, including full-text population and embedding coverage checks before dependent searches.

## Verification checkpoints

- **Data import:** 207 source cases for the unchanged supplied CSV.
- **Lab 1:** full-text index population completes before full-text searches.
- **Lab 3:** [connectivity verification](./lab-files/Lab%2003/sql/06-verify-sql-embedding-connection.sql) returns `embedding_openai_text3_small`, `1536` dimensions, and `float32`. It makes one billable embedding request.
- **Lab 4:** 207 FullCase and 207 SymptomsOnly embeddings, with no missing case/type pairs, duplicates, or NULL vectors. Finish verification before creating the vector index.
- **Labs 5 and 6:** queries execute successfully and return the documented result shapes. Evaluate the actual cases and ranking rather than expecting identical screenshots or a fixed result count.
- **Lab 7:** both retrieved cases and a nonempty `ClinicalSummary` are returned. A NULL summary is not success; confirm the separate chat deployment and investigate the actual API response.

Counts change if you intentionally change the source dataset. Historical success notes in the supplements do not establish current resource health.

## Run ClearPath Case Explorer

The optional app has three chapters:

1. **The search problem:** explore text searches and pin an opening query.
2. **Meaning + keywords:** compare a text baseline with semantic and hybrid retrieval.
3. **The review brief:** retrieve historical cases and generate a review summary.

From the repository root, set your database connection for the current PowerShell process:

```powershell
az login

$env:ConnectionStrings__ClearPath = 'Server=tcp:<YOUR_SQL_SERVER>.database.windows.net,1433;Database=ProjectClearPath;Authentication=Active Directory Default;Encrypt=True;TrustServerCertificate=False;Connect Timeout=30'

dotnet run --project '.\app\ClearPath' --urls http://localhost:5087
```

Open **http://localhost:5087**. The process-local override avoids editing saved connection settings, which otherwise point to the author's environment.

The app uses Microsoft Entra authentication for SQL and calls the procedures built in the labs. It does not deploy resources, create database objects, or generate stored case embeddings. Its opening needs Lab 1; semantic/hybrid comparison needs Labs 1-6; the review brief needs the Lab 7 setup as well.

Keep the app bound to **localhost**. It is a local presenter tool without application user authentication or production tenant isolation. Its `/api/health` endpoint checks the web process only, not SQL or model readiness.

See the [application README](./app/README.md) for permissions, request costs, presenter walkthroughs, and behavior details.

### Application tests

```powershell
dotnet test '.\app\ClearPath.Tests'
dotnet build '.\app\ClearPath' --no-restore
```

Tests use fixtures and do not make live SQL or model requests. Rehearse the actual searches separately against your prepared environment.

## Authentication, secrets, and costs

**SQL sign-in and model authentication are separate.** Your Microsoft Entra identity connects to SQL. The adapted SQL-to-Azure-OpenAI path uses an API key protected by a database-scoped credential; that key is not a SQL login.

- Never save real API keys in scripts, notebooks, configuration, screenshots, chat, or source control.
- The Lab 3 credential script contains a placeholder. Supply a real key only through an approved private workflow; do not enter it into a saved notebook. Unsaved query windows can still be captured by client history or recovery features.
- API-key authentication must be permitted by organizational policy. It does not bypass network restrictions.
- Lab 4 makes billable requests for missing embeddings in both strategies. Run one loader at a time; successful completed pairs are preserved when rerunning after a resolved failure.
- Semantic and hybrid searches make billable query-embedding requests. Lab 7 also makes a billable chat request. Repeated execution and eligible retries can add costs.
- Do not remove shared resources at cleanup. Remove only approved lab-specific resources and temporary access rules.

## Troubleshooting

| Symptom | Where to start |
| --- | --- |
| SQL connection or import fails | Check Azure CLI sign-in/subscription, database permissions, server name, and approved firewall/private-network access. |
| Credential or model already exists | Inspect the existing objects using the Lab 3 read-only scripts; do not recreate them for review. |
| Embedding request fails or has the wrong dimensions | Review the [Lab 3 supplement](./lab-files/Lab%2003/SUPPLEMENT.md) for endpoint, credential, deployment, and SQL-side connectivity checks. |
| Embedding load stops | Follow the [Lab 4 recovery guidance](./lab-files/Lab%2004/SUPPLEMENT.md). Resolve the reported failure, then rerun the same loader without deleting completed work. |
| Full-text or hybrid search fails | Confirm Lab 1 index population, valid full-text keyword syntax, and the [Lab 6 prerequisites](./lab-files/Lab%2006/SUPPLEMENT.md). |
| Chat returns NULL or `DeploymentNotFound` | Follow the [Lab 7 troubleshooting guide](./lab-files/Lab%2007/SUPPLEMENT.md). The embedding deployment does not supply chat completions. |
| HTTP 401, 403, 404, or 429 | Check the actual error: authentication, network/policy access, endpoint/deployment, or quota/rate limits respectively. Avoid repeated blind retries. |
| App starts but searches fail | A healthy web process does not prove database/model access. Check the configured connection, prerequisite procedures, permissions, and local server logs. |

When sharing diagnostics, omit credentials and sensitive request/response content. Search relevance, model output, timing, and approximate result order are not guaranteed.
