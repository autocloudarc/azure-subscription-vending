#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Setup script for Azure Key Vault integration with sub-vending-app
    
.DESCRIPTION
    Creates Azure Key Vault, populates secrets, configures managed identity,
    and sets up RBAC permissions following landing-zone-accelerator best practices
    
.PARAMETER KeyVaultName
    Name of the Key Vault (default: kv-subvending-001)
    
.PARAMETER ResourceGroup
    Azure resource group (default: sql-rgp-01)
    
.PARAMETER Location
    Azure region (default: eastus)
    
.PARAMETER SubscriptionId
    Azure subscription ID
    
.PARAMETER AppName
    App Service name for Managed Identity
    
.EXAMPLE
    .\Setup-KeyVault.ps1 -SubscriptionId "dee9fea3-65b6-45ad-8b44-f38b05c31fa9" -AppName "app-subvending-001"

.NOTES
    Requires: Azure CLI, Owner or Contributor role on the subscription
#>

#requires -version 7
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory = $false)]
    [string]$KeyVaultName = "kv-subvending-001",
    
    [Parameter(Mandatory = $false)]
    [string]$ResourceGroup = "rg-ops-tier-dev",
    
    [Parameter(Mandatory = $false)]
    [string]$Location = "eastus",
    
    [Parameter(Mandatory = $true)]
    [string]$SubscriptionId,
    
    [Parameter(Mandatory = $false)]
    [string]$AppName = "app-subvending-001",
    
    [Parameter(Mandatory = $false)]
    [string]$DBServer = "svr-ghc-01.database.windows.net",
    
    [Parameter(Mandatory = $false)]
    [string]$DBName = "vending",
    
    [Parameter(Mandatory = $false)]
    [string]$DBUser = "sqladmin",
    
    [Parameter(Mandatory = $false)]
    [securestring]$DBPassword,
    
    [Parameter(Mandatory = $false)]
    [string]$TenantId = "54d665dd-30f1-45c5-a8d5-d6ffcdb518f9",
    
    [Parameter(Mandatory = $false)]
    [string]$ClientId = "e2b32ec9-ce30-4807-b58c-77c25dbd321c"
)

# Set strict error handling
$ErrorActionPreference = "Stop"

# Helper function: Color-coded output
function Write-Status {
    param([string]$Message, [ValidateSet("Success", "Warning", "Error", "Info", "Debug")][string]$Type = "Info")
    
    $colors = @{
        Success = @{FG = "Green"; Symbol = "✅" }
        Warning = @{FG = "Yellow"; Symbol = "⚠️ " }
        Error   = @{FG = "Red"; Symbol = "❌" }
        Info    = @{FG = "Cyan"; Symbol = "ℹ️ " }
        Debug   = @{FG = "Gray"; Symbol = "🔍" }
    }
    
    $config = $colors[$Type]
    Write-Host "$($config.Symbol) $Message" -ForegroundColor $config.FG
} # end Write-Status

# Helper function: Validate prerequisites
function Test-Prerequisites {
    Write-Status "Verifying prerequisites..." "Info"
    
    # Check Azure CLI
    try {
        $azVersion = az version --query '\"azure-cli\"' -o tsv
        Write-Status "Azure CLI version: $azVersion" "Success"
    }
    catch {
        Write-Status "Azure CLI not found. Please install it from https://aka.ms/azure-cli" "Error"
        exit 1
    } # end try-catch
    
    # Check authentication
    try {
        $account = az account show --query "name" -o tsv
        Write-Status "Authenticated as: $account" "Success"
    }
    catch {
        Write-Status "Not authenticated to Azure. Run: az login" "Error"
        exit 1
    } # end try-catch
    
} # end Test-Prerequisites

# Helper function: Create Key Vault
function New-AzureKeyVault {
    param([string]$VaultName, [string]$RG, [string]$Location)
    
    Write-Status "Checking if Key Vault '$VaultName' exists..." "Info"
    
    $exists = az keyvault show --name $VaultName --resource-group $RG --query "id" -o tsv 2>$null
    
    if ($exists) {
        Write-Status "Key Vault already exists: $exists" "Warning"
        return $exists
    }
    
    Write-Status "Creating Key Vault: $VaultName" "Info"
    
    if ($PSCmdlet.ShouldProcess($VaultName, "Create Key Vault")) {
        $result = az keyvault create `
            --name $VaultName `
            --resource-group $RG `
            --location $Location `
            --enable-rbac-authorization `
            --query "id" -o tsv
        
        Write-Status "Key Vault created successfully" "Success"
        return $result
    } # end if ShouldProcess
    
} # end New-AzureKeyVault

# Helper function: Store secrets in Key Vault
function New-KeyVaultSecret {
    param(
        [string]$VaultName,
        [string]$SecretName,
        [string]$SecretValue
    )
    
    Write-Status "Setting secret: $SecretName" "Info"
    
    if ($PSCmdlet.ShouldProcess($SecretName, "Set Key Vault Secret")) {
        az keyvault secret set `
            --vault-name $VaultName `
            --name $SecretName `
            --value $SecretValue | Out-Null
        
        Write-Status "Secret '$SecretName' set successfully" "Success"
    } # end if ShouldProcess
    
} # end New-KeyVaultSecret

# Helper function: Assign RBAC role
function Add-KeyVaultRoleAssignment {
    param(
        [string]$VaultName,
        [string]$RG,
        [string]$PrincipalId,
        [string]$Role = "Key Vault Secrets User"
    )
    
    Write-Status "Assigning RBAC role: $Role" "Info"
    
    if ($PSCmdlet.ShouldProcess($PrincipalId, "Assign RBAC role")) {
        az role assignment create `
            --role "$Role" `
            --assignee-object-id $PrincipalId `
            --scope "/subscriptions/$SubscriptionId/resourcegroups/$RG/providers/Microsoft.KeyVault/vaults/$VaultName" | Out-Null
        
        Write-Status "RBAC role assigned successfully" "Success"
    } # end if ShouldProcess
    
} # end Add-KeyVaultRoleAssignment

# ============================================
# Main Script Execution
# ============================================

Write-Status "Starting Key Vault setup for Azure Landing Zones Orchestrator" "Info"
Write-Host ""

# Phase 0: Prerequisites
Write-Status "PHASE 0: Prerequisites Validation" "Info"
Test-Prerequisites

# Set subscription context
Write-Status "Setting subscription context: $SubscriptionId" "Info"
az account set --subscription $SubscriptionId

# Phase 1: Create Key Vault
Write-Status "PHASE 1: Key Vault Creation" "Info"
$vaultId = New-AzureKeyVault -VaultName $KeyVaultName -RG $ResourceGroup -Location $Location

# Phase 2: Populate Secrets
Write-Status "PHASE 2: Populating Secrets" "Info"

New-KeyVaultSecret -VaultName $KeyVaultName -SecretName "db-server" -SecretValue $DBServer
New-KeyVaultSecret -VaultName $KeyVaultName -SecretName "db-database" -SecretValue $DBName
New-KeyVaultSecret -VaultName $KeyVaultName -SecretName "db-user" -SecretValue $DBUser

# Handle password - prompt if not provided
if (-not $DBPassword) {
    Write-Status "Database password not provided as parameter" "Warning"
    $securePass = Read-Host "Enter database password" -AsSecureString
    $DBPassword = $securePass
} # end if

$plainPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto([System.Runtime.InteropServices.Marshal]::SecureStringToCoTaskMemUnicode($DBPassword))
New-KeyVaultSecret -VaultName $KeyVaultName -SecretName "db-password" -SecretValue $plainPassword

New-KeyVaultSecret -VaultName $KeyVaultName -SecretName "azure-subscription-id" -SecretValue $SubscriptionId
New-KeyVaultSecret -VaultName $KeyVaultName -SecretName "azure-tenant-id" -SecretValue $TenantId
New-KeyVaultSecret -VaultName $KeyVaultName -SecretName "azure-client-id" -SecretValue $ClientId

# Phase 3: Configure Managed Identity
Write-Status "PHASE 3: Configuring Managed Identity" "Info"

Write-Status "Enabling System Assigned Managed Identity on App Service: $AppName" "Info"

if ($PSCmdlet.ShouldProcess($AppName, "Enable Managed Identity")) {
    $identity = az webapp identity assign `
        --name $AppName `
        --resource-group $ResourceGroup `
        --identities [system] `
        --query "principalId" -o tsv
    
    if ($identity) {
        Write-Status "Managed Identity enabled with Principal ID: $identity" "Success"
        
        # Phase 4: Assign RBAC Permissions
        Write-Status "PHASE 4: Assigning RBAC Permissions" "Info"
        
        # Wait a moment for the principal to be created
        Start-Sleep -Seconds 5
        
        Add-KeyVaultRoleAssignment -VaultName $KeyVaultName -RG $ResourceGroup -PrincipalId $identity
    }
    else {
        Write-Status "Failed to retrieve Managed Identity principal ID" "Error"
        exit 1
    } # end if-else
} # end if ShouldProcess

# Phase 5: Verify Setup
Write-Status "PHASE 5: Verifying Setup" "Info"

Write-Status "Listing secrets in Key Vault:" "Info"
az keyvault secret list --vault-name $KeyVaultName --query "[].name" -o table

Write-Status "Checking RBAC assignments:" "Info"
az role assignment list --scope "/subscriptions/$SubscriptionId/resourcegroups/$ResourceGroup/providers/Microsoft.KeyVault/vaults/$KeyVaultName" --query "[].{roleDefinitionName:roleDefinitionName, principalName:principalName}" -o table

# Final Summary
Write-Host ""
Write-Status "═══════════════════════════════════════════════════════════" "Success"
Write-Status "Key Vault Setup Complete!" "Success"
Write-Status "═══════════════════════════════════════════════════════════" "Success"
Write-Host ""
Write-Status "Next Steps:" "Info"
Write-Host "  1. Update your .env.production with: KEY_VAULT_NAME=$KeyVaultName" -ForegroundColor Cyan
Write-Host "  2. Install Azure SDK packages: npm install @azure/identity @azure/keyvault-secrets" -ForegroundColor Cyan
Write-Host "  3. Deploy the updated API code to App Service" -ForegroundColor Cyan
Write-Host "  4. Monitor Key Vault access: az monitor activity-log list --resource-group $ResourceGroup" -ForegroundColor Cyan
Write-Host ""

# end Main Script Execution
