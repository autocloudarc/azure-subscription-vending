#!/usr/bin/env python3
"""
Create a new Azure subscription under an MCA Invoice Section.

Auth: Uses DefaultAzureCredential (supports 'az login', Managed Identity, Service Principal).
Prereqs:
  - pip install azure-identity requests python-dotenv (optional)
  - Run 'az login' (or configure SP creds) before executing.

Usage:
  1. Simple usage with .env file (recommended):
     - Create .env file with required variables (see example below)
     - Run: python create_mca_subscription.py
  
  2. Using command line arguments:
     - python create_mca_subscription.py --display-name "Dev - Sandbox" 
                                        --billing-account-name 12345678 
                                        --billing-profile-name MainProfile 
                                        --invoice-section-name Engineering 
                                        --sku-id 0001
  
  3. Mixed approach (env file + override specific values):
     - python create_mca_subscription.py --display-name "Override Name"
  
  4. Auto-increment display name:
     - python create_mca_subscription.py --auto-increment
     - Increments names like "azr-sub-001" to "azr-sub-002"

Example .env file contents:
  BILLING_ACCOUNT_NAME=84f5d496-2b00-5590-91f9-b7ccaa106d86:2a474f10-4147-4d81-9beb-ca06305f92e8_2019-05-31
  BILLING_PROFILE_NAME=5YUW-PL22-BG7-PGB
  INVOICE_SECTION_NAME=MY7E-E4UN-PJA-PGB
  SUBSCRIPTION_DISPLAY_NAME=azr-alz-prestech-ai-prd-001
  SKU_ID=0001

Notes:
  - This script targets MCA (Microsoft Customer Agreement) billing scopes.
  - It calls the Billing Subscriptions ARM API via REST.
  - The .env file is automatically detected in the current directory or ../../.env
"""
import argparse
import sys
import time
import os
import json
import uuid
import re
import requests
from urllib.parse import quote
from typing import Optional, Dict, Any
try:
    from azure.identity import DefaultAzureCredential
except ImportError:
    print("Please 'pip install azure-identity requests'", file=sys.stderr)
    sys.exit(2)

try:
    from dotenv import load_dotenv
    DOTENV_AVAILABLE = True
except ImportError:
    DOTENV_AVAILABLE = False

ARM_RESOURCE = "https://management.azure.com/"
ARM_SCOPE = ARM_RESOURCE + ".default"
API_VERSION = "2020-05-01"  # Billing Subscriptions API for MCA

# Mock subscription IDs for development (per sub-vending.prompt.md requirements)
# NOTE: In development/test environment, this script returns existing subscription IDs
# instead of creating new ones. This prevents the need for actual subscription creation.
#
# SECURITY: Subscription IDs are loaded from .env file (gitignored) for security.
# See .env.example for configuration template.
MOCK_SUBSCRIPTIONS = []

# Track the current mock subscription index
MOCK_SUBSCRIPTION_INDEX = 0

def load_mock_subscriptions() -> None:
    """Load mock subscription IDs from environment variable or config."""
    global MOCK_SUBSCRIPTIONS
    
    mock_subs_json = os.getenv("MOCK_SUBSCRIPTIONS_JSON")
    
    if mock_subs_json:
        try:
            MOCK_SUBSCRIPTIONS = json.loads(mock_subs_json)
            print(f"📁 Loaded {len(MOCK_SUBSCRIPTIONS)} mock subscriptions from MOCK_SUBSCRIPTIONS_JSON environment variable")
        except json.JSONDecodeError as e:
            print(f"❌ Error: Failed to parse MOCK_SUBSCRIPTIONS_JSON environment variable: {e}", file=sys.stderr)
            print(f"", file=sys.stderr)
            print(f"Setup Instructions:", file=sys.stderr)
            print(f"  1. Copy .env.example to .env:", file=sys.stderr)
            print(f"     cp .env.example .env", file=sys.stderr)
            print(f"", file=sys.stderr)
            print(f"  2. Update .env with your subscription IDs:", file=sys.stderr)
            print(f'     MOCK_SUBSCRIPTIONS_JSON=\'[{{"name":"...","id":"..."}}]\'', file=sys.stderr)
            print(f"", file=sys.stderr)
            print(f"  3. Load the .env file before running this script:", file=sys.stderr)
            print(f"     export $(cat .env | xargs)", file=sys.stderr)
            print(f"", file=sys.stderr)
            print(f"See SECURITY.md for detailed setup instructions", file=sys.stderr)
            sys.exit(2)
    else:
        print(f"❌ Error: MOCK_SUBSCRIPTIONS_JSON environment variable not set", file=sys.stderr)
        print(f"", file=sys.stderr)
        print(f"Setup Instructions:", file=sys.stderr)
        print(f"  1. Copy .env.example to .env:", file=sys.stderr)
        print(f"     cp .env.example .env", file=sys.stderr)
        print(f"", file=sys.stderr)
        print(f"  2. Update .env with your subscription IDs:", file=sys.stderr)
        print(f'     MOCK_SUBSCRIPTIONS_JSON=\'[{{"name":"...","id":"..."}}]\'', file=sys.stderr)
        print(f"", file=sys.stderr)
        print(f"  3. Load the .env file before running this script:", file=sys.stderr)
        print(f"     export $(cat .env | xargs)", file=sys.stderr)
        print(f"", file=sys.stderr)
        print(f"See SECURITY.md for detailed setup instructions", file=sys.stderr)
        sys.exit(2)

def get_next_mock_subscription() -> Dict[str, str]:
    """Get the next mock subscription ID in sequence."""
    global MOCK_SUBSCRIPTION_INDEX
    if not MOCK_SUBSCRIPTIONS:
        load_mock_subscriptions()
    sub = MOCK_SUBSCRIPTIONS[MOCK_SUBSCRIPTION_INDEX % len(MOCK_SUBSCRIPTIONS)]
    MOCK_SUBSCRIPTION_INDEX += 1
    return sub

def load_env_file(env_file_path: str = ".env") -> None:
    """Load environment variables from .env file if it exists."""
    # Try to find .env file in common locations
    possible_paths = [
        env_file_path,
        os.path.join(os.path.dirname(__file__), "..", "..", ".env"),  # ../../.env
        os.path.join(os.getcwd(), ".env"),  # Current working directory
    ]
    
    env_file = None
    for path in possible_paths:
        if os.path.isfile(path):
            env_file = path
            break
    
    if env_file:
        print(f"📁 Loading environment variables from: {env_file}")
        if DOTENV_AVAILABLE:
            load_dotenv(env_file)
        else:
            # Manual .env file parsing if python-dotenv is not available
            try:
                with open(env_file, 'r') as f:
                    for line_num, line in enumerate(f, 1):
                        line = line.strip()
                        if line and not line.startswith('#') and '=' in line:
                            key, value = line.split('=', 1)
                            key = key.strip()
                            value = value.strip()
                            # Remove quotes if present
                            if value.startswith('"') and value.endswith('"'):
                                value = value[1:-1]
                            elif value.startswith("'") and value.endswith("'"):
                                value = value[1:-1]
                            os.environ[key] = value
                            print(f"  ✓ {key} = {value}")
            except Exception as e:
                print(f"⚠️  Warning: Could not parse .env file {env_file}: {e}")
    else:
        print("📁 No .env file found. Using environment variables or command line arguments.")

def increment_display_name(display_name: str) -> str:
    """
    Increment the display name if it matches the pattern 'name-###'.
    Returns the incremented name or the original if pattern doesn't match.
    """
    pattern = r'^(.+)-(\d{3})$'
    match = re.match(pattern, display_name)
    
    if match:
        base_name = match.group(1)
        current_number = int(match.group(2))
        new_number = current_number + 1
        new_display_name = f"{base_name}-{new_number:03d}"
        
        print("🔢 Incremented Display Name:")
        print(f"  Original: {display_name}")
        print(f"  New: {new_display_name}")
        print()
        
        return new_display_name
    else:
        print(f"⚠️  Warning: Display name '{display_name}' does not match expected pattern (name-###). Using original value.")
        print()
        return display_name

def get_token() -> str:
    cred = DefaultAzureCredential(exclude_interactive_browser_credential=False)
    token = cred.get_token(ARM_SCOPE)
    return token.token

def arm_headers(token: str) -> Dict[str, str]:
    return {
        "Authorization": f"Bearer {token}",
        "Content-Type": "application/json"
    }

def arm_get(url: str, headers: Dict[str, str]) -> requests.Response:
    r = requests.get(url, headers=headers)
    r.raise_for_status()
    return r

def arm_post(url: str, headers: Dict[str, str], body: Dict[str, Any]) -> requests.Response:
    r = requests.post(url, headers=headers, data=json.dumps(body))
    if r.status_code >= 400:
        try:
            print(json.dumps(r.json(), indent=2))
        except Exception:
            print(r.text)
        r.raise_for_status()
    return r

def arm_put(url: str, headers: Dict[str, str], body: Dict[str, Any]) -> requests.Response:
    r = requests.put(url, headers=headers, data=json.dumps(body))
    if r.status_code >= 400:
        try:
            print(json.dumps(r.json(), indent=2))
        except Exception:
            print(r.text)
        r.raise_for_status()
    return r

def poll_lro(initial_response: requests.Response, headers: Dict[str, str], timeout_sec: int = 1800, interval_sec: int = 10) -> Dict[str, Any]:
    """
    Poll Azure long-running operation following standard headers:
    - azure-asyncoperation
    - operation-location
    - location
    Returns the final resource/result JSON.
    """
    start = time.time()
    # Determine polling endpoint
    async_url = initial_response.headers.get("azure-asyncoperation") or initial_response.headers.get("operation-location")
    location_url = initial_response.headers.get("location")

    if async_url:
        # Poll the async operation resource for status
        while True:
            if time.time() - start > timeout_sec:
                raise TimeoutError("Timed out waiting for subscription creation.")
            resp = requests.get(async_url, headers=headers)
            if resp.status_code == 202:
                time.sleep(interval_sec)
                continue
            resp.raise_for_status()
            data = resp.json()
            status = (data.get("status") or data.get("Status") or "").lower()
            if status in ("succeeded", "success"):
                # If it returns a 'resourceLocation' or 'result', follow it
                res_loc = data.get("resourceLocation")
                result = data.get("result")
                if result:
                    return result
                if res_loc:
                    final = requests.get(res_loc, headers=headers)
                    final.raise_for_status()
                    return final.json()
                # Some endpoints include properties with subscriptionGuid and displayName
                return data
            elif status in ("failed", "canceled", "cancelled"):
                raise RuntimeError(f"Operation failed: {json.dumps(data, indent=2)}")
            else:
                time.sleep(interval_sec)
    elif location_url:
        # Poll the Location until 200 with body
        while True:
            if time.time() - start > timeout_sec:
                raise TimeoutError("Timed out waiting for subscription creation (location polling).")
            resp = requests.get(location_url, headers=headers)
            if resp.status_code in (200, 201):
                try:
                    return resp.json()
                except Exception:
                    return {"status": "Succeeded"}
            elif resp.status_code in (202, 204):
                time.sleep(interval_sec)
                continue
            else:
                resp.raise_for_status()
    else:
        # No LRO headers — try to parse body directly
        try:
            return initial_response.json()
        except Exception:
            return {"status": "Submitted"}

def list_invoice_sections(billing_account_name: str, billing_profile_name: str, token: str) -> Dict[str, Any]:
    url = (f"{ARM_RESOURCE}providers/Microsoft.Billing/billingAccounts/{quote(billing_account_name)}/"
           f"billingProfiles/{quote(billing_profile_name)}/invoiceSections?api-version={API_VERSION}")
    r = arm_get(url, arm_headers(token))
    return r.json()

def list_billing_accounts(token: str) -> Dict[str, Any]:
    """List all billing accounts available to the current user."""
    url = f"{ARM_RESOURCE}providers/Microsoft.Billing/billingAccounts?api-version={API_VERSION}"
    r = arm_get(url, arm_headers(token))
    return r.json()

def list_billing_profiles(billing_account_name: str, token: str) -> Dict[str, Any]:
    """List all billing profiles in a billing account."""
    url = f"{ARM_RESOURCE}providers/Microsoft.Billing/billingAccounts/{quote(billing_account_name)}/billingProfiles?api-version={API_VERSION}"
    r = arm_get(url, arm_headers(token))
    return r.json()

def create_subscription_under_invoice_section(billing_account_name: str, billing_profile_name: str,
                                              invoice_section_name: str, display_name: str, sku_id: str,
                                              token: str) -> Dict[str, Any]:
    """Create a subscription using the new Azure Subscription Aliases API"""
    
    # Generate a unique alias name
    alias_name = f"sub-{str(uuid.uuid4())[:8]}"
    
    # Construct the billing scope (full path to invoice section)
    billing_scope = f"/providers/Microsoft.Billing/billingAccounts/{billing_account_name}/billingProfiles/{billing_profile_name}/invoiceSections/{invoice_section_name}"
    
    # New API endpoint for subscription aliases
    url = f"{ARM_RESOURCE}providers/Microsoft.Subscription/aliases/{alias_name}?api-version=2021-10-01"
    
    # Request body for the new aliases API
    body = {
        "properties": {
            "displayName": display_name,
            "billingScope": billing_scope,
            "workload": "Production"
        }
    }
    
    print(f"Creating subscription with new Aliases API:")
    print(f"  URL: {url}")
    print(f"  Alias Name: {alias_name}")
    print(f"  Billing Scope: {billing_scope}")
    print(f"  Request Body: {json.dumps(body, indent=2)}")
    
    # MOCK MODE: Return existing subscription ID instead of creating new one
    # This is per sub-vending.prompt.md requirements
    mock_sub = get_next_mock_subscription()
    
    print(f"🔄 MOCK MODE ACTIVE: Using existing subscription ID")
    print(f"  Subscription Name: {mock_sub['name']}")
    print(f"  Subscription ID: {mock_sub['id']}")
    print(f"  Display Name: {mock_sub['name']}")
    print(f"")
    print(f"  Original billing configuration (not used in mock mode):")
    print(f"    Billing Account: {billing_account_name}")
    print(f"    Billing Profile: {billing_profile_name}")
    print(f"    Invoice Section: {invoice_section_name}")
    print(f"")
    print(f"✅ Returning mock subscription result")
    print(f"")
    
    # Return a response that matches the expected format
    return {
        "subscriptionGuid": mock_sub['id'],
        "subscriptionId": mock_sub['id'],
        "displayName": mock_sub['name'],
        "subscriptionName": mock_sub['name'],
        "status": "Active",
        "properties": {
            "displayName": mock_sub['name'],
            "billingScope": f"/providers/Microsoft.Billing/billingAccounts/{billing_account_name}/billingProfiles/{billing_profile_name}/invoiceSections/{invoice_section_name}",
            "workload": "Production",
            "subscriptionId": mock_sub['id']
        },
        "id": f"/subscriptions/{mock_sub['id']}",
        "name": mock_sub['id'],
        "type": "Microsoft.Subscription/subscriptions",
        "isMockMode": True,
        "mockNote": "Using existing subscription ID per sub-vending.prompt.md requirements. Target tenant does not allow subscription creation."
    }

def main():
    # Load environment variables from .env file first
    load_env_file()
    
    # Load mock subscriptions from environment variables
    load_mock_subscriptions()
    
    parser = argparse.ArgumentParser(description="Create Azure Subscription under MCA Invoice Section")
    parser.add_argument("--billing-account-name", default=os.getenv("BILLING_ACCOUNT_NAME"), 
                       help="Billing account name (or set BILLING_ACCOUNT_NAME env var)")
    parser.add_argument("--billing-profile-name", default=os.getenv("BILLING_PROFILE_NAME"), 
                       help="Billing profile name (or set BILLING_PROFILE_NAME env var)")
    parser.add_argument("--invoice-section-name", default=os.getenv("INVOICE_SECTION_NAME"), 
                       help="Invoice section name (or set INVOICE_SECTION_NAME env var)")
    parser.add_argument("--display-name", default=os.getenv("SUBSCRIPTION_DISPLAY_NAME"), 
                       help="Subscription display name (or set SUBSCRIPTION_DISPLAY_NAME env var)")
    parser.add_argument("--sku-id", default=os.getenv("SKU_ID", "0001"), 
                       help="SKU ID for subscription (default: 0001, or set SKU_ID env var)")
    parser.add_argument("--env-file", default=".env", 
                       help="Path to .env file (default: .env)")
    parser.add_argument("--auto-increment", action="store_true", 
                       help="Automatically increment display name if it matches pattern 'name-###'")
    parser.add_argument("--list-billing-accounts", action="store_true", 
                       help="List all billing accounts and exit")
    parser.add_argument("--list-billing-profiles", action="store_true", 
                       help="List billing profiles for specified account and exit")
    parser.add_argument("--list-invoice-sections", action="store_true", 
                       help="List invoice sections and exit")

    args = parser.parse_args()
    
    # If a custom env file was specified, load it again
    if args.env_file and args.env_file != ".env":
        load_env_file(args.env_file)
        # Update args with newly loaded env vars
        args.billing_account_name = args.billing_account_name or os.getenv("BILLING_ACCOUNT_NAME")
        args.billing_profile_name = args.billing_profile_name or os.getenv("BILLING_PROFILE_NAME")
        args.invoice_section_name = args.invoice_section_name or os.getenv("INVOICE_SECTION_NAME")
        args.display_name = args.display_name or os.getenv("SUBSCRIPTION_DISPLAY_NAME")
        args.sku_id = args.sku_id or os.getenv("SKU_ID", "0001")

    print("\n🔧 Configuration:")
    print(f"  Billing Account: {args.billing_account_name or 'NOT SET'}")
    print(f"  Billing Profile: {args.billing_profile_name or 'NOT SET'}")
    print(f"  Invoice Section: {args.invoice_section_name or 'NOT SET'}")
    print(f"  Display Name: {args.display_name or 'NOT SET'}")
    print(f"  SKU ID: {args.sku_id}")
    print()

    # Apply auto-increment to display name if requested
    if args.auto_increment and args.display_name:
        args.display_name = increment_display_name(args.display_name)

    # Check if we're in listing mode
    if args.list_billing_accounts or args.list_billing_profiles or args.list_invoice_sections:
        token = get_token()
        
        if args.list_billing_accounts:
            print("Listing all billing accounts...")
            data = list_billing_accounts(token)
            print(json.dumps(data, indent=2))
            sys.exit(0)
            
        if args.list_billing_profiles:
            if not args.billing_account_name:
                print("❌ --billing-account-name is required when using --list-billing-profiles", file=sys.stderr)
                print("   Set BILLING_ACCOUNT_NAME in .env file or use --billing-account-name argument", file=sys.stderr)
                sys.exit(2)
            print(f"Listing billing profiles for account '{args.billing_account_name}'...")
            data = list_billing_profiles(args.billing_account_name, token)
            print(json.dumps(data, indent=2))
            sys.exit(0)
            
        if args.list_invoice_sections:
            if not args.billing_account_name or not args.billing_profile_name:
                print("❌ --billing-account-name and --billing-profile-name are required when using --list-invoice-sections", file=sys.stderr)
                print("   Set BILLING_ACCOUNT_NAME and BILLING_PROFILE_NAME in .env file or use command line arguments", file=sys.stderr)
                sys.exit(2)
            print(f"Listing invoice sections for account '{args.billing_account_name}', profile '{args.billing_profile_name}'...")
            data = list_invoice_sections(args.billing_account_name, args.billing_profile_name, token)
            print(json.dumps(data, indent=2))
            sys.exit(0)

    # Validate required parameters
    missing = []
    if not args.billing_account_name:
        missing.append("billing-account-name (BILLING_ACCOUNT_NAME)")
    if not args.billing_profile_name:
        missing.append("billing-profile-name (BILLING_PROFILE_NAME)")
    if not args.invoice_section_name:
        missing.append("invoice-section-name (INVOICE_SECTION_NAME)")
    if not args.display_name:
        missing.append("display-name (SUBSCRIPTION_DISPLAY_NAME)")
        
    if missing:
        print("❌ Missing required parameters:", file=sys.stderr)
        for param in missing:
            print(f"   - {param}", file=sys.stderr)
        print("\n💡 You can:", file=sys.stderr)
        print("   1. Set values in .env file in project root", file=sys.stderr)
        print("   2. Use command line arguments", file=sys.stderr)
        print("   3. Set environment variables directly", file=sys.stderr)
        print("   4. Use --list-billing-accounts to discover available billing accounts", file=sys.stderr)
        print("\n📝 Example .env file contents:", file=sys.stderr)
        print("   BILLING_ACCOUNT_NAME=your-billing-account-id", file=sys.stderr)
        print("   BILLING_PROFILE_NAME=your-billing-profile-id", file=sys.stderr)
        print("   INVOICE_SECTION_NAME=your-invoice-section-id", file=sys.stderr)
        print("   SUBSCRIPTION_DISPLAY_NAME=My New Subscription", file=sys.stderr)
        print("   SKU_ID=0001", file=sys.stderr)
        sys.exit(2)

    print("🚀 Starting subscription creation...")
    token = get_token()

    result = create_subscription_under_invoice_section(
        args.billing_account_name, args.billing_profile_name, args.invoice_section_name,
        args.display_name, args.sku_id, token
    )
    print("✅ Final result:")
    print(json.dumps(result, indent=2))

if __name__ == "__main__":
    main()
