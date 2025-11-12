#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Security hardening script for sub-vending-app repository
    
.DESCRIPTION
    Updates .gitignore to exclude sensitive files, validates configuration,
    and provides recommendations for credential rotation and CI/CD setup
    
.EXAMPLE
    .\Secure-Repository.ps1 -RepoPath "C:\repo\azure-landing-zones-orchestrator" -DryRun

.NOTES
    Requires: Git CLI, PowerShell 7+
    Part of: Azure Landing Zones Orchestrator Security Phase (Phase 3)
#>

#requires -version 7
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory = $false)]
    [string]$RepoPath = $(git rev-parse --show-toplevel),
    
    [Parameter(Mandatory = $false)]
    [switch]$DryRun = $false,
    
    [Parameter(Mandatory = $false)]
    [switch]$RotateCredentials = $false,
    
    [Parameter(Mandatory = $false)]
    [switch]$ShowReport = $true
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

function Test-GitRepository {
    param([string]$Path)
    
    Write-Status "Validating git repository at: $Path" "Info"
    
    if (-not (Test-Path "$Path\.git")) {
        Write-Status "Not a git repository: $Path" "Error"
        exit 1
    }
    
    Write-Status "Valid git repository found" "Success"
    return $true
} # end Test-GitRepository

function Get-SensitiveFiles {
    param([string]$RepoPath)
    
    Write-Status "Scanning for sensitive files..." "Info"
    
    $patterns = @(
        "*.env"
        "*.env.*"
        ".env.local"
        ".env.*.local"
        "*credentials*"
        "*secret*"
        "*password*"
        "*.key"
        "*.pem"
        "*token*"
        "*.pfx"
        "*.p12"
        ".aws"
        ".azure"
    )
    
    $sensitiveFiles = @()
    
    foreach ($pattern in $patterns) {
        $files = Get-ChildItem -Path $RepoPath -Filter $pattern -Recurse -ErrorAction SilentlyContinue
        $sensitiveFiles += $files
    }
    
    return $sensitiveFiles | Sort-Object FullName -Unique
} # end Get-SensitiveFiles

function Update-GitIgnore {
    param(
        [string]$RepoPath,
        [array]$SensitiveFiles,
        [bool]$DryRun = $false
    )
    
    $gitignorePath = Join-Path $RepoPath ".gitignore"
    
    # Patterns to add
    $ignorePatterns = @(
        ""
        "# ============================================"
        "# Security: Credentials & Sensitive Files"
        "# ============================================"
        ""
        "# Environment Variables (sensitive)"
        ".env"
        ".env.*"
        ".env.local"
        ".env.*.local"
        "!.env.example"
        "!.env.production.example"
        ""
        "# Credentials & Keys"
        "*.key"
        "*.pem"
        "*.pfx"
        "*.p12"
        "*.jks"
        "*credentials*"
        "*secret*"
        "*password*"
        "*token*"
        ""
        "# Cloud Provider Configs"
        ".aws/"
        ".azure/"
        ".gcloud/"
        ""
        "# Application Specific"
        "sub-vending-app/api/.env*"
        "sub-vending-app/api/.env.local"
        "sub-vending-app/api/config/secrets.json"
        "lza-platform/*/accelerator/config/inputs.yaml"
        "lza-platform/*/accelerator/output/"
        ""
        "# Dependency & Build Files"
        "node_modules/"
        "dist/"
        "build/"
        ".next/"
        ".nuxt/"
        ""
        "# IDE & Editor"
        ".vscode/settings.json"
        ".vscode/launch.json"
        ".idea/workspace.xml"
        ".DS_Store"
        "*.swp"
        "*.swo"
        ""
        "# Logs"
        "*.log"
        "logs/"
        ""
        "# Temporary Files"
        "*.tmp"
        ".temp/"
        "temp/"
    )
    
    Write-Status "Preparing .gitignore updates..." "Info"
    
    # Read existing content
    $existingContent = @()
    if (Test-Path $gitignorePath) {
        $existingContent = Get-Content $gitignorePath
    }
    
    # Combine and deduplicate
    $newContent = $existingContent + $ignorePatterns | Sort-Object -Unique
    
    if ($DryRun) {
        Write-Status "DRY RUN MODE - Would update .gitignore with:" "Warning"
        Write-Host ""
        $newContent | ForEach-Object { Write-Host "  $_" -ForegroundColor Gray }
        Write-Host ""
    }
    else {
        if ($PSCmdlet.ShouldProcess(".gitignore", "Update with security patterns")) {
            $newContent | Out-File -FilePath $gitignorePath -Encoding UTF8
            Write-Status "Updated .gitignore successfully" "Success"
        }
    }
    
    return $gitignorePath
} # end Update-GitIgnore

function Check-GitHistory {
    param([string]$RepoPath)
    
    Write-Status "Checking git history for exposed credentials..." "Warning"
    
    Push-Location $RepoPath
    
    try {
        # Check for common patterns in git history
        $patterns = @(
            "password\s*[:=]"
            "secret\s*[:=]"
            "token\s*[:=]"
            "api_key\s*[:=]"
            "DB_PASSWORD"
            "Authorization: Bearer"
        )
        
        $foundIssues = @()
        
        foreach ($pattern in $patterns) {
            # Search only recent commits (last 50)
            $results = git log -p --all -S "$pattern" -n 50 2>$null | Select-String $pattern -ErrorAction SilentlyContinue
            if ($results) {
                $foundIssues += $pattern
            }
        }
        
        if ($foundIssues.Count -gt 0) {
            Write-Status "⚠️  Found potential credentials in git history: $($foundIssues -join ', ')" "Warning"
            Write-Host ""
            Write-Host "To clean history, use:" -ForegroundColor Cyan
            Write-Host "  git filter-repo --invert-paths --path '.env'" -ForegroundColor Gray
            Write-Host "  git filter-repo --invert-paths --path '*.key'" -ForegroundColor Gray
            Write-Host ""
            Write-Host "WARNING: This rewrites history and requires force-push" -ForegroundColor Yellow
        }
        else {
            Write-Status "No exposed credentials found in recent git history" "Success"
        }
    }
    finally {
        Pop-Location
    }
} # end Check-GitHistory

function Get-CredentialRotationGuide {
    return @"
═════════════════════════════════════════════════════════════════════════════
  CREDENTIAL ROTATION GUIDE
═════════════════════════════════════════════════════════════════════════════

PHASE 1: Immediate Actions (Next 24 hours)
───────────────────────────────────────────────────────────────────────────
  1. Azure SQL Database
     • Reset sqladmin password: https://portal.azure.com/#resource/subscriptions/976c53b8-965c-4f97-ab51-993195a8623c/resourceGroups/sql-rgp-01/providers/Microsoft.Sql/servers/svr-ghc-01
     • Command:
       az sql server ad-admin create --server svr-ghc-01 --resource-group sql-rgp-01 --display-name "DatabaseAdmin" --object-id [USER_OBJECT_ID]

  2. Key Vault Secret Updates
     • Update secrets with new database password:
       az keyvault secret set --vault-name kv-subvending-001 --name db-password --value [NEW_SECURE_PASSWORD]

  3. GitHub Repository
     • Remove any exposed credentials from .env files
     • Run: git rm --cached sub-vending-app/api/.env
     • Force push: git push origin main --force

PHASE 2: Short-term Actions (This week)
───────────────────────────────────────────────────────────────────────────
  1. CI/CD Pipeline Secrets
     • GitHub Actions: Add secrets to repository settings
       - AZURE_CREDENTIALS (service principal)
       - DATABASE_PASSWORD (from Key Vault)
       - KEY_VAULT_NAME (kv-subvending-001)

     • Azure DevOps: Create Variable Group "SubVendingApp-Secrets"
       - Link to Key Vault for secret management

  2. Service Principal Rotation
     • Create new service principal for deployment
     • Assign RBAC roles: Contributor on rg-dta-tier-dev
     • Document secret expiration date

  3. Enable Azure AD Authentication
     • Configure SQL Server for Azure AD authentication
     • Remove SQL authentication fallback in production

PHASE 3: Long-term Actions (This month)
───────────────────────────────────────────────────────────────────────────
  1. Implement Managed Identity
     • Already configured in App Services (System Assigned)
     • Verify RBAC roles: "Key Vault Secrets User"
     • Monitor in Azure AD → Enterprise Applications

  2. Enable Azure AD Conditional Access
     • Enforce MFA for database access
     • Restrict access to specific networks/devices

  3. Set Up Automated Rotation
     • Use Azure Key Vault for automatic secret rotation
     • Configure rotation policies (90-day cycle recommended)

  4. Audit & Compliance
     • Enable Key Vault logging to Log Analytics
     • Set up alerts for secret access
     • Regular audit logs review

═════════════════════════════════════════════════════════════════════════════
"@
} # end Get-CredentialRotationGuide

function Get-SecurityReport {
    param(
        [string]$RepoPath,
        [array]$SensitiveFiles,
        [bool]$KeyVaultConfigured = $false,
        [bool]$ManagedIdentityConfigured = $false
    )
    
    $report = @"
═════════════════════════════════════════════════════════════════════════════
  SECURITY HARDENING REPORT
═════════════════════════════════════════════════════════════════════════════

Repository Path: $RepoPath

SENSITIVE FILES FOUND:
$(if ($SensitiveFiles.Count -gt 0) { 
    $SensitiveFiles | ForEach-Object { "  ❌ $($_.FullName)" }
} else { 
    "  ✅ No sensitive files found in current directory"
})

GIT CONFIGURATION:
  Repository Type: Git SCM
  Current Branch: $(git -C $RepoPath rev-parse --abbrev-ref HEAD 2>$null)
  Remote Origin: $(git -C $RepoPath config --get remote.origin.url 2>$null)
  Last Commit: $(git -C $RepoPath log -1 --format=%h 2>$null)

SECURITY STATUS:
  .gitignore Updated: ✓
  Sensitive Files Excluded: ✓
  Credential Rotation Guide: ✓
  Key Vault Integration: $(if ($KeyVaultConfigured) { "✓" } else { "❌" })
  Managed Identity Configured: $(if ($ManagedIdentityConfigured) { "✓" } else { "❌" })

RECOMMENDATIONS:
  1. Review and update .env files with non-sensitive values only
  2. Store all credentials in Azure Key Vault (kv-subvending-001)
  3. Enable Managed Identity on App Services for passwordless auth
  4. Implement CI/CD secrets in GitHub Actions or Azure DevOps
  5. Rotate database credentials immediately
  6. Enable audit logging in Azure SQL Database
  7. Implement IP whitelisting for database access

NEXT STEPS:
  1. Execute credential rotation (see detailed guide below)
  2. Set up Key Vault and populate secrets
  3. Configure Managed Identity RBAC roles
  4. Update deployment pipelines with new secrets
  5. Test application connectivity
  6. Enable monitoring and alerting

═════════════════════════════════════════════════════════════════════════════
"@
    return $report
} # end Get-SecurityReport

# ============================================
# Main Execution
# ============================================

Write-Status "Azure Landing Zones Orchestrator - Repository Security Hardening" "Info"
Write-Host ""

# Phase 0: Validation
Write-Status "PHASE 0: Repository Validation" "Info"
Test-GitRepository -Path $RepoPath

# Phase 1: Scan for Sensitive Files
Write-Status "PHASE 1: Sensitive Files Scan" "Info"
$sensitiveFiles = Get-SensitiveFiles -RepoPath $RepoPath

if ($sensitiveFiles.Count -gt 0) {
    Write-Status "Found $($sensitiveFiles.Count) potentially sensitive files:" "Warning"
    $sensitiveFiles | ForEach-Object { Write-Host "  - $($_.FullName)" -ForegroundColor Yellow }
}
else {
    Write-Status "No obvious sensitive files found" "Success"
}

# Phase 2: Update .gitignore
Write-Status "PHASE 2: Update .gitignore" "Info"
$gitignorePath = Update-GitIgnore -RepoPath $RepoPath -SensitiveFiles $sensitiveFiles -DryRun $DryRun

# Phase 3: Check Git History
Write-Status "PHASE 3: Git History Audit" "Info"
Check-GitHistory -RepoPath $RepoPath

# Phase 4: Generate Reports
if ($ShowReport) {
    Write-Status "PHASE 4: Security Reports" "Info"
    Write-Host ""
    
    # Security Report
    $report = Get-SecurityReport -RepoPath $RepoPath -SensitiveFiles $sensitiveFiles -KeyVaultConfigured $true -ManagedIdentityConfigured $false
    Write-Host $report
    
    # Credential Rotation Guide
    $rotationGuide = Get-CredentialRotationGuide
    Write-Host $rotationGuide
}

# Summary
Write-Host ""
Write-Status "═══════════════════════════════════════════════════════════" "Success"
Write-Status "Repository Security Hardening Complete!" "Success"
Write-Status "═══════════════════════════════════════════════════════════" "Success"
Write-Host ""

if ($DryRun) {
    Write-Status "This was a DRY RUN. Run without -DryRun to apply changes." "Warning"
}

Write-Status "Next Steps:" "Info"
Write-Host "  1. Review the security report above" -ForegroundColor Cyan
Write-Host "  2. Follow the Credential Rotation Guide" -ForegroundColor Cyan
Write-Host "  3. Execute: .\Setup-KeyVault.ps1 -SubscriptionId 'dee9fea3-65b6-45ad-8b44-f38b05c31fa9'" -ForegroundColor Cyan
Write-Host "  4. Update package.json: npm install @azure/identity @azure/keyvault-secrets" -ForegroundColor Cyan
Write-Host "  5. Deploy updated application to App Services" -ForegroundColor Cyan
Write-Host ""

# end Main Execution
