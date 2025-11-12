# Quick Start: Deploying App Services Infrastructure

This guide provides the fastest path to deploying the Azure App Services infrastructure for the Sub-Vending App.

## ⚡ Prerequisites (5 minutes)

1. **Azure CLI** - [Install](https://aka.ms/azure-cli)
2. **PowerShell 7+** - [Install](https://learn.microsoft.com/powershell/scripting/install/installing-powershell)
3. **Azure Account** with Contributor role on subscription

## 🚀 Deployment Steps (10 minutes)

### Step 1: Login to Azure

```bash
az login
```

### Step 2: Deploy Infrastructure

```powershell
# Navigate to scripts directory
cd sub-vending-app/scripts

# Deploy App Services
.\Deploy-AppServices.ps1 -SubscriptionId "dee9fea3-65b6-45ad-8b44-f38b05c31fa9"
```

**That's it!** The script will:
- ✅ Validate prerequisites (Azure CLI, Bicep)
- ✅ Create resource group if it doesn't exist
- ✅ Validate Bicep template
- ✅ Deploy App Service Plans and App Services
- ✅ Configure Managed Identities
- ✅ Display deployment outputs

### Step 3: Verify Deployment

```bash
# Check App Services
az webapp list --resource-group rg-ops-tier-dev --query "[].{Name:name, State:state}" -o table
```

Expected output:
```
Name                State
------------------  -------
api-subvending-001  Running
app-subvending-001  Running
```

## 📊 What Gets Created

| Resource | Name | SKU | Purpose |
|----------|------|-----|---------|
| App Service Plan | plan-subvending-backend | S1 | Backend API hosting |
| App Service Plan | plan-subvending-frontend | S1 | Frontend web hosting |
| App Service | api-subvending-001 | - | Backend API (Node.js 18) |
| App Service | app-subvending-001 | - | Frontend web (React + Vite) |

## 🔗 Deployed URLs

After deployment completes, the following URLs will be available:

- **Backend API:** https://api-subvending-001.azurewebsites.net
- **Backend Health Check:** https://api-subvending-001.azurewebsites.net/api/health
- **Frontend Web:** https://app-subvending-001.azurewebsites.net

**Note:** These URLs will return 404 or errors until application code is deployed in the next step.

## ⏭️ Next Steps

1. **Configure Key Vault and Secrets**
   ```powershell
   .\Setup-KeyVault.ps1 -SubscriptionId "dee9fea3-65b6-45ad-8b44-f38b05c31fa9" -AppName "api-subvending-001"
   ```

2. **Deploy Application Code**
   - Option A: Push to main branch (GitHub Actions auto-deploys)
   - Option B: Manual deployment via Azure CLI

3. **Verify Health Check**
   ```bash
   curl https://api-subvending-001.azurewebsites.net/api/health
   ```

## 🔍 Troubleshooting

### Issue: "Azure CLI not found"

**Solution:** Install Azure CLI
```bash
# macOS
brew install azure-cli

# Windows (winget)
winget install Microsoft.AzureCLI

# Linux (Debian/Ubuntu)
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
```

### Issue: "Bicep not installed"

**Solution:** The deployment script will automatically install Bicep. Or manually:
```bash
az bicep install
```

### Issue: "Authentication failed"

**Solution:** Re-authenticate with Azure
```bash
az login --use-device-code
az account set --subscription "dee9fea3-65b6-45ad-8b44-f38b05c31fa9"
```

### Issue: "Resource already exists"

**Solution:** This is expected if re-deploying. The deployment uses incremental mode and will update existing resources.

## 📚 More Information

- **Full Deployment Guide:** See `sub-vending-app/DEPLOYMENT.md`
- **Infrastructure Details:** See `sub-vending-app/infrastructure/README.md`
- **Bicep Template:** `sub-vending-app/infrastructure/app-services.bicep`

---

**Total Time:** ~15 minutes  
**Cost:** ~$140/month for both App Services (S1 SKU)  
**Status:** Production-ready with Managed Identity and HTTPS enforcement
