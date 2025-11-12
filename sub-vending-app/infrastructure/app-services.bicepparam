using './app-services.bicep'

// ============================================
// Bicep Parameters for Sub-Vending App Services
// ============================================
// Use this file to override default values in app-services.bicep
// Deploy with: az deployment group create --template-file app-services.bicep --parameters app-services.bicepparam

param location = 'eastus'
param subscriptionId = 'dee9fea3-65b6-45ad-8b44-f38b05c31fa9'
param tenantId = '54d665dd-30f1-45c5-a8d5-d6ffcdb518f9'
param clientId = 'e2b32ec9-ce30-4807-b58c-77c25dbd321c'
param keyVaultName = 'kv-subvending-001'
param databaseName = 'vending'
param environment = 'production'
