# Subscription Security Update Summary

## What Changed

✅ **Subscription IDs are NO LONGER hardcoded in source code**

### Before (Insecure)
```powershell
# ❌ BAD - Exposed in public repo
$mockSubscriptions = @(
    @{ name = "azr-mge-dev-sub-07"; id = "97faaaf2-cb3e-4a96-ae05-335a2fc0eacd" },
    @{ name = "azr-mge-dev-sub-08"; id = "22a22632-b98b-494f-b308-529888ddeb59" },
    ...
)
```

### After (Secure)
```powershell
# ✅ GOOD - Loaded from environment variable
$mockSubsJson = [System.Environment]::GetEnvironmentVariable("MOCK_SUBSCRIPTIONS_JSON")
# Subscription IDs are NOT in the script at all
```

## Files Updated

1. **`create_mca_subscription.py`**
   - Removed hardcoded subscription IDs
   - Now requires `MOCK_SUBSCRIPTIONS_JSON` environment variable
   - Fails gracefully with setup instructions if variable not set

2. **`Create-McaSubscription.ps1`**
   - Removed hardcoded subscription IDs from fallback code
   - Now requires `MOCK_SUBSCRIPTIONS_JSON` environment variable
   - Fails gracefully with setup instructions if variable not set

3. **`.env.example`** (New)
   - Template showing required environment variables
   - Safe to commit (no actual secrets)
   - Guides users on setup

4. **`SECURITY.md`** (New)
   - Complete security guide
   - Setup instructions for local and CI/CD
   - Best practices and troubleshooting

## How to Use

### Local Development

```bash
# 1. Copy template
cp .env.example .env

# 2. Edit .env with your subscription IDs
nano .env

# 3. Load environment variables
export $(cat .env | xargs)

# 4. Run script
python create_mca_subscription.py
# or
./Create-McaSubscription.ps1
```

### GitHub Actions CI/CD

1. Go to repository Settings → Secrets and variables → Actions
2. Click "New repository secret"
3. Name: `MOCK_SUBSCRIPTIONS_JSON`
4. Value: `[{"name":"azr-mge-dev-sub-07","id":"97faaaf2-..."},...]`

```yaml
# In workflow YAML
- name: Create Subscription
  env:
    MOCK_SUBSCRIPTIONS_JSON: ${{ secrets.MOCK_SUBSCRIPTIONS_JSON }}
  run: python create_mca_subscription.py
```

## Security Checklist

- ✅ Subscription IDs removed from Python script
- ✅ Subscription IDs removed from PowerShell script
- ✅ No hardcoded fallback values
- ✅ Environment variable loading required
- ✅ `.env` is in `.gitignore`
- ✅ `.env.example` template provided (safe to commit)
- ✅ Comprehensive security documentation created

## Verification

### Check that IDs are not in code:
```bash
git grep "97faaaf2-cb3e-4a96-ae05-335a2fc0eacd" -- "*.py" "*.ps1"
# Should return nothing (only .env.example in documentation is acceptable)
```

### Check that scripts load from environment:
```bash
grep -n "MOCK_SUBSCRIPTIONS_JSON" create_mca_subscription.py Create-McaSubscription.ps1
# Should show: os.getenv("MOCK_SUBSCRIPTIONS_JSON")
# Should show: [System.Environment]::GetEnvironmentVariable("MOCK_SUBSCRIPTIONS_JSON")
```

## Next Steps

1. **Commit these changes** with message:
   ```bash
   git add sub-vending/src/create-subs/
   git commit -m "security(sub-vending): move subscription IDs to environment variables"
   git push origin main
   ```

2. **For team members**: Copy `.env.example` to `.env` and add their subscription IDs

3. **For CI/CD**: Add `MOCK_SUBSCRIPTIONS_JSON` secret to GitHub Secrets

4. **For Terraform**: Use the `.env` file when running ALZ accelerator scripts

## References

- Full security guide: `SECURITY.md`
- Setup template: `.env.example`
- Repository security policy: `.github/SECURITY.md` (if exists)
