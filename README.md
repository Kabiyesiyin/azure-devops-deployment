# Azure Task API — Automated Deployment with GitHub Actions

A Flask API deployed to Azure Container Apps using Docker, Terraform,
GitHub Actions, and OpenID Connect (OIDC).

This portfolio project demonstrates automated testing, container
publishing, infrastructure as code, deployment verification, monitoring,
and rollback.

## Live demo

[Open the API](https://ca-azure-task-dev.agreeableplant-499f6d6a.eastus.azurecontainerapps.io)

Endpoints:
- `/` — application information
- `/health` — health response
- `/version` — application version
- `/tasks` — list tasks with GET or create a task with POST

The demo may take time to respond after scaling to zero.
Availability depends on the Azure resources remaining deployed.

Use sample data only. The API has no authentication and stores tasks
in memory. Tasks reset when the application process restarts.

## Architecture

```mermaid
flowchart TD
    Git["GitHub repository: main"] --> CI["GitHub Actions"]
    CI -->|"Publish tested image"| Registry["GitHub Container Registry"]
    CI -->|"OIDC authentication"| Identity["Azure deployment identity"]
    Identity -->|"App-scoped deployment access"| App["Azure Container App"]
    Registry -->|"Pull image"| App
    Terraform["Terraform CLI"] --> Environment["Container Apps environment"]
    Environment --> App
    Terraform -->|"Read and write state"| State["Azure Blob Storage"]
    App -->|"Console and system logs"| Logs["Log Analytics workspace"]
```

## Technology

| Component | Tool |
|---|---|
| API | Python and Flask |
| Application server | Gunicorn |
| Automated tests | pytest |
| Container packaging | Docker |
| CI/CD | GitHub Actions |
| Image registry | GitHub Container Registry |
| Hosting | Azure Container Apps, Consumption profile |
| Infrastructure | Terraform with the AzureRM provider |
| Deployment authentication | GitHub OIDC and Azure managed identity |
| Logs and metrics | Azure Monitor and Log Analytics |
| Terraform state | Azure Blob Storage |

## Repository layout

| Path | Purpose |
|---|---|
| `app/main.py` | Flask application |
| `tests/test_app.py` | Six automated tests |
| `Dockerfile` | Image build and Gunicorn startup |
| `.dockerignore` | Docker build-context exclusions |
| `.github/workflows/ci.yml` | Test, build, publish, and deploy workflow |
| `infrastructure/main.tf` | Provider configuration and resource group |
| `infrastructure/hosting.tf` | Hosting environment and logging workspace |
| `infrastructure/app.tf` | Container App configuration |
| `infrastructure/github-identity.tf` | OIDC trust and deployment permissions |
| `infrastructure/backend.tf` | Remote state configuration |
| `infrastructure/image.auto.tfvars` | Initial image reference |
| `docs/cleanup.md` | Teardown procedure and retained resources |

## Run locally

Prerequisites: Git, Python 3.12 with venv support, and Docker for
container exercises.

These commands use Bash, including Ubuntu on WSL2.

```bash
git clone https://github.com/Kabiyesiyin/azure-devops-deployment.git
cd azure-devops-deployment

python3 -m venv venv
source venv/bin/activate
python -m pip install -r requirements.txt

python -m pytest -v
python app/main.py
```

In another terminal:

```bash
curl http://localhost:5000/health
curl http://localhost:5000/version
curl http://localhost:5000/tasks
```

Create a sample task:

```bash
curl -X POST http://localhost:5000/tasks \
  -H "Content-Type: application/json" \
  -d '{"title":"Review deployment logs"}'
```

## Run with Docker

```bash
docker build -t azure-task-api:local .

docker run --rm -d \
  --name azure-task-demo \
  -p 127.0.0.1:8080:5000 \
  azure-task-api:local

curl http://localhost:8080/health
docker logs azure-task-demo
```

Run the tests inside a temporary container from the repository root:

```bash
docker run --rm \
  --mount "type=bind,source=$(pwd)/tests,target=/app/tests,readonly" \
  azure-task-api:local \
  python -m pytest -v -p no:cacheprovider tests/
```

Stop the demo container:

```bash
docker stop azure-task-demo
```

## CI/CD workflow

Pull requests targeting `main` run tests and build the image.

Pushes to `main`, and manual workflow runs on `main`, also:

1. Run the six Python tests.
2. Build the Docker image.
3. Run the tests inside the image.
4. Publish the tested image to GHCR with commit-SHA and `latest` tags.
5. Authenticate to Azure using OIDC.
6. Deploy the commit-SHA image to a new revision.
7. Wait for the new revision to become ready.
8. Check that the live health endpoint returns `healthy`.

The deployment job waits for the test-and-build job.
Deployment concurrency prevents simultaneous deployment jobs.

Required GitHub repository variables:
- `AZURE_CLIENT_ID`
- `AZURE_TENANT_ID`
- `AZURE_SUBSCRIPTION_ID`

Registry publishing uses the workflow's `GITHUB_TOKEN`.
Azure deployment does not require a stored client secret.

Commit-SHA tags identify builds; image digests identify exact image
contents. Tags can be overwritten, so they are not immutable digests.

## Infrastructure and state

Terraform manages seven resources:
- Application resource group
- Log Analytics workspace
- Container Apps environment
- Container App
- Deployment managed identity
- Federated identity credential
- Deployment role assignment

The state storage account and container were bootstrapped separately
using Azure CLI.

The Azure backend uses:
- Microsoft Entra authentication through Azure CLI
- Blob-based state locking
- Blob versioning
- Seven-day blob and container soft delete
- HTTPS with a minimum TLS version of 1.2
- Disabled anonymous blob access and shared-key authentication

Version retention is separate from the seven-day soft-delete window.

The backend configuration targets the project owner's storage account.
For your own deployment, first create your own backend storage and
permissions, update `backend.tf`, configure the GitHub repository trust,
and replace the image reference and GitHub variables.

Do not reuse the project owner's state or run an apply against it.
Do not commit state files, saved plans, credentials, or local state backups.

Terraform provisions the initial image. GitHub Actions manages subsequent
image releases. Terraform ignores changes to the container image and
revision suffix to avoid undoing pipeline deployments.

## Deployment access

The GitHub deployment identity has Container Apps Contributor access
scoped to this project's Container App.

Federated trust is restricted to the repository's `main` branch and uses
GitHub's subject format containing the owner and repository IDs.

The deployment identity does not need access to Terraform state because
the deployment workflow updates the app through Azure CLI.

## Monitoring and troubleshooting

The project uses:
- Console logs for Gunicorn startup and HTTP access logs
- System logs for platform events and scaling decisions
- KQL for searching saved logs
- Azure metrics for replica counts and resource usage

Example console-log query:

```kusto
ContainerAppConsoleLogs_CL
| where TimeGenerated > ago(24h)
| where ContainerAppName_s == "ca-azure-task-dev"
| project TimeGenerated, RevisionName_s, Log_s
| order by TimeGenerated desc
| take 30
```

Example system-log query:

```kusto
ContainerAppSystemLogs_CL
| where TimeGenerated > ago(24h)
| where ContainerAppName_s == "ca-azure-task-dev"
| project TimeGenerated, RevisionName_s, Log_s
| order by TimeGenerated desc
| take 30
```

Exercises completed:
- Correlated SIGTERM messages with a system event showing scale-down
  from one replica to zero.
- Viewed replica scaling on an Azure metrics chart.
- Generated a deliberate 404 and found the request using KQL.
- Observed a failed provisioning operation while the working API remained
  available, then restored successful provisioning through the pipeline.

The precise error for the deliberately failed update was not captured.

## Release and rollback exercise

1. Released API version `1.1.0`.
2. Verified the version endpoint after automated deployment.
3. Redeployed the previously working image for version `1.0.0`.
4. Verified HTTP 200 and version `1.0.0`.
5. Reverted the release commit with `git revert`.
6. Let CI/CD deploy the reverted source.

This demonstrated both deployment rollback and source reconciliation.
The verified version after the exercise was `1.0.0`.

## Cost controls and cleanup

The app uses zero minimum replicas and one maximum replica.

A subscription-wide monthly budget of USD 10 has actual-cost alerts at
80% and 100%. Budget alerts notify; they do not stop resources.

Compute, logging, storage, retained versions, and transactions may
generate costs. Review Cost Analysis and trial-credit expiry separately.

See [the cleanup procedure](docs/cleanup.md).
The state storage account remains outside the application's Terraform
destroy plan.

## Limitations and future improvements

- In-memory task storage is not durable or shared across instances.
- Public task endpoints have no authentication.
- Dependency ranges and image tags do not provide fully reproducible builds.
- Build provenance attestations are currently disabled following a GHCR
  publishing issue; the exact registry cause was not established.
- Infrastructure provisioning remains a local Terraform operation.
- Prometheus and Grafana are planned as a separate extension.
