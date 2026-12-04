# Creates the storage account for the Terraform remote state.
# Run once, manually, after `az login`. Safe to re-run.

$ErrorActionPreference = 'Stop'

$Location       = 'swedencentral'
$ResourceGroup  = 'rg-iacapp-tfstate'
$StorageAccount = 'stiacapptfstateds'
$Container      = 'tfstate'
$Tags           = @('project=iacapp', 'managed-by=bootstrap-script', 'owner=ds')

# Native commands don't honor $ErrorActionPreference, so check the exit code.
function Invoke-AzCli {
    az @args
    if ($LASTEXITCODE -ne 0) { throw "'az $args' failed with exit code $LASTEXITCODE." }
}

# Not registered by default on a new subscription.
Invoke-AzCli provider register --namespace Microsoft.Storage --wait

# Separate resource group so `terraform destroy` never touches the state.
Invoke-AzCli group create --name $ResourceGroup --location $Location --tags @Tags --output none

# Entra ID auth only (shared keys disabled).
Invoke-AzCli storage account create `
    --name $StorageAccount `
    --resource-group $ResourceGroup `
    --location $Location `
    --sku Standard_LRS `
    --kind StorageV2 `
    --min-tls-version TLS1_2 `
    --allow-blob-public-access false `
    --allow-shared-key-access false `
    --tags @Tags `
    --output none

# Versioning and soft delete to recover a broken or deleted state file.
Invoke-AzCli storage account blob-service-properties update `
    --account-name $StorageAccount `
    --resource-group $ResourceGroup `
    --enable-versioning true `
    --enable-delete-retention true --delete-retention-days 7 `
    --enable-container-delete-retention true --container-delete-retention-days 7 `
    --output none

# Created via the management plane, so no data-plane role is needed yet.
Invoke-AzCli storage container-rm create `
    --storage-account $StorageAccount `
    --resource-group $ResourceGroup `
    --name $Container `
    --output none

# Owner does not include blob data access.
$UserId    = az ad signed-in-user show --query id --output tsv
$AccountId = az storage account show --name $StorageAccount --resource-group $ResourceGroup --query id --output tsv
Invoke-AzCli role assignment create `
    --assignee-object-id $UserId `
    --assignee-principal-type User `
    --role 'Storage Blob Data Contributor' `
    --scope $AccountId `
    --output none

Write-Host "Done: $StorageAccount/$Container in $ResourceGroup. Role propagation may take a few minutes."
