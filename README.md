# azure-iac-app

Microsoft Azure infrastructure for a containerized application, managed as Infrastructure as Code with Terraform. The demo application runs on Azure Kubernetes Service (AKS) and its images are stored in Azure Container Registry (ACR). CI/CD with GitHub Actions is in progress.

The project is part of an engineering thesis, *"Deploying cloud infrastructure in Microsoft Azure for a containerized application using the Infrastructure as Code approach"* (West Pomeranian University of Technology in Szczecin, Faculty of Computer Science and Information Technology).

## Repository layout

| Directory | Contents |
|---|---|
| `app/` | Demo application (FastAPI backend, nginx frontend, PostgreSQL) |
| `infra/` | Terraform configuration |
| `k8s/` | Kubernetes manifests |
| `.github/workflows/` | CI/CD pipelines |

Setup and deployment instructions will be added as the implementation progresses.
