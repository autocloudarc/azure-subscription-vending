# Deployment Error Fix - Summary




## Problem


The GitHub Actions workflow was failing with the error:



```text
Deployment Failed, Error: Resource api-subvending-001 of type Microsoft.Web/Sites doesn't exist.


```

Additionally, verbose logging was not enabled, making it difficult to debug issues.



## Root Cause


The workflow was attempting to deploy applications to Azure App Services (`api-subvending-001` and `app-subvending-001`) that had not been created yet. The infrastructure needed to be deployed before the application deployment.



## Solution Implemented




### 1. Enabled Verbose Logging


Added comprehensive verbose logging throughout the workflow:



- **Environment Variables:**

  - `ACTIONS_STEP_DEBUG: true` - Enables step-level debugging

  - `ACTIONS_RUNNER_DEBUG: true` - Enables runner-level debugging




- **Shell Scripts:**

  - Added `set -x` to all bash scripts to echo commands

  - Added detailed echo statements before and after operations

  - Added visual separators for better readability




- **Azure CLI:**

  - Added `--verbose` flag to all `az` commands

  - Added `--debug` flag to infrastructure deployments

  - Added verbose output capture for diagnostics




- **Health Checks:**

  - Added `-v` flag to curl commands

  - Added detailed response logging

  - Added visual separators between checks




### 2. Added Infrastructure Deployment


Created a new deployment step that runs before application deployment:



```yaml


- name: 🏗️ Deploy Azure Infrastructure

  uses: azure/CLI@v2
  with:
    azcliversion: latest
    inlineScript: |
      # Check if resource group exists

      if ! az group show --name $RESOURCE_GROUP --output none 2>/dev/null; then
        az group create --name $RESOURCE_GROUP --location $LOCATION --verbose
      fi
      
      # Deploy Bicep template

      az deployment group create \
        --resource-group $RESOURCE_GROUP \
        --template-file sub-vending-app/infrastructure/app-services.bicep \
        --parameters location=$LOCATION \
        --parameters subscriptionId=$SUBSCRIPTION_ID \
        --parameters tenantId=$TENANT_ID \
        --parameters clientId=$CLIENT_ID \
        --parameters keyVaultName=$KEY_VAULT_NAME \
        --parameters environment=production \
        --mode Incremental \
        --verbose \
        --debug


```

**This step:**



- Creates the resource group if it doesn't exist


- Deploys the Bicep template that defines:

  - Backend App Service Plan (`plan-subvending-backend`)

  - Frontend App Service Plan (`plan-subvending-frontend`)

  - Backend App Service (`api-subvending-001`)

  - Frontend App Service (`app-subvending-001`)


- Uses incremental deployment mode to avoid destroying existing resources


- Enables verbose and debug logging




### 3. Added Resource Validation


Created a validation step after infrastructure deployment:



```yaml


- name: 🔍 Validate App Services Exist

  uses: azure/CLI@v2
  with:
    azcliversion: latest
    inlineScript: |
      # Validate backend

      az webapp show --name $BACKEND_APP_NAME --resource-group $RESOURCE_GROUP --verbose
      
      # Validate frontend

      az webapp show --name $FRONTEND_APP_NAME --resource-group $RESOURCE_GROUP --verbose


```

This ensures both App Services exist before attempting to deploy applications to them.



### 4. Fixed Rollback Job


The rollback job was using an incorrect Azure CLI command:

**Before:**



```bash
az webapp deployment list --resource-group $RG --name $APP_NAME


```

**After:**



```bash
az webapp deployment source show --resource-group $RG --name $APP_NAME --verbose


```



### 5. Enhanced Deployment Package Preparation


Added verbose output to package preparation steps:



```bash
set -x  # Enable verbose output

echo "📦 Preparing backend deployment package..."
npm ci --production --verbose
echo "Creating deployment ZIP..."


# ... zip commands

echo "📊 Backend deployment package details:"
ls -lh backend-deploy.zip


```



## Benefits




1. **No More "Resource Doesn't Exist" Errors:**

   - Infrastructure is automatically created before deployment

   - Validation ensures resources exist before use




2. **Better Debugging:**

   - Verbose logging at every step

   - Clear error messages with context

   - Visual separators for log readability

   - Detailed command output




3. **Idempotent Deployments:**

   - Using incremental mode doesn't destroy existing resources

   - Resource group creation is safe to run multiple times

   - Bicep deployment only updates changed resources




4. **Improved Reliability:**

   - Validation steps catch issues early

   - Better error handling throughout

   - Fixed incorrect Azure CLI commands




## Testing Recommendations




1. **First Run (No Infrastructure):**

   - Should create resource group

   - Should deploy all Bicep resources

   - Should successfully deploy applications

   - Logs should show all verbose output




2. **Subsequent Runs (Infrastructure Exists):**

   - Should detect existing resource group

   - Should update resources as needed (incremental)

   - Should deploy applications successfully

   - Should be faster than first run




3. **Rollback Scenario:**

   - If deployment fails, rollback job should trigger

   - Should show deployment history

   - Should provide portal links for manual rollback




## Files Modified




- `.github/workflows/build-deploy.yml` - Main workflow file with all changes




## Infrastructure Resources Created


The Bicep template creates:



- 2 App Service Plans (S1 Standard tier, Linux)


- 2 App Services with System-Assigned Managed Identity


- Proper CORS configuration


- Environment variables for production


- Security settings (HTTPS only, TLS 1.2, etc.)




## Next Steps




1. Monitor the next workflow run to ensure verbose logging appears


2. Verify infrastructure is created successfully


3. Confirm application deployment succeeds


4. Review logs for any remaining issues

