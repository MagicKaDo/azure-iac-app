# azure-iac-app

Microsoft Azure infrastructure for a containerized application, managed as code with Terraform and deployed with GitHub Actions. The demo application, a simple to-do list, runs on Azure Kubernetes Service (AKS), and its images are stored in Azure Container Registry (ACR).

The project is part of an engineering thesis, *"Deployment of Cloud Infrastructure in Microsoft Azure for a Containerized Application Using the Infrastructure as Code Approach"* (West Pomeranian University of Technology in Szczecin, Faculty of Computer Science and Information Technology). The thesis describes the code as of commit `52fba65`.

The Azure environment was removed after the tests, so the application is no longer available online.

## Repository layout

| Path | Contents |
|---|---|
| `app/` | Demo application (FastAPI backend, nginx frontend) |
| `infra/` | Terraform configuration |
| `infra/bootstrap/` | One-time setup scripts (Terraform state, CI identities, flow logs) |
| `k8s/` | Kubernetes manifests (PostgreSQL, backend, frontend) |
| `.github/workflows/` | GitHub Actions workflows |
| `.github/scripts/` | Access checks used by the `security-tests` workflow |

## Workflows

| Workflow | Trigger | What it does |
|---|---|---|
| `infra` | Push to `main` that changes `infra/`, or manual | Runs `terraform plan`, waits for approval, then applies the changes. `destroy` is available in manual runs. |
| `app` | Push to `main` that changes `app/` or `k8s/`, or manual | Builds and pushes the images, deploys them to AKS and checks the public endpoint. |
| `security-tests` | Manual | Checks that the pipeline identities can do only what they are supposed to. |

The workflows log in to Azure with OpenID Connect, so no Azure credentials are stored in GitHub.

## Run locally

Requires Docker.

```sh
cp .env.example .env        # set your own DB_PASSWORD
docker compose up --build
```

The application is available at <http://localhost:8080>.

## Deploy to Azure

You need an Azure subscription with the Owner role and a quota of at least 4 vCPUs in the selected region, your own copy of this repository on GitHub, the Azure CLI and the GitHub CLI. The scripts are written for PowerShell. AKS and the other resources are billed while they exist.

1. **Change the names tied to this deployment.** Some of them must be globally unique:
   - the `ds` suffix in `infra/locals.tf`, and the matching names in `bootstrap-logs.ps1`, `app.yml`, `30-backend.yaml` and `40-frontend.yaml`,
   - the state storage account in `bootstrap-state.ps1`, `bootstrap-ci.ps1`, `versions.tf` and `security-tests.yml`,
   - the GitHub owner and repository, with their numeric IDs, in `$GitHubSubject` in `bootstrap-ci.ps1`.
2. **Run the setup scripts once**, in this order:

   ```powershell
   az login
   ./infra/bootstrap/bootstrap-state.ps1
   ./infra/bootstrap/bootstrap-ci.ps1
   ./infra/bootstrap/bootstrap-logs.ps1
   ```

3. **Configure GitHub.** Create the environments `infra-plan`, `infra` and `app`, limit them to the `main` branch and add a required reviewer to `infra`. Then set the variables:

   | Variable | Scope | Value |
   |---|---|---|
   | `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` | Repository | Printed by `bootstrap-ci.ps1` |
   | `CLUSTER_ADMIN_OBJECT_ID` | Repository | Entra ID object ID of the cluster admin |
   | `AZURE_CLIENT_ID` | Each environment | Printed by `bootstrap-ci.ps1` |

4. **Create the infrastructure**, approve the plan in GitHub, and deploy the application when the run has finished:

   ```powershell
   gh workflow run infra.yml -f action=apply
   gh workflow run app.yml
   ```

5. **Remove the environment** when it is no longer needed. This also deletes the application data:

   ```powershell
   gh workflow run infra.yml -f action=destroy
   ```

   The resource groups created by the setup scripts (`rg-iacapp-tfstate`, `rg-iacapp-ci`, `rg-iacapp-logs`) stay and have to be deleted separately.

The Kubernetes version is pinned in `infra/variables.tf`. Check that AKS still offers it before deploying.
