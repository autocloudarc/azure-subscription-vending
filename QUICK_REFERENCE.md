# Quick Reference Guide


## Azure Subscription Vending - Security & Operations


**Last Updated:** November 11, 2025  
**Status:** 🟢 Production Ready


---



## 🔑 Key Vault Information




### Vault Details


```
Name:    kv-subvending-001
Region:  eastus
Group:   sql-rgp-01
Sub:     976c53b8-965c-4f97-ab51-993195a8623c
Tenant:  54d665dd-30f1-45c5-a8d5-d6ffcdb518f9


```



### Stored Secrets


| Secret | Command to View |


|--------|-----------------|


| db-password | `az keyvault secret show --vault-name kv-subvending-001 --name db-password` |


| db-server | `az keyvault secret show --vault-name kv-subvending-001 --name db-server` |


| db-database | `az keyvault secret show --vault-name kv-subvending-001 --name db-database` |


| db-user | `az keyvault secret show --vault-name kv-subvending-001 --name db-user` |



### List All Secrets


```powershell
az keyvault secret list --vault-name kv-subvending-001


```

---



## 🔐 RBAC Roles




### User: autocloudarc@autocloudarc.dev


```powershell
Role: Key Vault Secrets Officer
Scope: /subscriptions/976c53b8-965c-4f97-ab51-993195a8623c/resourceGroups/sql-rgp-01/providers/Microsoft.KeyVault/vaults/kv-subvending-001
Permissions: Create, read, update, delete secrets


```

**Check Role Assignment:**


```powershell
az role assignment list --assignee autocloudarc@autocloudarc.dev \
  --scope /subscriptions/976c53b8-965c-4f97-ab51-993195a8623c/resourceGroups/sql-rgp-01/providers/Microsoft.KeyVault/vaults/kv-subvending-001


```



### Service Principal: e2b32ec9-ce30-4807-b58c-77c25dbd321c


```powershell
Role: Key Vault Secrets User
Scope: kv-subvending-001
Permissions: Read secrets only (least privilege)


```

**Check Role Assignment:**


```powershell
az role assignment list --assignee e2b32ec9-ce30-4807-b58c-77c25dbd321c \
  --scope /subscriptions/976c53b8-965c-4f97-ab51-993195a8623c/resourceGroups/sql-rgp-01/providers/Microsoft.KeyVault/vaults/kv-subvending-001


```

---



## 🚀 Application Modes




### Local Development (USE_KEY_VAULT=false)


```bash
cd sub-vending-app
NODE_ENV=development npm run start:quick


```
**Environment:**


- Fetches credentials from local `.env` file


- No Azure authentication required


- `.env` is gitignored (never committed)




### Production (USE_KEY_VAULT=true)


```bash
NODE_ENV=production npm run api


```
**Environment:**


- Fetches credentials from Azure Key Vault


- Requires Managed Identity or Service Principal


- No passwords in configuration


---



## 🧪 Testing




### Run Key Vault Integration Test


```bash
cd sub-vending-app
node api/test-keyvault.js


```

**Expected Output:**


```
✅ Configuration looks good!
✅ Successfully retrieved db-password from Key Vault
✅ All secrets retrieved successfully
✅ All Key Vault tests passed successfully!


```

---



## 📋 Common Tasks




### View Key Vault Secrets


```powershell


# List all secrets

az keyvault secret list --vault-name kv-subvending-001



# View specific secret

az keyvault secret show --vault-name kv-subvending-001 --name db-password



# Get secret value

az keyvault secret show --vault-name kv-subvending-001 --name db-password --query "value" -o tsv


```



### Update Database Password


```powershell


# Set new password in Key Vault

az keyvault secret set --vault-name kv-subvending-001 \
  --name db-password \
  --value "new-password-here"



# Verify update

az keyvault secret show --vault-name kv-subvending-001 --name db-password


```



### Configure Local Development


```bash


# 1. Create local .env file

cp sub-vending-app/.env.example sub-vending-app/.env



# 2. Set local credentials (NOT committed to git)


# Edit sub-vending-app/.env and set:


#   DB_PASSWORD=Sicherheit@2009  (or your local password)


#   USE_KEY_VAULT=false




# 3. Start application

cd sub-vending-app
npm run start:quick


```



### Configure Production Deployment


```bash


# Set environment variables (via App Service / Azure Container)

az webapp config appsettings set \
  --resource-group sql-rgp-01 \
  --name app-ghc-01 \
  --settings \
    USE_KEY_VAULT=true \
    AZURE_KEY_VAULT_NAME=kv-subvending-001 \
    AZURE_TENANT_ID=54d665dd-30f1-45c5-a8d5-d6ffcdb518f9 \
    AZURE_CLIENT_ID=e2b32ec9-ce30-4807-b58c-77c25dbd321c \
    AZURE_SUBSCRIPTION_ID=976c53b8-965c-4f97-ab51-993195a8623c


```

---



## 🔍 Troubleshooting




### Issue: "KeyVault object not found"


```powershell


# Verify Key Vault exists

az keyvault show --name kv-subvending-001



# If not found, create it

az keyvault create --name kv-subvending-001 \
  --resource-group sql-rgp-01 \
  --location eastus \
  --enable-rbac-authorization


```



### Issue: "Unauthorized to access Key Vault"


```powershell


# Check current user/principal

az account show



# Re-grant role assignment

az role assignment create \
  --role "Key Vault Secrets Officer" \
  --assignee-object-id $(az account show --query user.objectId -o tsv) \
  --scope /subscriptions/976c53b8-965c-4f97-ab51-993195a8623c/resourceGroups/sql-rgp-01/providers/Microsoft.KeyVault/vaults/kv-subvending-001


```



### Issue: "Failed to retrieve secret db-password"


```powershell


# Verify secret exists

az keyvault secret list --vault-name kv-subvending-001



# If missing, recreate

az keyvault secret set --vault-name kv-subvending-001 \
  --name db-password \
  --value "Sicherheit@2009"


```



### Issue: Application fails to connect to database


```bash


# 1. Test Key Vault connectivity

cd sub-vending-app
node api/test-keyvault.js



# 2. Verify database credentials are correct

az keyvault secret show --vault-name kv-subvending-001 --name db-server
az keyvault secret show --vault-name kv-subvending-001 --name db-database
az keyvault secret show --vault-name kv-subvending-001 --name db-user
az keyvault secret show --vault-name kv-subvending-001 --name db-password



# 3. Test database connection

sqlcmd -S svr-ghc-01.database.windows.net -U sqladmin -P "Sicherheit@2009" -d vending


```

---



## 📊 Monitoring




### Check Key Vault Access Logs


```powershell


# View recent activities

az monitor activity-log list \
  --resource-group sql-rgp-01 \
  --resource kv-subvending-001 \
  --resource-type Microsoft.KeyVault/vaults \
  --output table


```



### Monitor Secret Access


```powershell


# List who accessed secrets

az keyvault secret list --vault-name kv-subvending-001 --query "[].attributes.updated" -o table


```

---



## 📝 Documentation




### Files to Review


- **`SECURITY_IMPLEMENTATION_SUMMARY.md`** - Complete security implementation details


- **`PROJECT_STATUS_REPORT.md`** - Current project phase and status


- **`LOCAL_DEVELOPMENT.md`** - Local development setup guide


- **`.env.example`** - Configuration template


- **`api/test-keyvault.js`** - Integration test code




### Key Configuration Files


- **`api/config/keyVault.js`** - Key Vault client configuration


- **`api/server.js`** - Application server with Key Vault integration


- **`package.json`** - Dependencies (includes @azure/keyvault-secrets)


---



## 🔄 Credential Rotation




### When to Rotate


- Quarterly security review


- After staff changes


- If credential compromise is suspected


- Per company security policy




### How to Rotate


```powershell


# Step 1: Update password in database


# (Connect to Azure SQL and change password for sqladmin user)

ALTER LOGIN sqladmin WITH PASSWORD = 'NewSecurePassword123!@#'



# Step 2: Update Key Vault

az keyvault secret set --vault-name kv-subvending-001 \
  --name db-password \
  --value "NewSecurePassword123!@#"



# Step 3: Verify in application

cd sub-vending-app
node api/test-keyvault.js


# Should output: ✅ All Key Vault tests passed successfully!




# Step 4: Restart application (automatic cache refresh within 1 hour)


# Or manually clear cache if needed


```

---



## 🏥 Health Checks




### API Health Check


```bash


# Local

curl <http://localhost:3001/api/health>



# Response should be:


# {"status":"OK","message":"API is running","mode":"Database Connected"}


```



### Database Connection


```bash


# Test SQL connection

sqlcmd -S svr-ghc-01.database.windows.net \
  -U sqladmin \
  -P "Sicherheit@2009" \
  -d vending \
  -Q "SELECT 1"



# Should return: (1 row affected)


```



### Key Vault Connection


```bash


# Run integration test

cd sub-vending-app
node api/test-keyvault.js


```

---



## 📞 Support




### When Things Break




1. **Check logs:**

   ```bash
   # Application logs

   cd sub-vending-app
   tail -f logs/app.log
   
   # Key Vault test output

   node api/test-keyvault.js
   ```



2. **Verify configuration:**

   - Check `.env` file for correct values

   - Verify RBAC role assignments

   - Confirm Key Vault secrets exist




3. **Review documentation:**

   - `SECURITY_IMPLEMENTATION_SUMMARY.md` - Troubleshooting section

   - `LOCAL_DEVELOPMENT.md` - Setup issues

   - `api/test-keyvault.js` - Test output




4. **Common fixes:**

   - Clear cache: `node api/test-keyvault.js` (clears on rerun)

   - Restart app: Stop and start Node.js process

   - Re-authenticate: `az login`

   - Check roles: `az role assignment list --scope /subscriptions/.../kv-subvending-001`


---



## 🎯 Quick Commands




```bash


# Test everything

cd sub-vending-app && node api/test-keyvault.js



# Start local development

npm run start:quick



# Start just backend

npm run api



# Start just frontend

npm run dev



# View Key Vault secrets

az keyvault secret list --vault-name kv-subvending-001



# Update a secret

az keyvault secret set --vault-name kv-subvending-001 --name db-password --value "new-value"



# Check RBAC

az role assignment list --scope /subscriptions/976c53b8-965c-4f97-ab51-993195a8623c/resourceGroups/sql-rgp-01/providers/Microsoft.KeyVault/vaults/kv-subvending-001



# Authenticate to Azure

az login



# Set active subscription

az account set --subscription 976c53b8-965c-4f97-ab51-993195a8623c



# Check who you are

az account show


```

---

**Last Updated:** November 11, 2025  
**Next Review:** After Phase 8 (GitHub Actions testing)  
**Status:** 🟢 All systems operational

