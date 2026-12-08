# Project cleanup

Status: cleanup preview reviewed; live application retained for the demo.

## Before teardown

- Capture portfolio screenshots and the demo.
- Disable the Test and Build workflow in GitHub Actions.
- Wait for any running workflow to finish.
- Confirm the application resource group contains only project resources.
- Keep access to the remote Terraform state.

## Preview

From the infrastructure folder, run `terraform plan -destroy`.

The reviewed plan contained seven resources:
- Container App
- Container Apps environment
- Log Analytics workspace
- Deployment managed identity
- Federated identity credential
- Deployment role assignment
- Application resource group

## Execute only when teardown is intended

Run `terraform destroy` from the infrastructure folder.
Review the proposed deletions before confirming.

The live API will become unavailable.

## Resources outside this Terraform configuration

The state storage account tfstatekabiy1796641085 and resource group
rg-azure-task-tfstate were created separately using Azure CLI.

Retain them until teardown is verified and the state is no longer needed.
Retained storage and versions can continue generating costs.

GitHub repository, GHCR images, repository variables, and the
subscription budget require separate management.

The unrelated resource group iyin-rg is outside this project's cleanup.

## Verification

- Confirm the application resource group was removed.
- Confirm Terraform's managed resource list is empty.
- Review Cost Analysis after usage reporting catches up.
