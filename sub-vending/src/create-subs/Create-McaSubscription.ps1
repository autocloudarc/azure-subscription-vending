#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Create Azure MCA subscription using mock subscription IDs (modified per sub-vending.prompt.md)

.DESCRIPTION
    This script reads configuration from the .env file and returns an existing subscription ID
    from a predefined list. This is modified behavior per sub-vending.prompt.md requirements
    because the target tenant does not allow creating new subscriptions.
    
    Instead of creating subscriptions via Azure CLI, this script references existing subscription IDs
    in sequence to support testing and development workflows.

.PARAMETER EnvFilePath
    Path to the .env file containing billing configuration. Defaults to "../../.env"

.PARAMETER DryRun
    If specified, shows the command that would be executed without running it

.PARAMETER NoWait
    If specified, uses --no-wait to return immediately without waiting for completion (ignored in mock mode)

.EXAMPLE
    .\Create-McaSubscription.ps1
    
.EXAMPLE
    .\Create-McaSubscription.ps1 -DryRun
    
.EXAMPLE
    .\Create-McaSubscription.ps1 -EnvFilePath "C:\path\to\.env"

.NOTES
    MOCK MODE ACTIVE: This script returns existing subscription IDs instead of creating new ones.
    This is per sub-vending.prompt.md requirements for environments where subscription creation is restricted.
    Requires Azure CLI to be installed (not used in mock mode, but kept for compatibility)
#>

param(
    [string]$EnvFilePath = "../../.env",
    [switch]$DryRun,
    [switch]$NoWait
)

# Mock subscription IDs for development (per sub-vending.prompt.md requirements)
# NOTE: In development/test environment, this script returns existing subscription IDs
# instead of creating new ones. This prevents the need for actual subscription creation.
#
# SECURITY: Subscription IDs are loaded from .env file (gitignored) for security.
# See .env.example for configuration template.
$mockSubscriptions = @()

$script:mockSubscriptionIndex = 0

function Load-MockSubscriptions {
    [CmdletBinding()]
    param()
    
    $mockSubsJson = [System.Environment]::GetEnvironmentVariable("MOCK_SUBSCRIPTIONS_JSON")
    
    if ($mockSubsJson) {
        try {
            $mockSubscriptions = $mockSubsJson | ConvertFrom-Json
            Write-Host "📁 Loaded $($mockSubscriptions.Count) mock subscriptions from MOCK_SUBSCRIPTIONS_JSON environment variable" -ForegroundColor Green
            $script:mockSubscriptions = $mockSubscriptions
        }
        catch {
            Write-Host "❌ Error: Failed to parse MOCK_SUBSCRIPTIONS_JSON environment variable: $_" -ForegroundColor Red
            Write-Host "Please ensure MOCK_SUBSCRIPTIONS_JSON is set in .env file with valid JSON format" -ForegroundColor Yellow
            Write-Host "See .env.example for the required format" -ForegroundColor Yellow
            exit 1
        }
    }
    else {
        Write-Host "❌ Error: MOCK_SUBSCRIPTIONS_JSON environment variable not set" -ForegroundColor Red
        Write-Host "" -ForegroundColor Red
        Write-Host "Setup Instructions:" -ForegroundColor Yellow
        Write-Host "  1. Copy .env.example to .env" -ForegroundColor Cyan
        Write-Host "     cp .env.example .env" -ForegroundColor Gray
        Write-Host "" -ForegroundColor Gray
        Write-Host "  2. Update .env with your subscription IDs" -ForegroundColor Cyan
        Write-Host "     MOCK_SUBSCRIPTIONS_JSON='[{\"name\":\"...\" ,\"id\":\"...\"}]'" -ForegroundColor Gray
        Write-Host "" -ForegroundColor Gray
        Write-Host "  3. Load the .env file before running this script" -ForegroundColor Cyan
        Write-Host "     export \$(cat .env | xargs)" -ForegroundColor Gray
        Write-Host "" -ForegroundColor Gray
        Write-Host "See SECURITY.md for detailed setup instructions" -ForegroundColor Cyan
        exit 1
    }
    
    return $script:mockSubscriptions
} # end Load-MockSubscriptions

function Get-NextMockSubscription {
    [CmdletBinding()]
    param()
    
    if ($script:mockSubscriptions.Count -eq 0) {
        Load-MockSubscriptions | Out-Null
    }
    
    $sub = $script:mockSubscriptions[$script:mockSubscriptionIndex % $script:mockSubscriptions.Count]
    $script:mockSubscriptionIndex++
    return $sub
} # end Get-NextMockSubscription

# Function to load environment variables from .env file
function Import-EnvFile {
    param([string]$Path)
    
    if (-not (Test-Path $Path)) {
        Write-Error "Environment file not found: $Path"
        exit 1
    }
    
    Write-Host "Loading environment variables from: $Path" -ForegroundColor Green
    
    $envVars = @{}
    Get-Content $Path | ForEach-Object {
        if ($_ -match '^\s*([^#][^=]*?)\s*=\s*(.*?)\s*$') {
            $key = $matches[1].Trim()
            $value = $matches[2].Trim()
            
            # Remove quotes if present
            if ($value.StartsWith('"') -and $value.EndsWith('"')) {
                $value = $value.Substring(1, $value.Length - 2)
            }
            elseif ($value.StartsWith("'") -and $value.EndsWith("'")) {
                $value = $value.Substring(1, $value.Length - 2)
            }
            
            $envVars[$key] = $value
            # Set as environment variable so Load-MockSubscriptions can access it
            [System.Environment]::SetEnvironmentVariable($key, $value, [System.EnvironmentVariableTarget]::Process)
            Write-Host "  $key = $value" -ForegroundColor Cyan
        }
    }
    
    return $envVars
} # end Import-EnvFile

# Main script execution
try {
    Write-Host "=== Azure MCA Subscription Creation Script ===" -ForegroundColor Yellow
    Write-Host "Current Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor Gray
    Write-Host ""
    
    # Load environment variables
    $envVars = Import-EnvFile -Path $EnvFilePath
    
    # Validate required environment variables
    $requiredVars = @(
        'BILLING_ACCOUNT_NAME',
        'BILLING_PROFILE_NAME', 
        'INVOICE_SECTION_NAME',
        'SUBSCRIPTION_DISPLAY_NAME'
    )
    
    $missingVars = @()
    foreach ($var in $requiredVars) {
        if (-not $envVars.ContainsKey($var) -or [string]::IsNullOrWhiteSpace($envVars[$var])) {
            $missingVars += $var
        }
    } # end foreach
    
    if ($missingVars.Count -gt 0) {
        Write-Error "Missing required environment variables: $($missingVars -join ', ')"
        exit 1
    }
    
    # Construct the billing scope dynamically
    $billingScope = "/providers/Microsoft.Billing/billingAccounts/$($envVars['BILLING_ACCOUNT_NAME'])/billingProfiles/$($envVars['BILLING_PROFILE_NAME'])/invoiceSections/$($envVars['INVOICE_SECTION_NAME'])"
    
    # Generate a unique alias name
    $aliasName = "sub-$(Get-Random -Maximum 99999999)"
    
    Write-Host "Billing Configuration:" -ForegroundColor Yellow
    Write-Host "  Billing Account: $($envVars['BILLING_ACCOUNT_NAME'])" -ForegroundColor White
    Write-Host "  Billing Profile: $($envVars['BILLING_PROFILE_NAME'])" -ForegroundColor White
    Write-Host "  Invoice Section: $($envVars['INVOICE_SECTION_NAME'])" -ForegroundColor White
    Write-Host "  Display Name: $($envVars['SUBSCRIPTION_DISPLAY_NAME'])" -ForegroundColor White
    Write-Host "  Alias Name: $aliasName" -ForegroundColor White
    Write-Host ""
    Write-Host "Constructed Billing Scope:" -ForegroundColor Yellow
    Write-Host "  $billingScope" -ForegroundColor Cyan
    Write-Host ""
    
    # Parse and increment the subscription display name suffix
    $displayName = $envVars['SUBSCRIPTION_DISPLAY_NAME']
    if ($displayName -match '^(.+)-(\d{3})$') {
        $baseName = $matches[1]
        $currentNumber = [int]$matches[2]
        $newNumber = $currentNumber + 1
        $newDisplayName = "{0}-{1:D3}" -f $baseName, $newNumber
        
        Write-Host "Incremented Display Name:" -ForegroundColor Yellow
        Write-Host "  Original: $displayName" -ForegroundColor White
        Write-Host "  New: $newDisplayName" -ForegroundColor Green
        Write-Host ""
        
        # Update the display name for the subscription creation
        $envVars['SUBSCRIPTION_DISPLAY_NAME'] = $newDisplayName
    }
    else {
        Write-Warning "Display name does not match expected pattern (name-###). Using original value."
    }

    # Construct the Azure CLI command
    
    $azCommand = @(
        'az account alias create'
        '--name'
        $aliasName
        '--billing-scope'
        "`"$billingScope`""
        '--display-name'
        "`"$($envVars['SUBSCRIPTION_DISPLAY_NAME'])`""
        '--workload'
        'Production'
    )
    
    # Add --no-wait parameter if requested
    if ($NoWait) {
        $azCommand += '--no-wait'
        Write-Host "🚀 Using --no-wait mode: Command will return immediately without waiting for completion" -ForegroundColor Cyan
    }
    
    $commandString = $azCommand -join ' '
    
    Write-Host "Azure CLI Command:" -ForegroundColor Yellow
    Write-Host "  $commandString" -ForegroundColor Green
    Write-Host ""
    
    if ($DryRun) {
        Write-Host "DRY RUN MODE - Mock subscription would be used but not returning it." -ForegroundColor Magenta
        Write-Host "To execute, run without -DryRun parameter" -ForegroundColor Magenta
    }
    else {
        Write-Host "🔄 MOCK MODE ACTIVE: Returning existing subscription instead of creating new one" -ForegroundColor Cyan
        Write-Host ""
        
        # Get the next mock subscription in sequence
        $mockSub = Get-NextMockSubscription
        
        Write-Host "Using Mock Subscription:" -ForegroundColor Yellow
        Write-Host "  Subscription Name: $($mockSub.name)" -ForegroundColor White
        Write-Host "  Subscription ID: $($mockSub.id)" -ForegroundColor White
        Write-Host "  Display Name: $($mockSub.name)" -ForegroundColor White
        Write-Host ""
        
        Write-Host "Original billing configuration (not used in mock mode):" -ForegroundColor Gray
        Write-Host "  Billing Account: $($envVars['BILLING_ACCOUNT_NAME'])" -ForegroundColor Gray
        Write-Host "  Billing Profile: $($envVars['BILLING_PROFILE_NAME'])" -ForegroundColor Gray
        Write-Host "  Invoice Section: $($envVars['INVOICE_SECTION_NAME'])" -ForegroundColor Gray
        Write-Host ""
        
        # Return mock subscription result
        Write-Host "✅ Mock Subscription Result:" -ForegroundColor Green
        $mockResult = @{
            subscriptionGuid = $mockSub.id
            subscriptionId = $mockSub.id
            displayName = $mockSub.name
            subscriptionName = $mockSub.name
            status = "Active"
            isMockMode = $true
            mockNote = "Using existing subscription ID per sub-vending.prompt.md requirements. Target tenant does not allow subscription creation."
        }
        
        $mockResult | ConvertTo-Json
        
        Write-Host ""
        Write-Host "💡 Note: This subscription ID ($($mockSub.id)) has been returned from the mock subscription pool." -ForegroundColor Cyan
        Write-Host "   It is pre-existing in the tenant and ready for use." -ForegroundColor Cyan
    }
    
    Write-Host ""
    Write-Host "=== Script completed ===" -ForegroundColor Yellow
}
catch {
    Write-Error "Script execution failed: $_"
    exit 1
}

<#
    Sample output:

pwsh-7.5.3 .\Create-McaSubscription.ps1 -NoWait
=== Azure MCA Subscription Creation Script ===
Current Date: 2025-09-19 19:58:03

Loading environment variables from: ../../.env
  BILLING_ACCOUNT_NAME = <redacted>:<redacted>
  BILLING_PROFILE_NAME = <redacted>
  INVOICE_SECTION_NAME = <redacted>
  SUBSCRIPTION_DISPLAY_NAME = azr-alz-prestech-ai-prd-001
  SKU_ID = 0001
Billing Configuration:
  Billing Account: <redacted>:redacted>
  Billing Profile: <redacted>
  Invoice Section: <redacted>
  Display Name: azr-alz-prestech-ai-prd-001
  Alias Name: sub-52273633

Constructed Billing Scope:
  /providers/Microsoft.Billing/billingAccounts/<redacted>:redacted>/billingProfiles/<redacted>/invoiceSections/<redacted>

🚀 Using --no-wait mode: Command will return immediately without waiting for completion
Azure CLI Command:
  az account alias create --name sub-52273633 --billing-scope "/providers/Microsoft.Billing/billingAccounts/<redacted>:redacted>/billingProfiles/<redacted>/invoiceSections/<redacted>" --display-name "azr-alz-prestech-ai-prd-001" --workload Production --no-wait

Executing Azure CLI command...

Azure CLI Version: 2.77.0
Authenticated as: email@domain.com
Current subscription: azr-nlz-orc-dev-001 (4fd5dae9-b421-493f-9e8e-a08311f8ab0b)

Creating subscription...

Executing: az account alias create --name sub-52273633 --billing-scope "/providers/Microsoft.Billing/billingAccounts/<redacted>:redacted>/billingProfiles/<redacted>/invoiceSections/<redacted>" --display-name "azr-alz-prestech-ai-prd-001" --workload Production --no-wait

True
Process Exit Code: 0

✅ Subscription creation completed successfully!

=== Script completed ===
pwsh-7.5.3

#>