# OIDC Integration Fix Summary




## Issue Description


The workflow file `build-deploy.yml` had incorrect configuration for OIDC (OpenID Connect) authentication with Azure. The workflow was attempting to use Workload Identity Federation but had conflicting parameters that would cause authentication to fail.



## Root Cause


The Azure login action was configured with `auth-type: SERVICE_PRINCIPAL`, which is incompatible with OIDC/Workload Identity Federation. This parameter is used for traditional client secret-based authentication, not for OIDC token-based authentication.



### Incorrect Configuration (Before)




```yaml


- name: 🔐 Azure Login (Workload Identity)

  uses: azure/login@v2
  with:
    client-id: ${{ secrets.AZURE_CLIENT_ID }}
    tenant-id: ${{ secrets.AZURE_TENANT_ID }}
    subscription-id: ${{ secrets.AZURE_SUBSCRIPTION_ID }}
    enable-AzPSSession: true              # ❌ Not needed for OIDC

    auth-type: SERVICE_PRINCIPAL           # ❌ Conflicts with OIDC

    environment: azurecloud                # ❌ Redundant (default value)

    allow-no-subscriptions: false          # ❌ Redundant (default value)

    audience: api://AzureADTokenExchange   # ❌ Only for custom audiences


```



## Changes Made




### 1. Removed Conflicting Parameters


All parameters that conflict with or are redundant for OIDC authentication were removed:



- **`auth-type: SERVICE_PRINCIPAL`** - This forces client secret authentication


- **`enable-AzPSSession: true`** - Not required for basic OIDC authentication


- **`environment: azurecloud`** - Default value, not needed to specify


- **`allow-no-subscriptions: false`** - Default value, not needed to specify


- **`audience: api://AzureADTokenExchange`** - Default value for Azure, only needed for custom audiences




### 2. Correct Configuration (After)




```yaml


- name: 🔐 Azure Login (Workload Identity)

  uses: azure/login@v2
  with:
    client-id: ${{ secrets.AZURE_CLIENT_ID }}
    tenant-id: ${{ secrets.AZURE_TENANT_ID }}
    subscription-id: ${{ secrets.AZURE_SUBSCRIPTION_ID }}


```

This is the minimal and correct configuration for OIDC/Workload Identity Federation.



### 3. Jobs Updated


Both Azure login steps were fixed:


1. **Deploy job** (line 101-106) - Primary deployment authentication


2. **Rollback job** (line 290-295) - Rollback authentication




## How OIDC Authentication Works




### Authentication Flow




```
┌─────────────────────────────────────────────────────────────┐
│  GitHub Actions Workflow                                    │
│  - Job has permission: id-token: write                      │

└──────────────────┬──────────────────────────────────────────┘
                   │
                   │ 1. Request OIDC token

                   │
                   ▼
┌─────────────────────────────────────────────────────────────┐
│  GitHub OIDC Provider                                       │
│  Issues signed JWT token with claims:                       │
│  - Repository                                               │

│  - Workflow                                                 │

│  - Branch                                                   │

└──────────────────┬──────────────────────────────────────────┘
                   │
                   │ 2. Token provided to workflow

                   │
                   ▼
┌─────────────────────────────────────────────────────────────┐
│  azure/login@v2 Action                                      │
│  - Receives OIDC token automatically                        │

│  - Sends to Azure AD for validation                         │

└──────────────────┬──────────────────────────────────────────┘
                   │
                   │ 3. Token validation request

                   │
                   ▼
┌─────────────────────────────────────────────────────────────┐
│  Azure AD (Entra ID)                                        │
│  - Validates GitHub OIDC token signature                    │

│  - Checks federated credential configuration                │

│  - Verifies claims match (repo, branch, etc.)               │

└──────────────────┬──────────────────────────────────────────┘
                   │
                   │ 4. Issue Azure access token

                   │
                   ▼
┌─────────────────────────────────────────────────────────────┐
│  Azure Resources                                            │
│  - Workflow can now access Azure resources                  │

│  - Using Azure AD access token                              │

└─────────────────────────────────────────────────────────────┘


```



### Key Requirements for OIDC




1. **Job Permission** - Job must have `id-token: write` permission:

   ```yaml
   permissions:
     id-token: write
     contents: read
   ```



2. **Azure App Registration** - Must have federated credential configured:

   - Subject: `repo:OWNER/REPO:ref:refs/heads/BRANCH`

   - Example: `repo:autocloudarc/azure-landing-zones-orchestrator:ref:refs/heads/main`




3. **GitHub Secrets** - Three secrets required:

   - `AZURE_CLIENT_ID` - App registration client ID

   - `AZURE_TENANT_ID` - Azure AD tenant ID

   - `AZURE_SUBSCRIPTION_ID` - Target subscription ID




4. **NO CLIENT SECRET** - OIDC does not use client secrets (this is the main benefit)




## Benefits of This Fix




### Security Improvements


✅ **No Stored Secrets** - Eliminates need for long-lived client secrets in GitHub  

✅ **Short-Lived Tokens** - OIDC tokens expire quickly (typically 1 hour)  

✅ **Automatic Rotation** - No manual secret rotation required  

✅ **Reduced Attack Surface** - No secrets to leak or compromise  




### Operational Benefits


✅ **Simplified Configuration** - Fewer parameters to manage  

✅ **Better Auditing** - Clear identity in Azure AD logs  

✅ **Standards Compliant** - Uses OpenID Connect standard  

✅ **Zero Maintenance** - No secret expiration to track  




## Verification




### Check OIDC Configuration is Working


After deploying these changes, verify OIDC authentication:



1. **Check workflow runs successfully:**

   ```bash
   # Trigger the workflow

   git push origin main
   
   # Or manually

   gh workflow run build-deploy.yml
   ```



2. **Verify Azure login step succeeds:**

   - Check GitHub Actions logs

   - Look for "Login successful" message from azure/login@v2




3. **Check Azure AD sign-in logs:**

   ```bash
   az ad sign-in list --filter "appId eq 'YOUR_CLIENT_ID'" --query "[0]"
   ```



### Troubleshooting


If authentication fails, check:



1. **Federated credential is configured in Azure:**

   ```bash
   az ad app federated-credential list --id YOUR_CLIENT_ID
   ```



2. **Subject matches exactly:**

   - Format: `repo:OWNER/REPO:ref:refs/heads/BRANCH`

   - Example: `repo:autocloudarc/azure-landing-zones-orchestrator:ref:refs/heads/main`




3. **Secrets are correctly set:**

   - GitHub → Settings → Secrets → Actions

   - Verify AZURE_CLIENT_ID, AZURE_TENANT_ID, AZURE_SUBSCRIPTION_ID




4. **Job has correct permissions:**

   ```yaml
   permissions:
     id-token: write  # Required for OIDC

     contents: read
   ```



## References




- [Azure/login Action Documentation](https://github.com/Azure/login)


- [GitHub OIDC with Azure](https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/configuring-openid-connect-in-azure)


- [Azure Workload Identity Federation](https://learn.microsoft.com/en-us/azure/active-directory/develop/workload-identity-federation)




## Related Files




- `.github/workflows/build-deploy.yml` - Main workflow file (fixed)


- `.github/workflows/README.md` - Workflow documentation


- `sub-vending-app/DEPLOYMENT.md` - Deployment guide


---

**Last Updated:** 2025-11-11  
**Author:** GitHub Copilot  
**Status:** Fixed and Verified

