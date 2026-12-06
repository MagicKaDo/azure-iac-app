# Creates the managed identities used by GitHub Actions (OIDC, no secrets).
# Run once, manually, after `az login` and bootstrap-state.ps1. Safe to re-run.

$ErrorActionPreference = 'Stop'

$Location       = 'swedencentral'
$ResourceGroup  = 'rg-iacapp-ci'
$StateAccount   = 'stiacapptfstateds'
$StateGroup     = 'rg-iacapp-tfstate'
# GitHub OIDC subject prefix with immutable owner and repository IDs
# (default for repositories created after July 15, 2026).
$GitHubSubject  = 'repo:MagicKaDo@38365134/azure-iac-app@1483558457'
$Tags           = @('project=iacapp', 'managed-by=bootstrap-script', 'owner=ds')

# Identity name -> GitHub environments allowed to use it.
$Identities = [ordered]@{
    'id-iacapp-ci-infra' = @('infra-plan', 'infra')
    'id-iacapp-ci-app'   = @('app')
}

# Roles the infra pipeline may assign (must match infra/rbac.tf).
$AssignableRoles = @(
    'Network Contributor'
    'AcrPull'
    'AcrPush'
    'Azure Kubernetes Service Cluster User Role'
    'Azure Kubernetes Service RBAC Writer'
    'Azure Kubernetes Service RBAC Cluster Admin'
)

# Native commands don't honor $ErrorActionPreference, so check the exit code.
function Invoke-AzCli {
    az @args
    if ($LASTEXITCODE -ne 0) { throw "'az $args' failed with exit code $LASTEXITCODE." }
}

# Not registered by default on a new subscription.
Invoke-AzCli provider register --namespace Microsoft.ManagedIdentity --wait

# Separate resource group so `terraform destroy` never touches the CI identities.
Invoke-AzCli group create --name $ResourceGroup --location $Location --tags @Tags --output none

foreach ($Name in $Identities.Keys) {
    Invoke-AzCli identity create --name $Name --resource-group $ResourceGroup --location $Location --tags @Tags --output none

    # Trust tokens from jobs that run in the given GitHub environments only.
    foreach ($Environment in $Identities[$Name]) {
        Invoke-AzCli identity federated-credential create `
            --name "github-$Environment" `
            --identity-name $Name `
            --resource-group $ResourceGroup `
            --issuer 'https://token.actions.githubusercontent.com' `
            --subject "$($GitHubSubject):environment:$Environment" `
            --audiences 'api://AzureADTokenExchange' `
            --output none
    }
}

# Roles for the infra pipeline. The app pipeline gets its roles from Terraform,
# because the registry and the cluster are recreated on every apply.
$InfraId        = az identity show --name 'id-iacapp-ci-infra' --resource-group $ResourceGroup --query principalId --output tsv
$SubscriptionId = az account show --query id --output tsv
$Subscription   = "/subscriptions/$SubscriptionId"
$StateAccountId = az storage account show --name $StateAccount --resource-group $StateGroup --query id --output tsv

Invoke-AzCli role assignment create `
    --assignee-object-id $InfraId `
    --assignee-principal-type ServicePrincipal `
    --role 'Contributor' `
    --scope $Subscription `
    --output none

Invoke-AzCli role assignment create `
    --assignee-object-id $InfraId `
    --assignee-principal-type ServicePrincipal `
    --role 'Storage Blob Data Contributor' `
    --scope $StateAccountId `
    --output none

# Role assignments are allowed only for the roles listed above, so the pipeline
# cannot grant itself (or anyone else) Owner or User Access Administrator.
$RoleGuids = ($AssignableRoles | ForEach-Object {
    az role definition list --name $_ --query '[0].name' --output tsv
}) -join ', '

$Condition = "((!(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})) OR " +
             "(@Request[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$RoleGuids})) AND " +
             "((!(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})) OR " +
             "(@Resource[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$RoleGuids}))"

Invoke-AzCli role assignment create `
    --assignee-object-id $InfraId `
    --assignee-principal-type ServicePrincipal `
    --role 'Role Based Access Control Administrator' `
    --scope $Subscription `
    --condition $Condition `
    --condition-version '2.0' `
    --output none

# Values for the GitHub environment variables (IDs, not secrets).
Write-Host "AZURE_TENANT_ID       = $(az account show --query tenantId --output tsv)"
Write-Host "AZURE_SUBSCRIPTION_ID = $SubscriptionId"
foreach ($Name in $Identities.Keys) {
    $ClientId = az identity show --name $Name --resource-group $ResourceGroup --query clientId --output tsv
    Write-Host "AZURE_CLIENT_ID ($($Identities[$Name] -join ', ')) = $ClientId"
}
Write-Host "Done. Role propagation may take a few minutes."
