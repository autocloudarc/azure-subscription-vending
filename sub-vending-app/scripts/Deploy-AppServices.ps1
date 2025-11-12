#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Deploy Azure App Services infrastructure for sub-vending-app
    
.DESCRIPTION
    Creates App Service Plans and App Services for frontend and backend
    using Bicep templates following Azure Landing Zone best practices
    
.PARAMETER ResourceGroup
    Azure resource group name (default: rg-ops-tier-dev)
    
.PARAMETER Location
    Azure region (default: eastus)
    
.PARAMETER SubscriptionId
    Azure subscription ID (required)
    
.PARAMETER WhatIf
    Preview deployment without making changes
    
.EXAMPLE
    .\Deploy-AppServices.ps1 -SubscriptionId "dee9fea3-65b6-45ad-8b44-f38b05c31fa9"

.EXAMPLE
    .\Deploy-AppServices.ps1 -SubscriptionId "dee9fea3-65b6-45ad-8b44-f38b05c31fa9" -WhatIf

.NOTES
    Requires: Azure CLI with Bicep support
    Author: GitHub Copilot
    Version: 1.0
#>

#requires -version 7
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory = $false)]
    [string]$ResourceGroup = "rg-ops-tier-dev",
    
    [Parameter(Mandatory = $false)]
    [string]$Location = "eastus",
    
    [Parameter(Mandatory = $true)]
    [string]$SubscriptionId,
    
    [Parameter(Mandatory = $false)]
    [string]$BasePath = $(git rev-parse --show-toplevel 2>$null)
)

# Set strict error handling
$ErrorActionPreference = "Stop"

# ============================================
# Helper Functions
# ============================================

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

function Test-Prerequisites {
    Write-Status "Verifying prerequisites..." "Info"
    
    # Check Azure CLI
    try {
        $azVersion = az version --query '"azure-cli"' -o tsv
        Write-Status "Azure CLI version: $azVersion" "Success"
    }
    catch {
        Write-Status "Azure CLI not found. Install from: https://aka.ms/azure-cli" "Error"
        exit 1
    } # end try-catch
    
    # Check Bicep
    try {
        $bicepVersion = az bicep version
        Write-Status "Bicep version: $bicepVersion" "Success"
    }
    catch {
        Write-Status "Bicep not installed. Installing..." "Warning"
        az bicep install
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

function Test-ResourceGroup {
    param([string]$RG, [string]$Loc)
    
    Write-Status "Checking resource group: $RG" "Info"
    
    $exists = az group show --name $RG --query "id" -o tsv 2>$null
    
    if ($exists) {
        Write-Status "Resource group already exists" "Success"
        return $true
    }
    
    Write-Status "Resource group does not exist. Creating..." "Warning"
    
    if ($PSCmdlet.ShouldProcess($RG, "Create Resource Group")) {
        az group create --name $RG --location $Loc | Out-Null
        Write-Status "Resource group created successfully" "Success"
        return $true
    }
    
    return $false
} # end Test-ResourceGroup

function Invoke-BicepDeployment {
    param(
        [string]$TemplateFile,
        [string]$ParametersFile,
        [string]$RG,
        [string]$DeploymentName
    )
    
    Write-Status "Deploying Bicep template..." "Info"
    Write-Status "Template: $TemplateFile" "Debug"
    Write-Status "Parameters: $ParametersFile" "Debug"
    Write-Status "Resource Group: $RG" "Debug"
    
    if ($PSCmdlet.ShouldProcess($DeploymentName, "Deploy Bicep Template")) {
        try {
            $result = az deployment group create `
                --resource-group $RG `
                --template-file $TemplateFile `
                --parameters $ParametersFile `
                --name $DeploymentName `
                --query "{State:properties.provisioningState, Outputs:properties.outputs}" `
                -o json | ConvertFrom-Json
            
            if ($result.State -eq "Succeeded") {
                Write-Status "Deployment completed successfully" "Success"
                return $result
            }
            else {
                Write-Status "Deployment state: $($result.State)" "Warning"
                return $result
            } # end if-else
        }
        catch {
            Write-Status "Deployment failed: $_" "Error"
            
            # Get deployment error details
            Write-Status "Fetching deployment logs..." "Info"
            az deployment group show `
                --resource-group $RG `
                --name $DeploymentName `
                --query "properties.error" -o json
            
            exit 1
        } # end try-catch
    } # end if ShouldProcess
    
} # end Invoke-BicepDeployment

function Show-DeploymentOutputs {
    param($Outputs)
    
    Write-Host ""
    Write-Status "═══════════════════════════════════════════════════════════" "Success"
    Write-Status "Deployment Outputs" "Success"
    Write-Status "═══════════════════════════════════════════════════════════" "Success"
    
    if ($Outputs) {
        $Outputs.PSObject.Properties | ForEach-Object {
            $name = $_.Name
            $value = $_.Value.value
            Write-Host "  $name : " -NoNewline -ForegroundColor Cyan
            Write-Host "$value" -ForegroundColor White
        } # end ForEach-Object
    }
    else {
        Write-Status "No outputs available" "Warning"
    } # end if-else
    
    Write-Host ""
} # end Show-DeploymentOutputs

# ============================================
# Main Script Execution
# ============================================

Write-Status "Starting Azure App Services deployment for Sub-Vending App" "Info"
Write-Host ""

# Determine script directory
if (-not $BasePath) {
    $BasePath = Split-Path -Parent $PSScriptRoot
} # end if

$infraPath = Join-Path $BasePath "sub-vending-app" "infrastructure"
$templateFile = Join-Path $infraPath "app-services.bicep"
$parametersFile = Join-Path $infraPath "app-services.bicepparam"

# Verify files exist
if (-not (Test-Path $templateFile)) {
    Write-Status "Template file not found: $templateFile" "Error"
    exit 1
} # end if

if (-not (Test-Path $parametersFile)) {
    Write-Status "Parameters file not found: $parametersFile" "Error"
    exit 1
} # end if

# Phase 0: Prerequisites
Write-Status "PHASE 0: Prerequisites Validation" "Info"
Test-Prerequisites

# Set subscription context
Write-Status "Setting subscription context: $SubscriptionId" "Info"
az account set --subscription $SubscriptionId

# Phase 1: Resource Group
Write-Status "PHASE 1: Resource Group Validation" "Info"
$rgExists = Test-ResourceGroup -RG $ResourceGroup -Loc $Location

if (-not $rgExists) {
    Write-Status "Failed to create or validate resource group" "Error"
    exit 1
} # end if

# Phase 2: Bicep Template Validation
Write-Status "PHASE 2: Template Validation" "Info"
Write-Status "Validating Bicep template..." "Info"

try {
    az deployment group validate `
        --resource-group $ResourceGroup `
        --template-file $templateFile `
        --parameters $parametersFile | Out-Null
    
    Write-Status "Template validation successful" "Success"
}
catch {
    Write-Status "Template validation failed: $_" "Error"
    exit 1
} # end try-catch

# Phase 3: Deploy Infrastructure
Write-Status "PHASE 3: Infrastructure Deployment" "Info"

$deploymentName = "deploy-app-services-$(Get-Date -Format 'yyyyMMddHHmmss')"
$deploymentResult = Invoke-BicepDeployment `
    -TemplateFile $templateFile `
    -ParametersFile $parametersFile `
    -RG $ResourceGroup `
    -DeploymentName $deploymentName

# Phase 4: Display Results
Write-Status "PHASE 4: Deployment Summary" "Info"
Show-DeploymentOutputs -Outputs $deploymentResult.Outputs

# Phase 5: Post-Deployment Validation
Write-Status "PHASE 5: Post-Deployment Validation" "Info"

Write-Status "Verifying App Services..." "Info"

# Check backend App Service
$backendExists = az webapp show --name "api-subvending-001" --resource-group $ResourceGroup --query "id" -o tsv 2>$null
if ($backendExists) {
    Write-Status "Backend App Service created: api-subvending-001" "Success"
}
else {
    Write-Status "Backend App Service not found" "Warning"
} # end if-else

# Check frontend App Service
$frontendExists = az webapp show --name "app-subvending-001" --resource-group $ResourceGroup --query "id" -o tsv 2>$null
if ($frontendExists) {
    Write-Status "Frontend App Service created: app-subvending-001" "Success"
}
else {
    Write-Status "Frontend App Service not found" "Warning"
} # end if-else

# Final Summary
Write-Host ""
Write-Status "═══════════════════════════════════════════════════════════" "Success"
Write-Status "Deployment Complete!" "Success"
Write-Status "═══════════════════════════════════════════════════════════" "Success"
Write-Host ""

Write-Status "Next Steps:" "Info"
Write-Host "  1. Run Setup-KeyVault.ps1 to configure Key Vault and Managed Identity" -ForegroundColor Cyan
Write-Host "  2. Deploy application code using GitHub Actions or manual deployment" -ForegroundColor Cyan
Write-Host "  3. Verify endpoints:" -ForegroundColor Cyan
Write-Host "     - Backend API: https://api-subvending-001.azurewebsites.net/api/health" -ForegroundColor Gray
Write-Host "     - Frontend: https://app-subvending-001.azurewebsites.net" -ForegroundColor Gray
Write-Host ""

# end Main Script Execution
