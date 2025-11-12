/**
 * Azure Key Vault Configuration Module
 * 
 * This module handles secure retrieval of secrets from Azure Key Vault
 * for production environments. Implements caching and error handling
 * following the landing-zone-accelerator.prompt.md security practices.
 * 
 * Usage:
 *   const { initializeSecretsFromKeyVault, getSecretFromKeyVault } = require('./keyVault');
 *   const secrets = await initializeSecretsFromKeyVault();
 */

const { DefaultAzureCredential } = require("@azure/identity");
const { SecretClient } = require("@azure/keyvault-secrets");

// In-memory cache for secrets with TTL
let cachedSecrets = {};
const SECRET_CACHE_TTL = 3600000; // 1 hour in milliseconds
let cacheExpiration = {};

/**
 * Validates that Key Vault environment variables are configured
 */
function validateKeyVaultConfig() {
  const keyVaultName = process.env.AZURE_KEY_VAULT_NAME || process.env.KEY_VAULT_NAME;
  
  if (!keyVaultName) {
    throw new Error(
      "❌ AZURE_KEY_VAULT_NAME environment variable is not set. " +
      "Set USE_KEY_VAULT=true and AZURE_KEY_VAULT_NAME=your-vault-name to enable Key Vault."
    );
  }

  return keyVaultName;
}

/**
 * Retrieves a single secret from Azure Key Vault
 * Implements caching to reduce API calls
 * 
 * @param {string} secretName - Name of the secret to retrieve
 * @returns {Promise<string>} - Secret value
 * @throws {Error} - If secret retrieval fails
 */
async function getSecretFromKeyVault(secretName) {
  try {
    // Check if secret is in cache and not expired
    if (cachedSecrets[secretName] && cacheExpiration[secretName] > Date.now()) {
      console.log(`✅ Retrieved ${secretName} from cache`);
      return cachedSecrets[secretName];
    }

    // If cache expired, remove it
    if (cachedSecrets[secretName]) {
      delete cachedSecrets[secretName];
      delete cacheExpiration[secretName];
    }

    const keyVaultName = validateKeyVaultConfig();
    const keyVaultUrl = `https://${keyVaultName}.vault.azure.net/`;

    console.log(`🔐 Retrieving ${secretName} from Azure Key Vault...`);

    // Authenticate using DefaultAzureCredential (Managed Identity in production)
    const credential = new DefaultAzureCredential();
    const client = new SecretClient(keyVaultUrl, credential);

    // Retrieve secret
    const secret = await client.getSecret(secretName);
    
    // Cache the secret
    cachedSecrets[secretName] = secret.value;
    cacheExpiration[secretName] = Date.now() + SECRET_CACHE_TTL;
    
    console.log(`✅ Successfully retrieved ${secretName} from Key Vault`);
    return secret.value;

  } catch (error) {
    console.error(`❌ Failed to retrieve secret ${secretName}:`, error.message);
    
    if (error.message.includes("not found")) {
      throw new Error(
        `❌ Secret "${secretName}" not found in Key Vault. ` +
        `Please create it using: az keyvault secret set --vault-name YOUR_VAULT --name ${secretName} --value YOUR_VALUE`
      );
    }
    
    if (error.message.includes("unauthorized")) {
      throw new Error(
        `❌ Unauthorized to access Key Vault. Ensure the application has "Key Vault Secrets User" role assigned.`
      );
    }

    throw error;
  }
}

/**
 * Initializes all required secrets from Key Vault
 * Call this once during application startup
 * 
 * @returns {Promise<Object>} - Object containing all secrets
 * @throws {Error} - If any required secret cannot be retrieved
 */
async function initializeSecretsFromKeyVault() {
  try {
    console.log("\n🔐 Initializing secrets from Azure Key Vault...\n");

    const requiredSecrets = [
      "db-server",
      "db-database",
      "db-user",
      "db-password",
      "azure-subscription-id",
      "azure-tenant-id",
      "azure-client-id"
    ];

    const secrets = {};

    // Retrieve all required secrets
    for (const secretName of requiredSecrets) {
      try {
        secrets[secretName.replace(/-/g, "_")] = await getSecretFromKeyVault(secretName);
      } catch (error) {
        console.warn(`⚠️  Optional secret not found: ${secretName}`);
        // Continue even if optional secrets fail
        if (secretName.startsWith("db-")) {
          throw error; // Database secrets are required
        }
      }
    }

    console.log("\n✅ All secrets initialized successfully\n");
    return secrets;

  } catch (error) {
    console.error("\n❌ Failed to initialize secrets from Key Vault:", error.message);
    console.error("\n📋 Troubleshooting steps:");
    console.error("   1. Verify Key Vault exists: az keyvault show --name YOUR_VAULT");
    console.error("   2. Check managed identity permissions: az role assignment list --assignee-principal-id YOUR_PRINCIPAL_ID");
    console.error("   3. List vault secrets: az keyvault secret list --vault-name YOUR_VAULT");
    throw error;
  }
}

/**
 * Clears the secret cache
 * Useful for testing or forcing secret refresh
 */
function clearCache() {
  cachedSecrets = {};
  cacheExpiration = {};
  console.log("✅ Secret cache cleared");
}

/**
 * Gets cache statistics for monitoring
 * 
 * @returns {Object} - Cache statistics
 */
function getCacheStats() {
  return {
    cachedSecretCount: Object.keys(cachedSecrets).length,
    secrets: Object.keys(cachedSecrets).map(key => ({
      name: key,
      cached: true,
      expiresAt: new Date(cacheExpiration[key])
    }))
  };
}

module.exports = {
  getSecretFromKeyVault,
  initializeSecretsFromKeyVault,
  clearCache,
  getCacheStats,
  validateKeyVaultConfig
};
