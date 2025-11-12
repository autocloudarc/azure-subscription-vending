# Sub-Vending App - Azure Infrastructure

This directory contains Infrastructure-as-Code (IaC) templates for deploying the Azure App Services infrastructure for the Subscription Vending application.

## 📁 Files

- **`app-services.bicep`** - Main Bicep template defining App Service Plans and App Services
- **`app-services.bicepparam`** - Bicep parameters file with default configuration values
- **`README.md`** - This documentation file

## 🏗️ Infrastructure Overview

The template creates the following Azure resources:

### App Service Plans

1. **plan-subvending-backend** (Linux, Standard S1)
   - Runtime: Node.js 18 LTS
   - Purpose: Backend API hosting

2. **plan-subvending-frontend** (Linux, Standard S1)
   - Runtime: Node.js 18 LTS
   - Purpose: Frontend web application hosting

### App Services

1. **api-subvending-001** (Backend API)
   - **URL:** https://api-subvending-001.azurewebsites.net
   - **Features:**
     - System-Assigned Managed Identity
     - HTTPS enforcement
     - Key Vault integration for secrets
     - CORS configured for frontend access
     - Environment variables for production configuration
   - **Endpoints:**
     - `/api/health` - Health check endpoint
     - `/api/requests` - Subscription requests management
     - `/api/database/inspect` - Database metadata

2. **app-subvending-001** (Frontend Web App)
   - **URL:** https://app-subvending-001.azurewebsites.net
   - **Features:**
     - System-Assigned Managed Identity
     - HTTPS enforcement
     - React application with Vite build
     - Environment variables for API connectivity

## 🚀 Deployment

### Prerequisites

1. **Azure CLI** (v2.50.0 or higher)
   ```bash
   az --version
   ```

2. **Bicep CLI** (automatically installed with Azure CLI)
   ```bash
   az bicep version
   ```

3. **PowerShell 7+** (for deployment script)
   ```bash
   pwsh --version
   ```

4. **Azure Permissions**
   - Contributor or Owner role on subscription
   - Ability to create resources in resource group

### Option 1: Using PowerShell Script (Recommended)

Navigate to the scripts directory and run:

```powershell
cd ../scripts
.\Deploy-AppServices.ps1 -SubscriptionId "dee9fea3-65b6-45ad-8b44-f38b05c31fa9"
```

**With WhatIf (preview mode):**
```powershell
.\Deploy-AppServices.ps1 -SubscriptionId "dee9fea3-65b6-45ad-8b44-f38b05c31fa9" -WhatIf
```

### Option 2: Using Azure CLI Directly

1. **Login to Azure:**
   ```bash
   az login
   az account set --subscription "dee9fea3-65b6-45ad-8b44-f38b05c31fa9"
   ```

2. **Validate template:**
   ```bash
   az deployment group validate \
     --resource-group rg-ops-tier-dev \
     --template-file app-services.bicep \
     --parameters app-services.bicepparam
   ```

3. **Deploy:**
   ```bash
   az deployment group create \
     --resource-group rg-ops-tier-dev \
     --template-file app-services.bicep \
     --parameters app-services.bicepparam \
     --name deploy-app-services-$(date +%Y%m%d%H%M%S)
   ```

4. **View outputs:**
   ```bash
   az deployment group show \
     --resource-group rg-ops-tier-dev \
     --name <deployment-name> \
     --query properties.outputs
   ```

### Option 3: Using Azure Portal

1. Navigate to **Resource Groups** → **rg-ops-tier-dev**
2. Click **Deployments** → **Create deployment**
3. Choose **Build your own template in the editor**
4. Upload `app-services.bicep`
5. Upload `app-services.bicepparam` for parameter values
6. Review and create

## 📊 Deployment Outputs

After successful deployment, the following outputs are available:

| Output | Description | Example Value |
|--------|-------------|---------------|
| `backendAppServiceName` | Name of backend App Service | `api-subvending-001` |
| `backendAppServiceUrl` | URL of backend API | `https://api-subvending-001.azurewebsites.net` |
| `backendPrincipalId` | Managed Identity Principal ID (backend) | `<guid>` |
| `frontendAppServiceName` | Name of frontend App Service | `app-subvending-001` |
| `frontendAppServiceUrl` | URL of frontend web app | `https://app-subvending-001.azurewebsites.net` |
| `frontendPrincipalId` | Managed Identity Principal ID (frontend) | `<guid>` |
| `backendAppServicePlanName` | Name of backend App Service Plan | `plan-subvending-backend` |
| `frontendAppServicePlanName` | Name of frontend App Service Plan | `plan-subvending-frontend` |

## 🔧 Configuration

### Bicep Parameters

Edit `app-services.bicepparam` to customize deployment:

```bicep
param location = 'eastus'                    // Azure region
param resourceGroupName = 'rg-ops-tier-dev'  // Resource group
param subscriptionId = '<your-sub-id>'       // Azure subscription
param keyVaultName = 'kv-subvending-001'     // Key Vault name
param databaseServer = 'svr-ghc-01.database.windows.net'
param databaseName = 'vending'
param environment = 'production'             // Environment tag
```

### Environment Variables

The template configures the following environment variables:

#### Backend API (api-subvending-001)

```bash
NODE_ENV=production
PORT=3001
USE_KEY_VAULT=true
KEY_VAULT_NAME=kv-subvending-001
AZURE_SUBSCRIPTION_ID=<subscription-id>
AZURE_TENANT_ID=<tenant-id>
AZURE_CLIENT_ID=<client-id>
DB_DATABASE=vending
AZURE_SQL_PORT=1433
AZURE_SQL_ENCRYPT=true
LOG_LEVEL=info
SECURITY_HEADERS_ENABLED=true
RATE_LIMIT_ENABLED=true
APPLICATION_INSIGHTS_ENABLED=true
```

#### Frontend Web (app-subvending-001)

```bash
REACT_APP_API_URL=https://api-subvending-001.azurewebsites.net
REACT_APP_ENVIRONMENT=production
REACT_APP_LOG_LEVEL=info
```

## 🔐 Security Features

### Managed Identity

Both App Services are configured with **System-Assigned Managed Identity** for:
- Passwordless authentication to Azure Key Vault
- Secure access to Azure SQL Database (when configured)
- RBAC-based access control

### HTTPS Enforcement

- **httpsOnly** is enabled on all App Services
- Minimum TLS version: 1.2
- HTTP requests automatically redirected to HTTPS

### CORS Configuration

Backend API CORS settings:
- **Allowed Origins:**
  - `https://app-subvending-001.azurewebsites.net` (production frontend)
  - `http://localhost:5173` (local development)
- **Allowed Methods:** GET, POST, PUT, DELETE, OPTIONS
- **Credentials:** Disabled (stateless API)

### Network Security

- FTP access disabled (`ftpsState: 'Disabled'`)
- HTTP/2 enabled for performance
- Always On enabled for production workloads

## 📦 Cost Estimation

**Monthly cost estimate (USD):**

| Resource | SKU | Quantity | Est. Cost |
|----------|-----|----------|-----------|
| App Service Plan (Backend) | S1 | 1 | ~$70 |
| App Service Plan (Frontend) | S1 | 1 | ~$70 |
| **Total** | | | **~$140/month** |

**Notes:**
- Prices are estimates and may vary by region
- Does not include bandwidth, storage, or database costs
- Use [Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/) for accurate estimates

## 🔄 Update Deployment

To update existing resources:

```bash
# Make changes to app-services.bicep or app-services.bicepparam

# Redeploy using PowerShell script
.\Deploy-AppServices.ps1 -SubscriptionId "<subscription-id>"

# Or using Azure CLI
az deployment group create \
  --resource-group rg-ops-tier-dev \
  --template-file app-services.bicep \
  --parameters app-services.bicepparam \
  --mode Incremental
```

**Deployment modes:**
- `Incremental` (default): Only updates changed resources
- `Complete`: Deletes resources not in template (use with caution)

## 🧪 Testing

### Verify Deployment

```bash
# Check App Services exist
az webapp list \
  --resource-group rg-ops-tier-dev \
  --query "[].{Name:name, State:state, URL:defaultHostName}" \
  -o table

# Test backend health endpoint
curl https://api-subvending-001.azurewebsites.net/api/health

# Test frontend accessibility
curl -I https://app-subvending-001.azurewebsites.net
```

### Check Managed Identity

```bash
# Get backend Managed Identity
az webapp identity show \
  --name api-subvending-001 \
  --resource-group rg-ops-tier-dev \
  --query principalId -o tsv

# Get frontend Managed Identity
az webapp identity show \
  --name app-subvending-001 \
  --resource-group rg-ops-tier-dev \
  --query principalId -o tsv
```

## 🔍 Troubleshooting

### Issue: Deployment Fails with "Resource name already exists"

**Solution:** The resources may already exist. Use update mode or delete existing resources first.

```bash
# Check if App Services exist
az webapp show --name api-subvending-001 --resource-group rg-ops-tier-dev
az webapp show --name app-subvending-001 --resource-group rg-ops-tier-dev

# Delete if needed (CAUTION: deletes all data)
az webapp delete --name api-subvending-001 --resource-group rg-ops-tier-dev
```

### Issue: Bicep validation fails

**Solution:** Check syntax and parameter values.

```bash
# Validate template
az deployment group validate \
  --resource-group rg-ops-tier-dev \
  --template-file app-services.bicep \
  --parameters app-services.bicepparam

# Check Bicep version
az bicep version

# Upgrade Bicep
az bicep upgrade
```

### Issue: Managed Identity not working

**Solution:** Ensure RBAC roles are assigned after deployment.

```bash
# Get Managed Identity Principal ID
PRINCIPAL_ID=$(az webapp identity show \
  --name api-subvending-001 \
  --resource-group rg-ops-tier-dev \
  --query principalId -o tsv)

# Assign Key Vault Secrets User role
az role assignment create \
  --role "Key Vault Secrets User" \
  --assignee-object-id $PRINCIPAL_ID \
  --scope "/subscriptions/dee9fea3-65b6-45ad-8b44-f38b05c31fa9/resourceGroups/rg-ops-tier-dev/providers/Microsoft.KeyVault/vaults/kv-subvending-001"
```

## 📚 Next Steps

After deploying infrastructure:

1. **Configure Key Vault and RBAC**
   ```bash
   cd ../scripts
   .\Setup-KeyVault.ps1 -SubscriptionId "<subscription-id>"
   ```

2. **Deploy Application Code**
   - Option A: Use GitHub Actions (`.github/workflows/build-deploy.yml`)
   - Option B: Manual deployment with `az webapp deployment`

3. **Verify Health Endpoints**
   ```bash
   curl https://api-subvending-001.azurewebsites.net/api/health
   ```

4. **Configure Monitoring**
   - Set up Application Insights alerts
   - Configure log analytics workspace
   - Enable diagnostic settings

## 📖 References

- [Azure App Service Documentation](https://learn.microsoft.com/azure/app-service/)
- [Bicep Language Specification](https://learn.microsoft.com/azure/azure-resource-manager/bicep/)
- [Managed Identities for Azure Resources](https://learn.microsoft.com/azure/active-directory/managed-identities-azure-resources/)
- [Azure Landing Zones](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/landing-zone/)

---

**Author:** GitHub Copilot  
**Version:** 1.0  
**Last Updated:** November 11, 2025
