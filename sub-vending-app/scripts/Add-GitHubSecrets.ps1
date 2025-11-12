#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Add GitHub Secrets for CI/CD Pipeline
    
.DESCRIPTION
    Automates adding required GitHub secrets for the GitHub Actions CI/CD pipeline
    using GitHub CLI. Handles GitHub CLI installation and authentication.
    
.PARAMETER Owner
    GitHub repository owner (default: autocloudarc)
    
.PARAMETER Repo
    GitHub repository name (default: azure-landing-zones-orchestrator)
    
.PARAMETER ClientId
    Azure Client ID for Workload Identity (default: e2b32ec9-ce30-4807-b58c-77c25dbd321c)

.EXAMPLE
    .\Add-GitHubSecrets.ps1

.NOTES
    Requires: GitHub CLI (gh)
    Visit: https://cli.github.com/ to install if not present
#>

#requires -version 7
[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$Owner = "autocloudarc",
    
    [Parameter(Mandatory = $false)]
    [string]$Repo = "azure-landing-zones-orchestrator",
    
    [Parameter(Mandatory = $false)]
    [string]$ClientId = "e2b32ec9-ce30-4807-b58c-77c25dbd321c"
)

# Set strict error handling
$ErrorActionPreference = "Stop"

# ============================================
# Helper Functions
# ============================================

function Write-Status {
    param([string]$Message, [ValidateSet("Success", "Warning", "Error", "Info", "Debug")][string]$Type = "Info")
    
    $colors = @{
        Success = "Green"
        Warning = "Yellow"
        Error   = "Red"
        Info    = "Cyan"
        Debug   = "Gray"
    }
    
    $symbols = @{
        Success = "✅"
        Warning = "⚠️ "
        Error   = "❌"
        Info    = "ℹ️ "
        Debug   = "🔍"
    }
    
    Write-Host "$($symbols[$Type]) $Message" -ForegroundColor $colors[$Type]
} # end Write-Status

function Test-GitHubCliInstalled {
    Write-Status "Checking if GitHub CLI is installed..." "Info"
    
    try {
        $version = gh --version
        Write-Status "GitHub CLI found: $version" "Success"
        return $true
    }
    catch {
        Write-Status "GitHub CLI not found" "Error"
        return $false
    }
} # end Test-GitHubCliInstalled

function Install-GitHubCli {
    Write-Status "Installing GitHub CLI via Chocolatey..." "Info"
    
    # Check if Chocolatey is installed
    try {
        choco --version | Out-Null
    }
    catch {
        Write-Status "Chocolatey not found. Please install from: https://chocolatey.org/install" "Error"
        exit 1
    }
    
    try {
        choco install gh -y
        Write-Status "GitHub CLI installed successfully" "Success"
        
        # Verify installation
        $version = gh --version
        Write-Status "GitHub CLI version: $version" "Success"
        return $true
    }
    catch {
        Write-Status "Failed to install GitHub CLI: $_" "Error"
        return $false
    }
} # end Install-GitHubCli

function Test-GitHubAuthenticated {
    Write-Status "Checking GitHub authentication status..." "Info"
    
    try {
        $auth = gh auth status --show-token 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Status "Already authenticated to GitHub" "Success"
            return $true
        }
    }
    catch {
        # Not authenticated
    }
    
    return $false
} # end Test-GitHubAuthenticated

function Invoke-GitHubLogin {
    Write-Status "Authenticating with GitHub..." "Info"
    Write-Host "Opening GitHub login in browser. Please authenticate..." -ForegroundColor Yellow
    
    try {
        gh auth login --scopes "admin:repo_hook,repo,workflow" --web
        Write-Status "GitHub authentication successful" "Success"
        return $true
    }
    catch {
        Write-Status "GitHub authentication failed: $_" "Error"
        return $false
    }
} # end Invoke-GitHubLogin

function Add-GitHubSecret {
    param(
        [string]$SecretName,
        [string]$SecretValue,
        [string]$Owner,
        [string]$Repo
    )
    
    Write-Status "Adding secret: $SecretName" "Info"
    
    try {
        gh secret set $SecretName --body $SecretValue --repo "$Owner/$Repo"
        Write-Status "Secret '$SecretName' added successfully" "Success"
        return $true
    }
    catch {
        Write-Status "Failed to add secret '$SecretName': $_" "Error"
        return $false
    }
} # end Add-GitHubSecret

function Get-GitHubSecrets {
    param(
        [string]$Owner,
        [string]$Repo
    )
    
    Write-Status "Listing GitHub secrets for $Owner/$Repo..." "Info"
    
    try {
        gh secret list --repo "$Owner/$Repo"
        return $true
    }
    catch {
        Write-Status "Failed to list secrets: $_" "Error"
        return $false
    }
} # end Get-GitHubSecrets

# ============================================
# Main Execution
# ============================================

Write-Status "GitHub Secrets Setup for CI/CD Pipeline" "Info"
Write-Host ""

# Phase 1: Check GitHub CLI
Write-Status "PHASE 1: Verify GitHub CLI Installation" "Info"

if (-not (Test-GitHubCliInstalled)) {
    Write-Status "GitHub CLI is required. Installing..." "Warning"
    if (-not (Install-GitHubCli)) {
        Write-Status "Failed to install GitHub CLI. Please install manually from: https://cli.github.com/" "Error"
        exit 1
    }
} # end if

# Phase 2: GitHub Authentication
Write-Status "PHASE 2: GitHub Authentication" "Info"

if (-not (Test-GitHubAuthenticated)) {
    if (-not (Invoke-GitHubLogin)) {
        Write-Status "GitHub authentication is required. Exiting." "Error"
        exit 1
    }
} # end if

# Phase 3: Add Secrets
Write-Status "PHASE 3: Adding GitHub Secrets" "Info"

$secrets = @(
    @{
        Name  = "AZURE_CLIENT_ID"
        Value = $ClientId
        Desc  = "Azure Client ID for Workload Identity authentication"
    }
)

$secretsAdded = 0
$secretsFailed = 0

foreach ($secret in $secrets) {
    Write-Host ""
    Write-Host "Adding: $($secret.Name)" -ForegroundColor Cyan
    Write-Host "Description: $($secret.Desc)" -ForegroundColor Gray
    
    if (Add-GitHubSecret -SecretName $secret.Name -SecretValue $secret.Value -Owner $Owner -Repo $Repo) {
        $secretsAdded++
    }
    else {
        $secretsFailed++
    }
} # end foreach

# Phase 4: Verify
Write-Status "PHASE 4: Verify Secrets" "Info"
Write-Host ""

Get-GitHubSecrets -Owner $Owner -Repo $Repo

# Summary
Write-Host ""
Write-Status "═══════════════════════════════════════════════════════════" "Success"
Write-Status "GitHub Secrets Setup Complete!" "Success"
Write-Status "═══════════════════════════════════════════════════════════" "Success"
Write-Host ""

Write-Status "Summary:" "Info"
Write-Host "  Repository: $Owner/$Repo" -ForegroundColor Cyan
Write-Host "  Secrets Added: $secretsAdded" -ForegroundColor Cyan
Write-Host "  Secrets Failed: $secretsFailed" -ForegroundColor Cyan
Write-Host ""

if ($secretsFailed -eq 0) {
    Write-Status "✅ All secrets added successfully!" "Success"
    Write-Host ""
    Write-Status "Next Steps:" "Info"
    Write-Host "  1. Push your code to main branch" -ForegroundColor Cyan
    Write-Host "  2. GitHub Actions will automatically trigger" -ForegroundColor Cyan
    Write-Host "  3. Monitor deployment at: https://github.com/$Owner/$Repo/actions" -ForegroundColor Cyan
    Write-Host ""
}
else {
    Write-Status "⚠️ Some secrets failed to add. Please retry or add manually via GitHub UI." "Warning"
    Write-Host "  Manual setup: https://github.com/$Owner/$Repo/settings/secrets/actions" -ForegroundColor Cyan
} # end if-else

Write-Host ""
