# Workflow Flow Comparison




## Before Fix




```
┌─────────────────────────┐
│   Build Frontend        │
│   Build Backend         │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│   Azure Login           │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│   Download Artifacts    │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│   Deploy to App Service │
│   ❌ FAILS HERE!        │
│   Resource doesn't exist│
└─────────────────────────┘


```

**Problems:**


- ❌ No verbose logging


- ❌ No infrastructure deployment


- ❌ Assumes resources exist


- ❌ Poor error messages


- ❌ Difficult to debug


---



## After Fix




```
┌─────────────────────────┐
│   Build Frontend        │
│   Build Backend         │
│   📊 VERBOSE LOGS       │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│   Validate Credentials  │
│   📊 VERBOSE LOGS       │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│   Azure Login (OIDC)    │
│   📊 VERBOSE LOGS       │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│  🏗️ Deploy Infrastructure│
│  ✓ Create Resource Group│
│  ✓ Deploy Bicep Template│
│  ✓ App Service Plans    │
│  ✓ App Services         │
│  📊 VERBOSE LOGS        │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│  🔍 Validate Resources   │
│  ✓ Check backend exists │
│  ✓ Check frontend exists│
│  📊 VERBOSE LOGS        │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│   Download Artifacts    │
│   📊 VERBOSE LOGS       │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│  📦 Prepare Packages    │
│  ✓ Backend ZIP         │
│  ✓ Frontend ZIP        │
│  📊 VERBOSE LOGS       │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│  🚀 Deploy Applications │
│  ✓ Backend deployed    │
│  ✓ Frontend deployed   │
│  📊 VERBOSE LOGS       │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│  ❤️ Health Checks       │
│  ✓ Backend healthy     │
│  ✓ Frontend accessible │
│  📊 VERBOSE LOGS       │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│  🧪 Smoke Tests         │
│  ✓ API endpoints       │
│  ✓ Database connection │
│  📊 VERBOSE LOGS       │
└───────────┬─────────────┘
            │
            ▼
┌─────────────────────────┐
│  ✅ Deployment Success  │
│  🎉 All checks passed  │
└─────────────────────────┘


```

**Improvements:**


- ✅ Verbose logging everywhere


- ✅ Automatic infrastructure deployment


- ✅ Resource validation before use


- ✅ Clear error messages


- ✅ Easy to debug


- ✅ Idempotent (safe to re-run)


---



## Logging Levels




### Before


```
Run azure/webapps-deploy@v3
##[error]Deployment Failed, Error: Resource api-subvending-001 doesn't exist.


```
**Just 2 lines of output** 😢




### After


```bash
🔍 Checking if resource group exists...


+ az group show --name rg-dta-tier-dev --output none --verbose

✅ Resource group rg-dta-tier-dev already exists
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🚀 Deploying App Services infrastructure...


+ az deployment group create \

    --resource-group rg-dta-tier-dev \
    --template-file sub-vending-app/infrastructure/app-services.bicep \
    --parameters location=eastus \
    --parameters subscriptionId=*** \

    --parameters tenantId=*** \

    --parameters clientId=*** \

    --parameters keyVaultName=kv-subvending-001 \
    --parameters environment=production \
    --mode Incremental \
    --verbose \
    --debug
[Detailed deployment output...]
✅ Infrastructure deployment completed successfully
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🔍 Validating backend App Service: api-subvending-001


+ az webapp show --name api-subvending-001 --resource-group rg-dta-tier-dev --query state -o tsv --verbose

Backend App Service status: Running
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🔍 Validating frontend App Service: app-subvending-001


+ az webapp show --name app-subvending-001 --resource-group rg-dta-tier-dev --query state -o tsv --verbose

Frontend App Service status: Running
✅ Both App Services exist and are ready for deployment


```
**Hundreds of lines of detailed output** 🎉


---



## Key Features




### 1. Environment Variables


```yaml
env:
  ACTIONS_STEP_DEBUG: true      # Shows ::debug:: commands

  ACTIONS_RUNNER_DEBUG: true    # Shows runner details


```



### 2. Shell Verbose Mode


```bash
set -x  # Echo all commands before execution


```



### 3. Azure CLI Verbose Flags


```bash
az deployment group create \
  --verbose \  # Show progress

  --debug      # Show debug info


```



### 4. Visual Separators


```bash
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔍 Starting operation..."


# ... operation

echo "✅ Operation completed"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"


```



### 5. Emojis for Quick Scanning


- 🔍 = Checking/Validating


- 🏗️ = Building/Deploying Infrastructure


- 📦 = Packaging


- 🚀 = Deploying Applications


- ❤️ = Health Checks


- 🧪 = Testing


- ✅ = Success


- ❌ = Error


- ⚠️ = Warning


- 📊 = Status/Data


- 🎉 = Celebration


---



## Infrastructure Created




```
Azure Subscription
└── Resource Group: rg-dta-tier-dev (eastus)
    ├── App Service Plan: plan-subvending-backend
    │   ├── SKU: S1 Standard
    │   ├── OS: Linux
    │   └── Capacity: 1 instance
    │
    ├── App Service Plan: plan-subvending-frontend
    │   ├── SKU: S1 Standard
    │   ├── OS: Linux
    │   └── Capacity: 1 instance
    │
    ├── App Service: api-subvending-001
    │   ├── Runtime: Node 18-lts
    │   ├── Identity: System-Assigned
    │   ├── HTTPS Only: ✓
    │   ├── Min TLS: 1.2
    │   └── CORS: Configured
    │
    └── App Service: app-subvending-001
        ├── Runtime: Node 18-lts
        ├── Identity: System-Assigned
        ├── HTTPS Only: ✓
        ├── Min TLS: 1.2
        └── CORS: Configured


```

---



## Deployment Safety




### Incremental Mode

The workflow uses `--mode Incremental` which means:


- ✅ Only adds/updates resources


- ✅ Never deletes existing resources


- ✅ Safe to run multiple times


- ✅ No data loss risk




### Idempotent Operations

Every step can be run multiple times safely:


- Resource group creation checks if it exists first


- Bicep deployment only updates changed resources


- App Service validation is read-only


- Health checks retry until success


---



## Debugging Tips




### View Verbose Logs


1. Go to Actions tab in GitHub


2. Click on the workflow run


3. Click on any job (Build, Deploy, etc.)


4. Expand any step to see detailed logs




### Look for These Indicators


- `+ az command...` - Actual commands being run


- `━━━━━━━━` - Section separators


- `🔍` - Validation/checking steps


- `📊` - Status information


- `✅` - Success confirmations


- `❌` - Error locations




### Common Issues and Solutions


**Issue:** Resource group doesn't exist
**Solution:** Workflow creates it automatically


**Issue:** App Service doesn't exist
**Solution:** Workflow deploys Bicep template automatically


**Issue:** Deployment fails after App Service exists
**Solution:** Check verbose logs for specific error, health check logs


**Issue:** Health check times out
**Solution:** Check App Service logs in Azure Portal, verify app is starting correctly


---



## Cost Estimate


With this infrastructure:


- **2 App Service Plans (S1 Standard):** ~$0.10/hour each = ~$144/month total


- **2 App Services:** Included with App Service Plans


- **Resource Group:** Free


- **Total Estimated Monthly Cost:** ~$144/month


*Note: Actual costs may vary. Consider using B1 Basic tier (~$13/month per plan) for dev/test environments.*
