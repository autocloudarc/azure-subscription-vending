# PR #21: Enable Verbose Logging and Fix Deployment Error




## Quick Links


- 📋 [Technical Documentation](./DEPLOYMENT-FIX-SUMMARY.md)


- 🎨 [Visual Guide](./WORKFLOW-IMPROVEMENTS.md)


- 📝 [Workflow File](./.github/workflows/build-deploy.yml)




## What This PR Fixes




### The Problem


```
❌ Deployment Failed
Error: Resource api-subvending-001 of type Microsoft.Web/Sites doesn't exist.


```



### The Solution

✅ **Automatic infrastructure deployment** before app deployment

✅ **Verbose logging** throughout the entire workflow

✅ **Resource validation** to ensure everything exists

✅ **Better error handling** with clear messages




## Changes Summary




### 1. Workflow Enhancements


- Added `ACTIONS_STEP_DEBUG: true` for step debugging


- Added `ACTIONS_RUNNER_DEBUG: true` for runner debugging


- Added `set -x` to all bash scripts for command echoing


- Added `--verbose` and `--debug` to all Azure CLI commands


- Added visual separators and emojis for log readability




### 2. Infrastructure Deployment

Added new deployment step that:


- Creates resource group if it doesn't exist


- Deploys Bicep template for all required resources:

  - 2 App Service Plans (S1 Standard, Linux)

  - 2 App Services (Node 18-lts)

  - System-Assigned Managed Identity

  - Production security settings


- Uses incremental mode (safe for existing resources)


- Validates resources exist before app deployment




### 3. Bug Fixes


- Fixed rollback job Azure CLI command


- Added proper error handling throughout


- Improved deployment package preparation




## Infrastructure Created




```
sql-rgp-01 (Resource Group)
├── plan-subvending-backend (App Service Plan - S1 Standard)

├── plan-subvending-frontend (App Service Plan - S1 Standard)

├── api-subvending-001 (Backend App Service)
└── app-subvending-001 (Frontend App Service)


```

**Features:**


- HTTPS Only ✓


- TLS 1.2 Minimum ✓


- CORS Configured ✓


- Managed Identity ✓


- Application Insights ✓


**Cost:** ~$144/month (S1 Standard tier)




## Testing Instructions




### Option 1: Merge to Main

The workflow automatically runs on:


- Push to main branch


- Changes to `sub-vending-app/**`


- Changes to `.github/workflows/build-deploy.yml`




### Option 2: Manual Trigger


1. Go to Actions tab


2. Select "Build & Deploy Sub-Vending App"


3. Click "Run workflow"


4. Select branch: `copilot/enable-verbose-logging-fix-deployment-error`


5. Click "Run workflow"




### Expected Results


1. **Build job completes** - Frontend and backend compiled


2. **Infrastructure deployed** - All Azure resources created


3. **Resources validated** - App Services confirmed to exist


4. **Applications deployed** - Code deployed to App Services


5. **Health checks pass** - Backend and frontend responding


6. **Smoke tests pass** - API endpoints working




### Where to See Verbose Logs


1. Navigate to Actions → Click on workflow run


2. Click on any job (Build, Deploy, etc.)


3. Expand any step to see detailed verbose output


4. Look for:

   - `+ az command...` = Actual commands executed

   - `━━━━━━━━` = Section separators

   - `🔍 🏗️ 📦 🚀 ❤️ 🧪` = Operation types

   - `✅ ❌` = Success/failure indicators




## Debugging Guide




### Common Issues


**Issue:** Secrets not configured
**Solution:** Check repository secrets exist:


- `AZURE_CLIENT_ID`


- `AZURE_TENANT_ID`


- `AZURE_SUBSCRIPTION_ID`


**Issue:** Bicep deployment fails
**Solution:** Check verbose logs for specific error, verify:


- Subscription ID is correct


- Service principal has Contributor role


- Location is valid (eastus)


**Issue:** App Service deployment fails
**Solution:** Check:


- App Service exists (validation step output)


- Deployment package is valid


- App Service plan has capacity


**Issue:** Health check times out
**Solution:** Check:


- App Service logs in Azure Portal


- Application is starting correctly


- Dependencies (database, key vault) are accessible




## Files Changed




### Modified


- `.github/workflows/build-deploy.yml` - Main workflow file

  - 147 insertions, 26 deletions

  - Added infrastructure deployment

  - Added verbose logging

  - Fixed rollback job




### Created


- `DEPLOYMENT-FIX-SUMMARY.md` - Technical documentation

  - Problem analysis

  - Solution details

  - Testing recommendations




- `WORKFLOW-IMPROVEMENTS.md` - Visual guide

  - Before/After diagrams

  - Verbose logging comparison

  - Infrastructure visualization

  - Debugging tips

  - Cost estimates




- `PR-README.md` - This file

  - Quick reference

  - Testing instructions

  - Troubleshooting guide




## Security


✅ **CodeQL scan passed** - No vulnerabilities detected




### Security Features


- OIDC authentication (no stored credentials)


- Secrets masked in logs


- HTTPS only for App Services


- TLS 1.2 minimum


- System-Assigned Managed Identity


- No hardcoded secrets in code




## Benefits




### 1. No More Deployment Failures


- Infrastructure is created automatically


- No manual Azure Portal setup required


- Safe to run on fresh subscriptions




### 2. Better Debugging


- Verbose logs show every step


- Visual separators make logs scannable


- Emojis indicate operation types


- Clear error messages with context




### 3. Idempotent Operations


- Safe to run multiple times


- Incremental deployment mode


- No risk of data loss


- No accidental resource deletion




### 4. Improved Reliability


- Resource validation before use


- Health checks confirm deployment


- Smoke tests verify functionality


- Better error handling throughout




### 5. Cost Transparency


- Clear infrastructure definition


- Cost estimates provided


- Easy to change SKU for dev/test




## Rollout Strategy




### Phase 1: PR Review (Current)


- Code review


- Documentation review


- Architecture review




### Phase 2: Testing


- Merge to main


- Monitor first deployment


- Verify verbose logs appear


- Confirm infrastructure created




### Phase 3: Validation


- Run health checks manually


- Test API endpoints


- Verify database connectivity


- Check Application Insights




### Phase 4: Monitoring


- Watch for errors in next few runs


- Gather feedback from team


- Make adjustments if needed




## Rollback Plan


If issues occur after merge:


1. Revert the PR merge


2. Infrastructure remains in Azure (safe)


3. Apps continue running on existing deployment


4. Fix issues in new PR


5. Re-deploy when ready


**Note:** The infrastructure deployment is incremental and won't delete existing resources, making rollback safe.




## Questions?




### Technical Questions

See [DEPLOYMENT-FIX-SUMMARY.md](./DEPLOYMENT-FIX-SUMMARY.md)



### Workflow Questions

See [WORKFLOW-IMPROVEMENTS.md](./WORKFLOW-IMPROVEMENTS.md)



### Azure Questions

Check the Bicep file: `sub-vending-app/infrastructure/app-services.bicep`



### Still Stuck?

Contact the team or create an issue with:


- Link to failed workflow run


- Relevant log excerpts


- Description of expected vs actual behavior




## Approval Checklist


Before merging, verify:


- [ ] Code review completed


- [ ] Documentation reviewed


- [ ] Security scan passed (✅ Complete)


- [ ] YAML validation passed (✅ Complete)


- [ ] Testing strategy agreed


- [ ] Cost approval obtained (~$144/month)


- [ ] Rollback plan understood




## After Merge


Monitor:


1. First workflow run completes successfully


2. Infrastructure created in Azure Portal


3. Applications accessible via URLs


4. No new errors in subsequent runs


Celebrate! 🎉

---

**Ready to merge when approved.** All changes are minimal, focused, and well-documented.

