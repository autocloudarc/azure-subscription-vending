# Quick Start: Sub-Vending App Production Deployment


**Quick Reference for Phases 0-4 Deployment**  

For detailed procedures, see: `DEPLOYMENT.md`

---



## Prerequisites Checklist




- [ ] Azure CLI installed: `az --version`


- [ ] PowerShell 7+: `pwsh --version`


- [ ] Node.js 18+: `node --version`


- [ ] Git CLI: `git --version`


- [ ] Subscription ID: `976c53b8-965c-4f97-ab51-993195a8623c`


- [ ] Database password ready (securely stored)


---



## One-Command Deployment Sequence




```powershell


# Set variables

$sub = "976c53b8-965c-4f97-ab51-993195a8623c"
$tenant = "54d665dd-30f1-45c5-a8d5-d6ffcdb518f9"
$client = "e2b32ec9-ce30-4807-b58c-77c25dbd321c"
$rg = "rg-dta-tier-dev"
$dbPass = "YourSecurePassword123!"  # Use secure input in production




# 1. Login & Set Subscription

az login
az account set --subscription $sub



# 2. Create Key Vault Infrastructure

cd sub-vending-app
.\scripts\Setup-KeyVault.ps1 -SubscriptionId $sub -TenantId $tenant -ClientId $client



# 3. Secure Repository

.\scripts\Secure-Repository.ps1



# 4. Install Dependencies

cd api
npm install



# 5. Build Application

cd ..
npm run build



# 6. Deploy Backend

cd api
npm ci --production
Compress-Archive -Path @("*.js", "config/", "node_modules/") -DestinationPath "api-deploy.zip"
az webapp deployment source config-zip -g $rg -n "api-subvending-001" --src "api-deploy.zip"



# 7. Deploy Frontend

cd ../dist
Compress-Archive -Path "*" -DestinationPath "frontend-deploy.zip"
az webapp deployment source config-zip -g $rg -n "app-subvending-001" --src "frontend-deploy.zip"



# 8. Verify Deployment

$api = "<https://api-subvending-001.azurewebsites.net/api/health">
$app = "<https://app-subvending-001.azurewebsites.net">
Write-Host "API: $(Invoke-RestMethod -Uri $api)"
Write-Host "App: $(Invoke-WebRequest -Uri $app -SkipHttpsCheck).StatusCode"


```

---



## Critical URLs




| Resource | URL |


|----------|-----|


| Frontend App | <https://app-subvending-001.azurewebsites.net> |


| Backend API | <https://api-subvending-001.azurewebsites.net> |


| API Health | <https://api-subvending-001.azurewebsites.net/api/health> |


| Key Vault | <https://kv-subvending-001.vault.azure.net/> |


| SQL Database | svr-ghc-01.database.windows.net:1433 |


| Portal | <https://portal.azure.com/#resource/subscriptions/976c53b8-965c-4f97-ab51-993195a8623c> |

---



## Health Check Commands




```powershell


# ✅ API Health

Invoke-RestMethod -Uri "<https://api-subvending-001.azurewebsites.net/api/health">



# ✅ Database Connection

az sql db show -s "svr-ghc-01" -n "vending" -g "rg-dta-tier-dev"



# ✅ Key Vault Secrets

az keyvault secret list --vault-name "kv-subvending-001"



# ✅ Managed Identity RBAC

$pid = az webapp identity show -n "api-subvending-001" -g "rg-dta-tier-dev" --query "principalId" -o tsv
az role assignment list --assignee-object-id $pid --scope "/subscriptions/976c53b8-965c-4f97-ab51-993195a8623c"



# ✅ Application Logs

az webapp log tail -n "api-subvending-001" -g "rg-dta-tier-dev"


```

---



## Emergency Procedures




### Database Connection Failing


```powershell


# Restart App Service

az webapp restart -g "rg-dta-tier-dev" -n "api-subvending-001"



# Check logs

az webapp log tail -g "rg-dta-tier-dev" -n "api-subvending-001" --lines 50


```



### Key Vault Not Accessible


```powershell


# Verify Managed Identity

$pid = az webapp identity show -g "rg-dta-tier-dev" -n "api-subvending-001" --query "principalId" -o tsv



# Re-assign RBAC role

az role assignment create \
    --role "Key Vault Secrets User" \
    --assignee-object-id $pid \
    --scope "/subscriptions/976c53b8-965c-4f97-ab51-993195a8623c/resourcegroups/rg-dta-tier-dev/providers/Microsoft.KeyVault/vaults/kv-subvending-001"


```



### Restore from Backup


```powershell


# Point-in-time restore

az sql db restore \
    -s "svr-ghc-01" \
    -n "vending-restored" \
    --source-server "svr-ghc-01" \
    --source-name "vending" \
    --restore-point-in-time "2025-01-15T10:00:00Z" \
    -g "rg-dta-tier-dev"


```

---



## Key Vault Secret Rotation




```powershell


# Generate new password

$newPass = ([System.Web.Security.Membership]::GeneratePassword(20, 3))



# Update SQL Server

sqlcmd -S "svr-ghc-01.database.windows.net" -d "vending" -U "sqladmin" `
    -P (az keyvault secret show --vault-name "kv-subvending-001" --name "db-password" --query "value" -o tsv) `
    -Q "ALTER LOGIN sqladmin WITH PASSWORD = '$newPass'"



# Update Key Vault (atomic - no downtime)

az keyvault secret set --vault-name "kv-subvending-001" --name "db-password" --value $newPass



# Clear app cache (application will re-fetch on next request)


# Restart app for immediate effect

az webapp restart -g "rg-dta-tier-dev" -n "api-subvending-001"


```

---



## Monitoring Dashboard Setup




```powershell


# View API errors

az monitor app-insights metrics show \
    -g "rg-dta-tier-dev" \
    --app "insights-subvending-001" \
    --metric "requests/failed" \
    --start-time "2025-01-15T00:00:00Z"



# View database metrics

az monitor metrics list \
    --resource "/subscriptions/976c53b8-965c-4f97-ab51-993195a8623c/resourceGroups/rg-dta-tier-dev/providers/Microsoft.Sql/servers/svr-ghc-01/databases/vending" \
    --metric "cpu_percent" "dtu_consumption_percent"



# Create alert

az monitor metrics alert create \
    --name "HighErrorRate" \
    -g "rg-dta-tier-dev" \
    --scopes "/subscriptions/976c53b8-965c-4f97-ab51-993195a8623c/resourcegroups/rg-dta-tier-dev/providers/microsoft.insights/components/insights-subvending-001" \
    --condition "avg FailedRequests > 100" \
    --window-size 5m \
    --evaluation-frequency 1m


```

---



## Project Files Reference




| File | Purpose | Status |


|------|---------|--------|


| `sub-vending-app/api/config/keyVault.js` | Secret retrieval from Key Vault | ✅ Ready |


| `sub-vending-app/api/.env.production` | Production environment config | ✅ Ready |


| `sub-vending-app/api/server.js` | Updated for Key Vault integration | ✅ Ready |


| `sub-vending-app/api/package.json` | Azure SDK dependencies added | ✅ Ready |


| `sub-vending-app/scripts/Setup-KeyVault.ps1` | Key Vault automation | ✅ Ready |


| `sub-vending-app/scripts/Secure-Repository.ps1` | Security hardening | ✅ Ready |


| `sub-vending-app/config/deployment-config.yaml` | Infrastructure specification | ✅ Ready |


| `sub-vending-app/DEPLOYMENT.md` | Detailed deployment guide | ✅ Ready |


| `.github/workflows/build-deploy.yml` | CI/CD pipeline | ⏳ Pending |


| `azure-pipelines.yml` | Azure DevOps pipeline | ⏳ Pending |

---



## Success Criteria


Deployment is **COMPLETE** when:




- ✅ `GET /api/health` returns `status: "OK"`


- ✅ Frontend loads at <https://app-subvending-001.azurewebsites.net>


- ✅ No errors in Application Insights


- ✅ Database query succeeds


- ✅ Key Vault secrets accessible


- ✅ Response time < 2 seconds


- ✅ Zero 5xx errors


- ✅ Backup job completed


---



## Support Contacts




| Issue | Contact | Escalation |


|-------|---------|------------|


| Deployment | Azure Landing Zones Team | DevOps Lead |


| Database | SQL DBA | Cloud Architect |


| Security | Security Team | CISO |


| Monitoring | Platform Engineering | VP Engineering |

---



## Next Steps After Deployment




1. **Verify Production:** Test all API endpoints


2. **Monitor:** Enable dashboards and alerts


3. **Document:** Update runbooks with actual URLs/IPs


4. **Train:** Brief operations team on monitoring


5. **Plan:** Schedule automated testing and backups


6. **Review:** Post-deployment review with stakeholders


---

**Questions?** Refer to DEPLOYMENT.md or contact the Azure Landing Zones team.


**Last Updated:** January 15, 2025  
**Version:** 1.0

