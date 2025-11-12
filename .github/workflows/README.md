# GitHub Actions Pipeline - Configuration Guide




## Overview


The GitHub Actions workflow (`build-deploy.yml`) automates the build and deployment of the Sub-Vending App to Azure App Services.

**Workflow File:** `.github/workflows/build-deploy.yml`


---



## Required GitHub Secrets Setup


Before the workflow can run, you must configure these secrets in your GitHub repository.



### Step 1: Add Azure Credentials


Navigate to: **GitHub → Settings → Secrets and Variables → Actions → New Repository Secret**



#### Required Secrets for OIDC Authentication




#### Secret 1: `AZURE_CLIENT_ID` (REQUIRED)


- **Name:** `AZURE_CLIENT_ID`


- **Value:** `e2b32ec9-ce30-4807-b58c-77c25dbd321c`


- **Purpose:** Azure App Registration Client ID for OIDC/Workload Identity authentication




#### Secret 2: `AZURE_TENANT_ID` (REQUIRED)


- **Name:** `AZURE_TENANT_ID`


- **Value:** `54d665dd-30f1-45c5-a8d5-d6ffcdb518f9`


- **Purpose:** Azure AD Tenant ID for authentication




#### Secret 3: `AZURE_SUBSCRIPTION_ID` (REQUIRED)


- **Name:** `AZURE_SUBSCRIPTION_ID`


- **Value:** `976c53b8-965c-4f97-ab51-993195a8623c`


- **Purpose:** Target Azure subscription for deployment


**Note:** These three secrets are required for OIDC authentication. No client secret is needed as OIDC uses short-lived tokens issued by GitHub.




#### Secret 3: `EMAIL_USERNAME` (Optional)


- **Name:** `EMAIL_USERNAME`


- **Value:** `your-email@example.com`


- **Purpose:** For failure notifications




#### Secret 4: `EMAIL_PASSWORD` (Optional)


- **Name:** `EMAIL_PASSWORD`


- **Value:** `your-app-password`


- **Purpose:** SMTP authentication for email notifications




#### Secret 5: `EMAIL_TO` (Optional)


- **Name:** `EMAIL_TO`


- **Value:** `devops-team@example.com`


- **Purpose:** Recipient for failure emails


---



## Azure OIDC Setup (Required Before First Run)


Before the workflow can authenticate with Azure, you must configure Workload Identity Federation in Azure AD:



### Step 1: Configure Federated Credential in Azure


Using Azure CLI:



```bash


# Set variables

APP_ID="e2b32ec9-ce30-4807-b58c-77c25dbd321c"
TENANT_ID="54d665dd-30f1-45c5-a8d5-d6ffcdb518f9"
SUBSCRIPTION_ID="976c53b8-965c-4f97-ab51-993195a8623c"



# Create federated credential for main branch

az ad app federated-credential create \
  --id $APP_ID \
  --parameters '{
    "name": "github-main-branch",
    "issuer": "<https://token.actions.githubusercontent.com",>
    "subject": "repo:autocloudarc/azure-landing-zones-orchestrator:ref:refs/heads/main",
    "audiences": ["api://AzureADTokenExchange"]
  }'


```

Or using Azure Portal:


1. Navigate to **Azure AD → App registrations**


2. Select app: `e2b32ec9-ce30-4807-b58c-77c25dbd321c`


3. Go to **Certificates & secrets → Federated credentials**


4. Click **Add credential**


5. Select **GitHub Actions deploying Azure resources**


6. Fill in:

   - **Organization:** autocloudarc

   - **Repository:** azure-landing-zones-orchestrator

   - **Entity type:** Branch

   - **GitHub branch name:** main

   - **Name:** github-main-branch


7. Click **Add**




### Step 2: Verify RBAC Permissions


Ensure the app registration has necessary permissions:



```bash


# Assign Contributor role on subscription (if not already assigned)

az role assignment create \
  --assignee $APP_ID \
  --role Contributor \
  --scope /subscriptions/$SUBSCRIPTION_ID



# Assign permissions on resource group

az role assignment create \
  --assignee $APP_ID \
  --role "Website Contributor" \
  --scope /subscriptions/$SUBSCRIPTION_ID/resourceGroups/sql-rgp-01


```



### Step 3: Test Authentication


Run the workflow manually to verify OIDC setup:



```bash


# Using GitHub CLI

gh workflow run build-deploy.yml



# Or via GitHub UI


# GitHub → Actions → "Build & Deploy Sub-Vending App" → Run workflow


```

---



## Workflow Jobs




### Job 1: Build

**Runs on:** `ubuntu-latest`


**Steps:**


1. Checkout code


2. Setup Node.js 18.x


3. Install frontend dependencies


4. Lint frontend code


5. Run frontend tests


6. Build frontend (creates `dist/` folder)


7. Install backend dependencies


8. Lint backend code


9. Run backend tests


10. Upload artifacts


**Triggers On:**


- Push to `main` branch


- Changes to `sub-vending-app/**` or workflow file


- Manual trigger (`workflow_dispatch`)




### Job 2: Deploy

**Runs on:** `ubuntu-latest`
**Requires:** Build job to pass


**Steps:**


1. **Validate Azure Credentials** - Checks that all required secrets are configured


2. Azure login using OIDC/Workload Identity Federation (no stored credentials)


3. Download build artifacts


4. Prepare backend deployment package


5. Deploy backend to `api-subvending-001`


6. Prepare frontend deployment package


7. Deploy frontend to `app-subvending-001`


8. Retrieve Key Vault secrets (for verification)


9. Wait 30 seconds for services to start


10. Health check backend (`/api/health`)


11. Health check frontend


12. Verify Application Insights is active


13. Run smoke tests (API endpoints)


14. Post success notification (if triggered from PR/issue)


**New Features (as of 2025-11-11):**


- ✅ Pre-deployment validation of Azure secrets


- ✅ Clear error messages if secrets are missing


- ✅ Improved notification handling for push events




### Job 3: Rollback (Conditional)

**Runs if:** Deploy fails AND on main branch
**Purpose:** Optional rollback steps for failed deployments




### Job 4: Notify

**Runs on:** Always
**Purpose:** Create deployment summary in GitHub Actions tab


---



## How It Works




### Trigger Conditions


The workflow automatically triggers when:



1. **Push to main branch** with changes to `sub-vending-app/` or workflow file


2. **Manual trigger** via GitHub Actions UI → "Run workflow"




### Build Phase




```
┌─────────────────────────────────────┐
│  Checkout Code                      │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│  Build Frontend                     │
│  - npm install                      │

│  - npm run build → dist/            │

└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│  Build Backend                      │
│  - npm install                      │

│  - npm ci --production              │

│  - Create deployment zip            │

└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│  Upload Artifacts                   │
│  - frontend-build → dist/           │

│  - backend-build → api/             │

└─────────────────────────────────────┘


```



### Deploy Phase




```
┌─────────────────────────────────────┐
│  Azure Login (Workload Identity)    │
│  Using AZURE_CLIENT_ID secret       │
└──────────────┬──────────────────────┘
               │
       ┌───────┴───────┐
       │               │
┌──────▼──────┐  ┌─────▼──────────┐
│Deploy       │  │Deploy          │
│Backend API  │  │Frontend App    │
│  ↓          │  │  ↓             │
│api-sub..    │  │app-sub...      │
└──────┬──────┘  └─────┬──────────┘
       │               │
       └───────┬───────┘
               │
┌──────────────▼──────────────────────┐
│  Health Checks (30 retries)         │
│  - GET /api/health                  │

│  - GET / (frontend)                 │

└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│  Smoke Tests                        │
│  - /api/health                      │

│  - /api/requests                    │

│  - /api/database/inspect            │

└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│  Post Notifications                 │
│  - Success comment on PR/commit     │

│  - Email on failure (optional)      │

└─────────────────────────────────────┘


```

---



## Environment Variables (Built-in)




| Variable | Value | Purpose |


|----------|-------|---------|


| `RESOURCE_GROUP` | `sql-rgp-01` | Azure resource group |


| `SUBSCRIPTION_ID` | `976c53b8-965c-4f97-ab51-993195a8623c` | Target subscription |


| `TENANT_ID` | `54d665dd-30f1-45c5-a8d5-d6ffcdb518f9` | Azure tenant |


| `KEY_VAULT_NAME` | `kv-subvending-001` | Key Vault for secret retrieval |


| `FRONTEND_APP_NAME` | `app-subvending-001` | Frontend app service |


| `BACKEND_APP_NAME` | `api-subvending-001` | Backend app service |

---



## Smoke Tests Performed




### 1. Backend Health Endpoint


```bash
GET <https://api-subvending-001.azurewebsites.net/api/health>
Response: { "status": "OK", "database": "Azure SQL", ... }


```



### 2. Backend Requests Endpoint


```bash
GET <https://api-subvending-001.azurewebsites.net/api/requests>
Response: [ { "id": 1, "status": "pending", ... }, ... ]


```



### 3. Database Inspection


```bash
GET <https://api-subvending-001.azurewebsites.net/api/database/inspect>
Response: { "success": true, "mode": "Database Connected", ... }


```



### 4. Frontend Accessibility


```bash
GET <https://app-subvending-001.azurewebsites.net>
Response: 200 OK (or 304 Not Modified)


```

---



## Success Indicators


Workflow succeeds when:

✅ Build completes without errors  
✅ Both frontend and backend deploy successfully  
✅ Health checks pass (backend responds with 200)  
✅ Frontend responds with 200 or 304  
✅ Smoke tests execute successfully  
✅ Artifacts uploaded  

---



## Failure Handling


If deployment fails:



1. ❌ Deployment job fails


2. 📧 Optional email notification sent (if configured)


3. 💬 GitHub comment posted on commit


4. 🔄 Rollback job logs previous deployment info


5. 🔗 Link to logs provided in summary


**View Logs:** GitHub → Actions → Workflow Run → View logs


---



## Manual Workflow Trigger


**To manually trigger deployment:**



1. Navigate to: **GitHub → Actions → "Build & Deploy Sub-Vending App"**


2. Click: **"Run workflow" → Run workflow button**


3. Workflow starts immediately without requiring a push


---



## Integration with Key Vault


The workflow automatically:



1. Logs in to Azure using OIDC/Workload Identity Federation (no stored credentials required)


2. Uses GitHub OIDC token to authenticate with Azure AD


3. Retrieves database password from Key Vault for verification


4. Passes Key Vault reference to deployed App Services


5. Services use Managed Identity to access Key Vault at runtime


**Benefits of OIDC:**


- No client secrets stored in GitHub


- Short-lived tokens (automatically expire)


- Enhanced security and compliance


- Zero secret rotation maintenance


---



## Artifact Retention




| Artifact | Retention | Purpose |


|----------|-----------|---------|


| frontend-build | 1 day | React dist/ folder |


| backend-build | 1 day | Node.js application |

*Artifacts auto-delete after 1 day to save storage*

---



## GitHub Actions Summary


After each workflow run, a deployment summary is created showing:



- Build result (✅ or ❌)


- Deploy result (✅ or ❌)


- Direct links to:

  - Frontend app

  - Backend API

  - Health check endpoint


---



## Notifications




### On Success


- ✅ GitHub comment posted on commit/PR


- 🔗 Links to deployed applications




### On Failure


- ❌ GitHub comment posted with error indication


- 📧 Email notification (if configured)


- 📊 Deployment summary updated


---



## Troubleshooting




### Workflow Won't Start


- Check: Branch must be `main`


- Check: Changes to `sub-vending-app/` or workflow file required


- Alternative: Use manual trigger




### Azure Secrets Not Configured (NEW)

**Error:** `AZURE_CLIENT_ID secret is not set`


**Solution:**


1. Go to GitHub → Settings → Secrets and variables → Actions


2. Click "New repository secret"


3. Add all three required secrets:

   - `AZURE_CLIENT_ID` - from Azure App Registration

   - `AZURE_TENANT_ID` - from Azure Portal

   - `AZURE_SUBSCRIPTION_ID` - from Azure Portal


4. See "Required GitHub Secrets Setup" section above for detailed instructions




### Azure Login Fails with AUTH_TYPE Error

**Error:** `Using auth-type: SERVICE_PRINCIPAL. Not all values are present`


**Root Cause:** This error occurs when OIDC secrets are not configured in GitHub


**Solution:**


1. Verify secrets are set correctly in GitHub (see above)


2. Ensure federated credential is configured in Azure (see "Azure OIDC Setup")


3. Check that the subject in federated credential matches: `repo:autocloudarc/azure-landing-zones-orchestrator:ref:refs/heads/main`


4. Verify the workflow has `permissions: id-token: write` (already configured)




### Build Fails


- Check: `npm install` output in logs


- Check: Node.js version (should be 18.x)


- Check: No syntax errors in code




### Deploy Fails


- Check: Azure login succeeded (should see validation step pass)


- Check: App Service exists: `api-subvending-001` and `app-subvending-001`


- Check: Managed Identity configured on App Services


- Check: RBAC role assigned ("Key Vault Secrets User")




### Notification Errors (Issue Comment 404)

**Error:** `Not Found` when trying to post issue comments


**Explanation:** This is expected when workflow is triggered by a push (not a PR). The workflow now handles this gracefully and logs instead of failing.




### Health Checks Fail


- Check: App Service is running (restart if needed)


- Check: Database connectivity from App Service


- Check: Secrets accessible via Key Vault




### Smoke Tests Fail


- Check: API endpoints responding with 200


- Check: Database connection pool working


- Check: Application Insights receiving data


---



## Next Steps




1. ✅ Add `AZURE_CLIENT_ID` secret to GitHub


2. ✅ Push code to `main` branch


3. ✅ Watch workflow run in GitHub Actions


4. ✅ Verify deployment at deployed URLs


5. ✅ Monitor Application Insights for errors


---



## Quick Reference




| Task | Command/Location |


|------|------------------|


| View workflow | `.github/workflows/build-deploy.yml` |


| Trigger manually | GitHub → Actions → Run workflow |


| View logs | GitHub → Actions → Workflow Run |


| Check deployment | `<https://api-subvending-001.azurewebsites.net/api/health`> |


| Add secrets | GitHub → Settings → Secrets → Actions |


| View summary | GitHub → Actions → Workflow Run → Summary |

---

**Last Updated:** November 11, 2025  
**Version:** 1.1  
**Status:** Enhanced with secret validation and improved error handling

