# Security Guide: Mock Subscription Management

## Overview

The subscription creation scripts use **mock subscription IDs** per `sub-vending.prompt.md` requirements. This guide explains how to securely manage these IDs in a public repository.

## Security Best Practices

### 1. **Environment Variables (Recommended)**

Subscription IDs are **never hardcoded** in the source code. Instead, they're loaded from environment variables:

```bash
# .env file (gitignored - never committed)
MOCK_SUBSCRIPTIONS_JSON='[{"name":"azr-mge-dev-sub-07","id":"97faaaf2-cb3e-4a96-ae05-335a2fc0eacd"},...]'
```

### 2. **File Structure for Security**

```
create-subs/
├── .env.example           ✅ COMMITTED - Template showing required variables
├── .env                   ❌ GITIGNORED - Your actual subscription IDs (LOCAL ONLY)
├── create_mca_subscription.py
├── Create-McaSubscription.ps1
└── SECURITY.md           ✅ COMMITTED - This file
```

### 3. **GitHub Secrets Alternative**

If these scripts are used in GitHub Actions, store subscriptions in GitHub Secrets instead:

```bash
# GitHub Actions workflow
- name: Create Subscription
  env:
    MOCK_SUBSCRIPTIONS_JSON: ${{ secrets.MOCK_SUBSCRIPTIONS_JSON }}
  run: python create_mca_subscription.py
```

## Setup Instructions

### Local Development

1. **Create `.env` file** from template:
   ```bash
   cd sub-vending/src/create-subs
   cp .env.example .env
   ```

2. **Update with your subscription IDs**:
   ```bash
   # Edit .env with your actual values
   nano .env
   ```

3. **Verify `.env` is ignored**:
   ```bash
   git status
   # Should NOT show .env in the output
   ```

### For CI/CD (GitHub Actions)

1. **Add GitHub Secret**:
   - Go to: Settings → Secrets and variables → Actions
   - Click "New repository secret"
   - Name: `MOCK_SUBSCRIPTIONS_JSON`
   - Value: Your JSON subscription array

2. **Reference in workflow**:
   ```yaml
   - name: Create Subscription
     env:
       MOCK_SUBSCRIPTIONS_JSON: ${{ secrets.MOCK_SUBSCRIPTIONS_JSON }}
     run: python create_mca_subscription.py
   ```

## Environment Variable Format

### Single Variable (Recommended)

```bash
# .env
MOCK_SUBSCRIPTIONS_JSON='[
  {"name":"azr-mge-dev-sub-07","id":"97faaaf2-cb3e-4a96-ae05-335a2fc0eacd"},
  {"name":"azr-mge-dev-sub-08","id":"22a22632-b98b-494f-b308-529888ddeb59"},
  {"name":"azr-mge-dev-sub-09","id":"02a2b49c-a3ac-4c67-ab5a-6a7d36a3511c"},
  {"name":"azr-mge-dev-sub-10","id":"7838ee5f-c27b-4062-a4c2-7fe08fb41a29"}
]'
```

### Multiline Format (For readability)

```bash
# .env (same as above, just formatted)
MOCK_SUBSCRIPTIONS_JSON='[{"name":"azr-mge-dev-sub-07","id":"97faaaf2-cb3e-4a96-ae05-335a2fc0eacd"},{"name":"azr-mge-dev-sub-08","id":"22a22632-b98b-494f-b308-529888ddeb59"},{"name":"azr-mge-dev-sub-09","id":"02a2b49c-a3ac-4c67-ab5a-6a7d36a3511c"},{"name":"azr-mge-dev-sub-10","id":"7838ee5f-c27b-4062-a4c2-7fe08fb41a29"}]'
```

## Security Checklist

- [ ] `.env` file is in `.gitignore` ✅ (already configured)
- [ ] `.env` file is NOT committed to repository
- [ ] `.env.example` is committed as a template ✅
- [ ] Subscription IDs are loaded from environment variables, not hardcoded
- [ ] For CI/CD, sensitive data is in GitHub Secrets, not in workflow YAML
- [ ] Team members understand they need to create their own `.env` file
- [ ] Documentation explains the setup process (.env.example includes instructions)

## Verifying Security

### Check 1: Verify `.env` is Ignored

```bash
git check-ignore .env
# Output: .env (means it's gitignored ✅)
```

### Check 2: Verify No Secrets in Git History

```bash
# Search for subscription ID patterns in git history
git log -S "97faaaf2-cb3e-4a96-ae05-335a2fc0eacd" --oneline
# Should return nothing (or only recent .env.example changes)
```

### Check 3: Verify Scripts Load from Environment

```bash
# Python
grep -n "MOCK_SUBSCRIPTIONS_JSON" create_mca_subscription.py
# Should show: os.getenv("MOCK_SUBSCRIPTIONS_JSON")

# PowerShell
grep -n "MOCK_SUBSCRIPTIONS_JSON" Create-McaSubscription.ps1
# Should show references to environment variable
```

## What NOT to Do ❌

1. **Don't hardcode subscription IDs** in scripts
   ```python
   # ❌ BAD
   MOCK_SUBSCRIPTIONS = [{"id": "97faaaf2-..."}]
   ```

2. **Don't commit `.env` file**
   ```bash
   # ❌ BAD
   git add .env
   git commit -m "Add .env file"
   ```

3. **Don't store secrets in workflow YAML**
   ```yaml
   # ❌ BAD
   env:
     SUBSCRIPTION_ID: 97faaaf2-cb3e-4a96-ae05-335a2fc0eacd
   ```

4. **Don't share `.env` file publicly**
   ```bash
   # ❌ BAD
   cat .env | share_with_team  # Never do this!
   ```

## What TO DO ✅

1. **Store in `.env` (local)** or **GitHub Secrets (CI/CD)**
2. **Commit `.env.example`** with template values
3. **Load from environment variables** at runtime
4. **Use GitHub Secrets** for sensitive repository data
5. **Document setup** in README or SECURITY.md

## Additional Resources

- [GitHub Secret Management](https://docs.github.com/en/actions/security-guides/encrypted-secrets)
- [Environment Variable Best Practices](https://12factor.net/config)
- [Azure Security Best Practices](https://docs.microsoft.com/en-us/azure/security/fundamentals/security-best-practices)
- [Repository Secret Scanning](https://docs.github.com/en/code-security/secret-scanning)

## Troubleshooting

### Scripts Not Loading `.env`

```bash
# Make sure .env file exists in the script directory
ls -la .env

# Verify environment variables are set
echo $MOCK_SUBSCRIPTIONS_JSON

# If not set, manually load it (for testing)
export $(cat .env | grep -v '^#' | xargs)
```

### "Module not found" errors

Make sure you're running scripts from the correct directory:

```bash
# ✅ Correct
cd sub-vending/src/create-subs
python create_mca_subscription.py

# ❌ Incorrect
cd /
python sub-vending/src/create-subs/create_mca_subscription.py
```

### GitHub Actions: Secret not accessible

1. Verify secret name matches: `MOCK_SUBSCRIPTIONS_JSON`
2. Check secret value is valid JSON
3. Ensure workflow references secret correctly:
   ```yaml
   env:
     MOCK_SUBSCRIPTIONS_JSON: ${{ secrets.MOCK_SUBSCRIPTIONS_JSON }}
   ```

## Questions?

For security concerns or questions about managing sensitive data, refer to the main repository [SECURITY.md](../../../SECURITY.md) or open an issue.
