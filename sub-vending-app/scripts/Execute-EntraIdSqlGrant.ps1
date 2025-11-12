#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Execute SQL commands to grant managed identity access using Azure AD token

.DESCRIPTION
    Uses Azure CLI to get an access token and executes SQL commands to grant
    the managed identity access to the database.
#>

#requires -version 7
[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$ServerName = "svr-ghc-01.database.windows.net",
    
    [Parameter(Mandatory = $false)]
    [string]$DatabaseName = "vending",
    
    [Parameter(Mandatory = $false)]
    [string]$ManagedIdentityName = "data-ops-01"
)

$ErrorActionPreference = "Stop"

Write-Host "`n╔═══════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║  Execute SQL Grant for Managed Identity                      ║" -ForegroundColor Cyan
Write-Host "╚═══════════════════════════════════════════════════════════════╝`n" -ForegroundColor Cyan

# Check if SqlServer module is available
if (-not (Get-Module -ListAvailable -Name SqlServer)) {
    Write-Host "⚠️  SqlServer PowerShell module not found" -ForegroundColor Yellow
    Write-Host "   Installing SqlServer module..." -ForegroundColor Cyan
    Install-Module -Name SqlServer -Scope CurrentUser -Force -AllowClobber
    Write-Host "✅ SqlServer module installed`n" -ForegroundColor Green
}

Import-Module SqlServer -ErrorAction Stop

Write-Host "📋 Configuration:" -ForegroundColor Yellow
Write-Host "   Server: $ServerName" -ForegroundColor Gray
Write-Host "   Database: $DatabaseName" -ForegroundColor Gray
Write-Host "   Managed Identity: $ManagedIdentityName`n" -ForegroundColor Gray

# Get Azure AD access token
Write-Host "🔐 Acquiring Azure AD access token..." -ForegroundColor Cyan
try {
    $token = az account get-access-token --resource https://database.windows.net --query accessToken -o tsv
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to get access token"
    }
    Write-Host "✅ Token acquired successfully`n" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to acquire token. Make sure you're logged in with 'az login'" -ForegroundColor Red
    exit 1
}

# SQL commands to execute
$sqlCommands = @"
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

-- Grant necessary permissions
ALTER ROLE db_datareader ADD MEMBER [$ManagedIdentityName];
ALTER ROLE db_datawriter ADD MEMBER [$ManagedIdentityName];
ALTER ROLE db_ddladmin ADD MEMBER [$ManagedIdentityName];

-- Verify permissions
SELECT 
    dp.name AS UserName,
    dp.type_desc AS UserType,
    r.name AS RoleName
FROM sys.database_principals dp
LEFT JOIN sys.database_role_members drm ON dp.principal_id = drm.member_principal_id
LEFT JOIN sys.database_principals r ON drm.role_principal_id = r.principal_id
WHERE dp.name = '$ManagedIdentityName';
"@

Write-Host "📝 Executing SQL commands..." -ForegroundColor Cyan
try {
    # Execute using Invoke-Sqlcmd with access token
    $results = Invoke-Sqlcmd -ServerInstance $ServerName `
                              -Database $DatabaseName `
                              -AccessToken $token `
                              -Query $sqlCommands `
                              -Verbose
    
    Write-Host "✅ SQL commands executed successfully`n" -ForegroundColor Green
    
    if ($results) {
        Write-Host "📊 Permissions granted:" -ForegroundColor Yellow
        $results | Format-Table -AutoSize
    }
    
    Write-Host "`n╔═══════════════════════════════════════════════════════════════╗" -ForegroundColor Green
    Write-Host "║  ✅ SUCCESS: Managed identity granted database access        ║" -ForegroundColor Green
    Write-Host "╚═══════════════════════════════════════════════════════════════╝`n" -ForegroundColor Green
    
} catch {
    Write-Host "❌ Error executing SQL commands:" -ForegroundColor Red
    Write-Host "   $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "`n💡 Try running the SQL manually in Azure Portal Query Editor" -ForegroundColor Yellow
    exit 1
}
