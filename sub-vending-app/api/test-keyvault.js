/**
 * Azure Key Vault Integration Test
 * 
 * Tests connectivity to Azure Key Vault and secret retrieval.
 * Run this script to verify Key Vault configuration before starting the API server.
 * 
 * Usage:
 *   node api/test-keyvault.js
 */

require('dotenv').config();
const { initializeSecretsFromKeyVault, getSecretFromKeyVault, getCacheStats } = require('./config/keyVault');

async function testKeyVaultConnection() {
  console.log('\n╔════════════════════════════════════════════════════════════════╗');
  console.log('║       Azure Key Vault Integration Test                        ║');
  console.log('╚════════════════════════════════════════════════════════════════╝\n');

  // Check environment variables
  console.log('📋 Configuration Check:');
  console.log(`   USE_KEY_VAULT: ${process.env.USE_KEY_VAULT}`);
  console.log(`   AZURE_KEY_VAULT_NAME: ${process.env.AZURE_KEY_VAULT_NAME || 'NOT SET'}`);
  console.log(`   AZURE_TENANT_ID: ${process.env.AZURE_TENANT_ID ? '✅ SET' : '❌ NOT SET'}`);
  console.log(`   AZURE_CLIENT_ID: ${process.env.AZURE_CLIENT_ID ? '✅ SET' : '❌ NOT SET'}`);
  console.log(`   AZURE_SUBSCRIPTION_ID: ${process.env.AZURE_SUBSCRIPTION_ID ? '✅ SET' : '❌ NOT SET'}`);

  if (process.env.USE_KEY_VAULT !== 'true') {
    console.log('\n⚠️  USE_KEY_VAULT is not set to "true"');
    console.log('   Key Vault integration is disabled. Set USE_KEY_VAULT=true in .env to enable.\n');
    process.exit(0);
  }

  if (!process.env.AZURE_KEY_VAULT_NAME) {
    console.error('\n❌ AZURE_KEY_VAULT_NAME is not set in .env file');
    console.error('   Set AZURE_KEY_VAULT_NAME=kv-subvending-001 in your .env file\n');
    process.exit(1);
  }

  console.log('\n✅ Configuration looks good!\n');

  // Test 1: Retrieve individual secret
  console.log('🔐 Test 1: Retrieve database password secret');
  try {
    const dbPassword = await getSecretFromKeyVault('db-password');
    console.log(`   ✅ Successfully retrieved db-password (length: ${dbPassword.length} characters)`);
  } catch (error) {
    console.error(`   ❌ Failed to retrieve db-password: ${error.message}`);
    console.log('\n📋 Troubleshooting steps:');
    console.log('   1. Verify Key Vault exists:');
    console.log(`      az keyvault show --name ${process.env.AZURE_KEY_VAULT_NAME}`);
    console.log('   2. Check if secret exists:');
    console.log(`      az keyvault secret show --vault-name ${process.env.AZURE_KEY_VAULT_NAME} --name db-password`);
    console.log('   3. Verify your identity has "Key Vault Secrets User" role:');
    console.log(`      az role assignment list --scope /subscriptions/${process.env.AZURE_SUBSCRIPTION_ID}/resourceGroups/rg-ops-tier-dev/providers/Microsoft.KeyVault/vaults/${process.env.AZURE_KEY_VAULT_NAME}`);
    console.log('   4. Sign in with Azure CLI:');
    console.log('      az login\n');
    process.exit(1);
  }

  // Test 2: Initialize all secrets
  console.log('\n🔐 Test 2: Initialize all required secrets');
  try {
    const secrets = await initializeSecretsFromKeyVault();
    console.log('   ✅ All secrets retrieved successfully:');
    console.log(`      - db_server: ${secrets.db_server ? '✅' : '❌'}`);
    console.log(`      - db_database: ${secrets.db_database ? '✅' : '❌'}`);
    console.log(`      - db_user: ${secrets.db_user ? '✅' : '❌'}`);
    console.log(`      - db_password: ${secrets.db_password ? '✅' : '❌'}`);
  } catch (error) {
    console.error(`   ❌ Failed to initialize secrets: ${error.message}\n`);
    process.exit(1);
  }

  // Test 3: Check cache
  console.log('\n📊 Test 3: Check secret cache');
  const cacheStats = getCacheStats();
  console.log(`   ✅ Cached secrets: ${cacheStats.cachedSecretCount}`);
  cacheStats.secrets.forEach(secret => {
    console.log(`      - ${secret.name} (expires: ${secret.expiresAt.toLocaleString()})`);
  });

  // Test 4: Retrieve cached secret (should be instant)
  console.log('\n⚡ Test 4: Retrieve cached secret (performance test)');
  try {
    const startTime = Date.now();
    await getSecretFromKeyVault('db-password');
    const duration = Date.now() - startTime;
    console.log(`   ✅ Retrieved from cache in ${duration}ms`);
  } catch (error) {
    console.error(`   ❌ Cache test failed: ${error.message}\n`);
    process.exit(1);
  }

  console.log('\n╔════════════════════════════════════════════════════════════════╗');
  console.log('║  ✅ All Key Vault tests passed successfully!                  ║');
  console.log('║  Your application is ready to use Azure Key Vault             ║');
  console.log('╚════════════════════════════════════════════════════════════════╝\n');

  console.log('🚀 Next steps:');
  console.log('   1. Ensure .env has USE_KEY_VAULT=true');
  console.log('   2. Start the API server: npm run api');
  console.log('   3. Verify with health check: http://localhost:3001/api/health\n');
}

// Run tests
testKeyVaultConnection().catch(error => {
  console.error('\n💥 Unexpected error during Key Vault testing:', error);
  process.exit(1);
});
