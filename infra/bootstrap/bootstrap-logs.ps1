# Creates the storage account for the VNet flow logs.
# Run once, manually, after `az login`. Safe to re-run.

$ErrorActionPreference = 'Stop'

$Location       = 'swedencentral' # must be the region of the VNet
$ResourceGroup  = 'rg-iacapp-logs'
$StorageAccount = 'stiacappflowds'
$Tags           = @('project=iacapp', 'managed-by=bootstrap-script', 'owner=ds')

# Native commands don't honor $ErrorActionPreference, so check the exit code.
function Invoke-AzCli {
    az @args
    if ($LASTEXITCODE -ne 0) { throw "'az $args' failed with exit code $LASTEXITCODE." }
}

# Separate resource group so the logs outlive `terraform destroy`.
Invoke-AzCli group create --name $ResourceGroup --location $Location --tags @Tags --output none

# Shared keys stay enabled: azurerm cannot set a managed identity on a flow log.
Invoke-AzCli storage account create `
    --name $StorageAccount `
    --resource-group $ResourceGroup `
    --location $Location `
    --sku Standard_LRS `
    --kind StorageV2 `
    --min-tls-version TLS1_2 `
    --allow-blob-public-access false `
    --allow-shared-key-access true `
    --tags @Tags `
    --output none

Write-Host "Done: $StorageAccount in $ResourceGroup."
