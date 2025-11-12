# Quick Reference: Workflow Failure Fix




## What Was Wrong?


The workflow failed **before any jobs could run** because of an invalid GitHub Actions expression on line 410:




```yaml
if: failure() && secrets.EMAIL_SERVER != ''  # ❌ WRONG


```



## Why Did It Fail?


GitHub Actions **does not allow** the `secrets` context in step-level `if` conditions. This caused the workflow to fail during validation, before any jobs could execute.




## What Was Changed?


**Line 410 - Before:**


```yaml
if: failure() && secrets.EMAIL_SERVER != ''


```

**Line 410 - After:**


```yaml
if: failure()
env:
  EMAIL_SERVER: ${{ secrets.EMAIL_SERVER }}


```



## Why Does This Work?




1. The step already has `continue-on-error: true`


2. If EMAIL_SERVER secret is not set, the email action fails gracefully


3. The workflow continues regardless of whether the email is sent




## How to Verify?




```bash


# Install actionlint

wget <https://github.com/rhysd/actionlint/releases/latest/download/actionlint_linux_amd64.tar.gz>
tar -xzf actionlint_linux_amd64.tar.gz



# Validate workflow

./actionlint .github/workflows/build-deploy.yml


```

Expected output: No critical errors (only minor shellcheck warnings are OK)



## How to Prevent This?




1. **Always validate workflows** with actionlint before committing


2. **Remember**: Secrets can only be used in:

   - `with:` parameters

   - `env:` definitions

   - `run:` scripts

   
   But **NOT** in `if:` conditions!




3. **Use this pattern instead**:

   ```yaml
   # Check in a separate step

   - name: Check if secret exists

     id: check
     env:
       MY_SECRET: ${{ secrets.MY_SECRET }}
     run: echo "has_secret=${{ env.MY_SECRET != '' }}" >> $GITHUB_OUTPUT
   
   # Use the output in if condition

   - name: Use secret

     if: steps.check.outputs.has_secret == 'true'
     run: echo "Secret exists"
   ```



## Result


✅ Workflow now executes successfully  
✅ All jobs run as expected  
✅ Email notifications work (or fail gracefully)  
✅ Build and deployment proceed normally  



## More Details


See `SECRETS_CONTEXT_FIX.md` for comprehensive documentation.
