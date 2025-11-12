#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Quick start script for Sub-Vending App local development

.DESCRIPTION
    This script sets up and starts the Sub-Vending Application in local development mode.
    It checks prerequisites, creates .env files from templates if needed, and starts both
    frontend and backend servers.

.PARAMETER SetupOnly
    Only setup .env files without starting servers

.PARAMETER SkipBrowser
    Don't automatically open browser

.EXAMPLE
    .\Start-LocalDev.ps1
    
.EXAMPLE
    .\Start-LocalDev.ps1 -SetupOnly
    
.NOTES
    Author: GitHub Copilot
    Date: 2025-11-11
    Version: 1.0
#>

[CmdletBinding()]
param(
    [switch]$SetupOnly,
    [switch]$SkipBrowser
)

$ErrorActionPreference = "Stop"

# Colors for output
function Write-Success { param($Message) Write-Host "✅ $Message" -ForegroundColor Green }
function Write-Info { param($Message) Write-Host "ℹ️  $Message" -ForegroundColor Cyan }
function Write-Warning { param($Message) Write-Host "⚠️  $Message" -ForegroundColor Yellow }
function Write-Error { param($Message) Write-Host "❌ $Message" -ForegroundColor Red }

Write-Host ""
Write-Host "╔══════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║  Sub-Vending App - Local Development Quick Start            ║" -ForegroundColor Cyan
Write-Host "╚══════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# Check prerequisites
Write-Info "Checking prerequisites..."

# Check Node.js
try {
    $nodeVersion = node --version
    Write-Success "Node.js installed: $nodeVersion"
} catch {
    Write-Error "Node.js not found. Please install Node.js 18.x or later from https://nodejs.org/"
    exit 1
}

# Check npm
try {
    $npmVersion = npm --version
    Write-Success "npm installed: v$npmVersion"
} catch {
    Write-Error "npm not found. Please reinstall Node.js"
    exit 1
}

# Navigate to sub-vending-app directory
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$appDir = Join-Path $scriptDir "."
Set-Location $appDir

Write-Success "Working directory: $appDir"
Write-Host ""

# Setup .env file
Write-Info "Checking .env configuration..."

if (-not (Test-Path ".env")) {
    Write-Warning ".env file not found"
    
    if (Test-Path ".env.example") {
        Write-Info "Creating .env from .env.example..."
        Copy-Item ".env.example" ".env"
        Write-Success ".env file created"
        Write-Warning "⚠️  IMPORTANT: Edit .env and add your database password!"
        Write-Warning "    Required: DB_PASSWORD=your-password-here"
        Write-Host ""
        
        if ($SetupOnly) {
            Write-Info "Setup complete. Edit .env before running the app."
            Write-Info "Then run: npm run start:quick"
            exit 0
        }
        
        Write-Host "Press any key to continue after editing .env, or Ctrl+C to exit..."
        $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    } else {
        Write-Error ".env.example not found. Cannot create .env file."
        exit 1
    }
} else {
    Write-Success ".env file exists"
}

# Check if password is configured
$envContent = Get-Content ".env" -Raw
if ($envContent -match "DB_PASSWORD=your-secure-password-here" -or $envContent -notmatch "DB_PASSWORD=.+") {
    Write-Warning "⚠️  Database password not configured in .env"
    Write-Warning "    Please edit .env and set DB_PASSWORD"
    Write-Host ""
    
    if ($SetupOnly) {
        exit 0
    }
    
    $continue = Read-Host "Continue anyway? (database will not work) [y/N]"
    if ($continue -ne "y") {
        Write-Info "Exiting. Please configure .env first."
        exit 0
    }
}

Write-Host ""

# Install dependencies if needed
if (-not (Test-Path "node_modules")) {
    Write-Info "Installing dependencies..."
    npm install
    Write-Success "Dependencies installed"
} else {
    Write-Success "Dependencies already installed"
}

if (-not (Test-Path "api/node_modules")) {
    Write-Info "Installing backend dependencies..."
    Set-Location "api"
    npm install
    Set-Location ".."
    Write-Success "Backend dependencies installed"
} else {
    Write-Success "Backend dependencies already installed"
}

Write-Host ""

if ($SetupOnly) {
    Write-Success "Setup complete!"
    Write-Info "To start the app, run: npm run start:quick"
    exit 0
}

# Start the application
Write-Info "Starting Sub-Vending App..."
Write-Info "Frontend will be available at: http://localhost:5173"
Write-Info "Backend API will be available at: http://localhost:3001"
Write-Host ""
Write-Info "Press Ctrl+C to stop the servers"
Write-Host ""

# Open browser after a delay
if (-not $SkipBrowser) {
    Start-Job -ScriptBlock {
        Start-Sleep -Seconds 5
        Start-Process "http://localhost:5173"
    } | Out-Null
}

# Start both servers
try {
    npm run start:quick
} catch {
    Write-Error "Failed to start application: $_"
    exit 1
}
