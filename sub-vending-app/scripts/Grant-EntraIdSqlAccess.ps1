#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Grant Entra ID (Azure AD) access to Azure SQL Database for managed identity

.DESCRIPTION
    Creates a database user for the managed identity and grants necessary permissions.
    Requires you to be logged in with Azure CLI and have SQL admin rights.

.PARAMETER ManagedIdentityName
    Name of the user-assigned managed identity

.PARAMETER ManagedIdentityClientId
    Client ID of the managed identity

.PARAMETER ServerName
    SQL Server name (without .database.windows.net)

.PARAMETER DatabaseName
    Database name

.PARAMETER ResourceGroup
    Resource group containing the SQL server

.EXAMPLE
    .\Grant-EntraIdSqlAccess.ps1 -ManagedIdentityName "id-subvending-001" -ManagedIdentityClientId "8f5d4fee-2028-47ec-8100-2e5e8b12e193" -ServerName "svr-ghc-01" -DatabaseName "vending" -ResourceGroup "rg-dta-tier-dev"

.NOTES
    Requires: Azure CLI, sqlcmd or Azure SQL connection
#>

#requires -version 7
[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$ManagedIdentityResourceId = "/subscriptions/dee9fea3-65b6-45ad-8b44-f38b05c31fa9/resourcegroups/rg-ops-tier-dev/providers/Microsoft.ManagedIdentity/userAssignedIdentities/data-ops-01",
    
    [Parameter(Mandatory = $false)]
    [string]$ServerName = "svr-ghc-01",
    
    [Parameter(Mandatory = $false)]
    [string]$DatabaseName = "vending",
    
    [Parameter(Mandatory = $false)]
    [string]$ResourceGroup = "rg-dta-tier-dev"
)

$ErrorActionPreference = "Stop"

Write-Host "`n╔═══════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║  Grant Entra ID SQL Access to Managed Identity               ║" -ForegroundColor Cyan
Write-Host "╚═══════════════════════════════════════════════════════════════╝`n" -ForegroundColor Cyan

# Extract managed identity name from resource ID
$ManagedIdentityName = $ManagedIdentityResourceId.Split('/')[-1]

Write-Host "📋 Configuration:" -ForegroundColor Yellow
Write-Host "   Managed Identity: $ManagedIdentityName" -ForegroundColor Gray
Write-Host "   Resource ID: $ManagedIdentityResourceId" -ForegroundColor Gray
Write-Host "   SQL Server: $ServerName.database.windows.net" -ForegroundColor Gray
Write-Host "   Database: $DatabaseName" -ForegroundColor Gray
Write-Host "   Resource Group: $ResourceGroup`n" -ForegroundColor Gray

# Step 1: Get Azure AD access token for SQL
Write-Host "🔐 Step 1: Acquiring Azure AD access token..." -ForegroundColor Cyan
try {
    $token = az account get-access-token --resource https://database.windows.net --query accessToken -o tsv
    Write-Host "✅ Token acquired successfully`n" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to acquire token. Make sure you're logged in with 'az login'" -ForegroundColor Red
    exit 1
}

# Step 2: Create SQL script
Write-Host "📝 Step 2: Preparing SQL commands..." -ForegroundColor Cyan

$sqlScript = @"
-- Create user for managed identity (if not exists)
IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = '$ManagedIdentityName')
BEGIN
    CREATE USER [$ManagedIdentityName] FROM EXTERNAL PROVIDER;
    PRINT 'User created for managed identity: $ManagedIdentityName';
END
ELSE
BEGIN
    PRINT 'User already exists: $ManagedIdentityName';
END
GO

-- Grant necessary permissions
ALTER ROLE db_datareader ADD MEMBER [$ManagedIdentityName];
ALTER ROLE db_datawriter ADD MEMBER [$ManagedIdentityName];
ALTER ROLE db_ddladmin ADD MEMBER [$ManagedIdentityName];
GO

-- Verify permissions
SELECT 
    dp.name AS UserName,
    dp.type_desc AS UserType,
    r.name AS RoleName
FROM sys.database_principals dp
LEFT JOIN sys.database_role_members drm ON dp.principal_id = drm.member_principal_id
LEFT JOIN sys.database_principals r ON drm.role_principal_id = r.principal_id
WHERE dp.name = '$ManagedIdentityName';
GO
"@

Write-Host "✅ SQL commands prepared`n" -ForegroundColor Green

# Step 3: Display instructions
Write-Host "📋 Step 3: Execute SQL commands`n" -ForegroundColor Cyan
Write-Host "╔═══════════════════════════════════════════════════════════════╗" -ForegroundColor Yellow
Write-Host "║  MANUAL STEP REQUIRED                                         ║" -ForegroundColor Yellow
Write-Host "╚═══════════════════════════════════════════════════════════════╝`n" -ForegroundColor Yellow

Write-Host "You need to execute the following SQL commands as an Azure AD admin.`n" -ForegroundColor White

Write-Host "Option 1: Using Azure Portal Query Editor" -ForegroundColor Cyan
Write-Host "   1. Go to: https://portal.azure.com" -ForegroundColor Gray
Write-Host "   2. Navigate to: SQL databases → $DatabaseName → Query editor" -ForegroundColor Gray
Write-Host "   3. Log in with your Azure AD account" -ForegroundColor Gray
Write-Host "   4. Paste and execute the SQL script below`n" -ForegroundColor Gray

Write-Host "Option 2: Using sqlcmd with Azure AD" -ForegroundColor Cyan
Write-Host "   sqlcmd -S $ServerName.database.windows.net -d $DatabaseName -G -i grant-access.sql`n" -ForegroundColor Gray

Write-Host "Option 3: Using Azure Data Studio" -ForegroundColor Cyan
Write-Host "   Connect using 'Azure Active Directory - Universal with MFA'`n" -ForegroundColor Gray

Write-Host "═══════════════════ SQL SCRIPT ═══════════════════`n" -ForegroundColor Yellow
Write-Host $sqlScript -ForegroundColor White
Write-Host "═══════════════════════════════════════════════════`n" -ForegroundColor Yellow

# Save script to file
$scriptPath = Join-Path $PSScriptRoot "grant-entra-access.sql"
$sqlScript | Out-File -FilePath $scriptPath -Encoding UTF8
Write-Host "💾 SQL script saved to: $scriptPath`n" -ForegroundColor Green

Write-Host "Next steps after running the SQL:" -ForegroundColor Cyan
Write-Host "   1. Set USE_ENTRA_AUTH=true in your .env file" -ForegroundColor Gray
Write-Host "   2. Restart your application" -ForegroundColor Gray
Write-Host "   3. Test the connection`n" -ForegroundColor Gray

Write-Host "✅ Setup instructions complete!`n" -ForegroundColor Green
