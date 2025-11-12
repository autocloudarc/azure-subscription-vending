# Local Development Guide - Sub-Vending App

## Overview

This guide covers running the Sub-Vending Application entirely on your local machine, without deploying to Azure App Services. The application will use:

- **Local Node.js servers** for frontend (Vite) and backend (Express)
- **Azure SQL Database** for data persistence (existing resource)
- **Local .env file** for database credentials (no Key Vault required)
- **Mock subscriptions** for testing subscription creation workflows

## Prerequisites

- **Node.js 18.x or later** - [Download here](https://nodejs.org/)
- **Git** - [Download here](https://git-scm.com/)
- **Azure CLI** (optional) - [Download here](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli)
- **Database access** to `svr-ghc-01.database.windows.net` (existing Azure SQL)

## Quick Start

### 1. Clone and Install

```powershell
# Navigate to sub-vending-app directory
cd "c:\onedrive-prsn\OneDrive\02.00.00.GENERAL\repos\git\azure-landing-zones-orchestrator\sub-vending-app"

# Install dependencies
npm install

# Install backend dependencies
cd api
npm install
cd ..
```

### 2. Configure Environment Variables

Create `.env` file in `sub-vending-app/` directory:

```env
# Database Configuration (Azure SQL)
DB_SERVER=svr-ghc-01.database.windows.net
DB_DATABASE=vending
DB_USER=sqladmin
DB_PASSWORD=your-database-password-here
AZURE_SQL_PORT=1433
AZURE_SQL_ENCRYPT=true
AZURE_SQL_TRUST_SERVER_CERTIFICATE=false

# Local Development Mode (NO Key Vault)
USE_KEY_VAULT=false
NODE_ENV=development

# Server Configuration
PORT=3001
VITE_API_URL=http://localhost:3001
```

**Security Note:** The `.env` file is gitignored and will never be committed.

### 3. Start the Application

**Option A: Quick Start (Both Services)**
```powershell
npm run start:quick
```

**Option B: Development Mode (Separate Terminals)**

Terminal 1 - Backend:
```powershell
npm run api
```

Terminal 2 - Frontend:
```powershell
npm run dev
```

### 4. Access the Application

- **Frontend:** http://localhost:5173
- **Backend API:** http://localhost:3001
- **API Test:** http://localhost:3001/api/metadata

## Mock Subscription Configuration

The subscription creation scripts use mock subscriptions instead of creating new ones (per `sub-vending.prompt.md`).

### Setup Mock Subscriptions

Create `.env` file in `sub-vending/src/create-subs/` directory:

```env
# Mock Subscription IDs (from sub-vending.prompt.md)
MOCK_SUBSCRIPTIONS_JSON='[{"name":"azr-mge-dev-sub-07","id":"97faaaf2-cb3e-4a96-ae05-335a2fc0eacd"},{"name":"azr-mge-dev-sub-08","id":"22a22632-b98b-494f-b308-529888ddeb59"},{"name":"azr-mge-dev-sub-09","id":"02a2b49c-a3ac-4c67-ab5a-6a7d36a3511c"},{"name":"azr-mge-dev-sub-10","id":"7838ee5f-c27b-4062-a4c2-7fe08fb41a29"}]'

MOCK_SUBSCRIPTION_INDEX=0

# Billing Configuration (optional - not used in mock mode)
BILLING_ACCOUNT_NAME=84f5d496-2b00-5590-91f9-b7ccaa106d86:2a474f10-4147-4d81-9beb-ca06305f92e8_2019-05-31
BILLING_PROFILE_NAME=5YUW-PL22-BG7-PGB
INVOICE_SECTION_NAME=MY7E-E4UN-PJA-PGB
SUBSCRIPTION_DISPLAY_NAME=azr-alz-prestech-ai-prd-001
SKU_ID=0001
```

**Important:** Copy this `.env` to `sub-vending/.env` as well (scripts look for `../../.env`).

### Test Subscription Scripts

**PowerShell:**
```powershell
cd sub-vending\src\create-subs
.\Create-McaSubscription.ps1
```

**Python:**
```powershell
cd sub-vending\src\create-subs
pip install azure-identity requests python-dotenv
python create_mca_subscription.py
```

## Architecture - Local Development

```
┌─────────────────────────────────────────┐
│         Local Machine                   │
│                                         │
│  ┌─────────────┐      ┌──────────────┐ │
│  │   Frontend  │      │   Backend    │ │
│  │  (Vite)     │◄────►│  (Express)   │ │
│  │  Port: 5173 │      │  Port: 3001  │ │
│  └─────────────┘      └──────┬───────┘ │
│                              │         │
└──────────────────────────────┼─────────┘
                               │
                               │ HTTPS
                               ▼
                    ┌──────────────────┐
                    │   Azure SQL DB   │
                    │  svr-ghc-01      │
                    │  Database: vending│
                    └──────────────────┘
```

## Key Differences from Production

| Aspect | Production (Azure) | Local Development |
|--------|-------------------|-------------------|
| **Frontend Hosting** | Azure App Service | Vite dev server (port 5173) |
| **Backend Hosting** | Azure App Service | Express server (port 3001) |
| **Credentials** | Key Vault + Managed Identity | .env file |
| **Database** | Azure SQL Database | Azure SQL Database (same) |
| **Subscriptions** | Mock (same behavior) | Mock (same behavior) |
| **CI/CD** | GitHub Actions | Manual npm commands |

## Database Schema

The `vending` database should have the following table:

```sql
CREATE TABLE subscription_requests (
    id INT IDENTITY(1,1) PRIMARY KEY,
    requester_name NVARCHAR(100) NOT NULL,
    requester_email NVARCHAR(100) NOT NULL,
    requester_department NVARCHAR(100),
    subscription_name NVARCHAR(100) NOT NULL,
    business_unit NVARCHAR(50) NOT NULL,
    monthly_budget_estimate DECIMAL(10,2) NOT NULL,
    environment NVARCHAR(20) NOT NULL,
    region NVARCHAR(50) NOT NULL,
    product_line NVARCHAR(50) NOT NULL,
    request_reason NVARCHAR(500),
    notes NVARCHAR(MAX),
    status NVARCHAR(20) DEFAULT 'pending',
    hybrid_connectivity BIT DEFAULT 0,
    tag_owner NVARCHAR(100),
    tag_cost_center NVARCHAR(50),
    tag_environment NVARCHAR(20),
    tag_project_name NVARCHAR(100),
    tag_project_id NVARCHAR(50),
    tag_business_impact NVARCHAR(20),
    tag_data_sensitivity NVARCHAR(20),
    submission_date DATETIME2 DEFAULT GETUTCDATE(),
    created_date DATETIME2 DEFAULT GETUTCDATE(),
    last_updated DATETIME2 DEFAULT GETUTCDATE()
);
```

## Troubleshooting

### Database Connection Fails

**Symptom:** `ECONNREFUSED` or timeout errors

**Solutions:**
1. Check firewall rules on Azure SQL Server
2. Add your local IP to allowed IP addresses:
   ```powershell
   az sql server firewall-rule create \
     --resource-group rg-dta-tier-dev \
     --server svr-ghc-01 \
     --name "LocalDev" \
     --start-ip-address YOUR_IP \
     --end-ip-address YOUR_IP
   ```
3. Verify credentials in `.env` file
4. Test connection: `npm run api` (check console output)

### Port Already in Use

**Symptom:** `EADDRINUSE` error

**Solutions:**
1. Frontend (5173):
   ```powershell
   # Find process
   netstat -ano | findstr :5173
   # Kill process (use PID from above)
   taskkill /F /PID <PID>
   ```

2. Backend (3001):
   ```powershell
   # Find process
   netstat -ano | findstr :3001
   # Kill process
   taskkill /F /PID <PID>
   ```

### Mock Subscriptions Not Loading

**Symptom:** "MOCK_SUBSCRIPTIONS_JSON environment variable not set"

**Solutions:**
1. Verify `.env` exists in `sub-vending/src/create-subs/`
2. Verify `.env` exists in `sub-vending/` (scripts use `../../.env`)
3. Check JSON format - must be single-line, properly escaped
4. Test loading:
   ```powershell
   cd sub-vending\src\create-subs
   .\Create-McaSubscription.ps1 -DryRun
   ```

### npm install Fails

**Symptom:** Package installation errors

**Solutions:**
1. Clear npm cache: `npm cache clean --force`
2. Delete `node_modules` and `package-lock.json`
3. Reinstall: `npm install`
4. Check Node.js version: `node --version` (should be 18.x+)

## Development Workflow

### Making Changes

1. **Edit code** in your IDE
2. **Frontend auto-reloads** (Vite HMR)
3. **Backend requires restart** (Ctrl+C, then `npm run api`)

### Testing

```powershell
# Run tests (if configured)
npm test

# Lint code
npm run lint
```

### Database Operations

```powershell
# Connect to Azure SQL
sqlcmd -S svr-ghc-01.database.windows.net -d vending -U sqladmin -P <password>

# Or use Azure Data Studio / SSMS
```

## Security Best Practices

1. ✅ **Never commit `.env` files** (gitignored)
2. ✅ **Use strong database passwords** (20+ characters)
3. ✅ **Restrict database firewall** (only your IP)
4. ✅ **Keep dependencies updated** (`npm audit`, `npm update`)
5. ✅ **Use environment variables** (never hardcode credentials)

## Transitioning to Production

When ready to deploy to Azure again:

1. **Re-enable GitHub Actions:**
   ```powershell
   cd .github\workflows
   Move-Item build-deploy.yml.disabled build-deploy.yml
   ```

2. **Configure Key Vault:**
   - Create/verify `kv-subvending-001`
   - Add secrets: `db-server`, `db-database`, `db-user`, `db-password`
   - Configure Managed Identity

3. **Update App Service Configuration:**
   - Set `USE_KEY_VAULT=true`
   - Configure Workload Identity Federation

4. **Deploy:**
   ```powershell
   git push origin main
   ```

## Additional Resources

- [Sub-Vending Prompt Instructions](../.github/prompts/sub-vending.prompt.md)
- [Security Documentation](../sub-vending/src/create-subs/SECURITY.md)
- [Deployment Guide](./DEPLOYMENT.md) (for production)
- [Node.js Documentation](https://nodejs.org/docs/)
- [Vite Documentation](https://vitejs.dev/)

## Support

For issues or questions:
1. Check this guide's Troubleshooting section
2. Review error messages in terminal output
3. Check `SECURITY.md` for subscription script issues
4. Verify `.env` configuration matches templates
