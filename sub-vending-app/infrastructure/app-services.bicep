// ============================================
// Azure App Services Infrastructure for Sub-Vending App
// ============================================
// Part of Azure Landing Zone Accelerator
// Creates frontend and backend App Services with Managed Identity
// Reference: deployment-config.yaml

@description('Azure region for all resources')
param location string = 'eastus'

@description('Azure subscription ID')
param subscriptionId string = '976c53b8-965c-4f97-ab51-993195a8623c'

@description('Azure tenant ID')
param tenantId string = '54d665dd-30f1-45c5-a8d5-d6ffcdb518f9'

@description('Azure client ID')
param clientId string = 'e2b32ec9-ce30-4807-b58c-77c25dbd321c'

@description('Key Vault name for secrets')
param keyVaultName string = 'kv-subvending-001'

@description('Database name')
param databaseName string = 'vending'

@description('Environment tag')
param environment string = 'production'

// ============================================
// App Service Plans
// ============================================

// Backend API App Service Plan
resource backendAppServicePlan 'Microsoft.Web/serverfarms@2023-01-01' = {
  name: 'plan-subvending-backend'
  location: location
  kind: 'linux'
  sku: {
    name: 'S1'
    tier: 'Standard'
    capacity: 1
  }
  properties: {
    reserved: true // Required for Linux
  }
  tags: {
    environment: environment
    component: 'backend'
    project: 'subscription-vending'
  }
}

// Frontend App Service Plan
resource frontendAppServicePlan 'Microsoft.Web/serverfarms@2023-01-01' = {
  name: 'plan-subvending-frontend'
  location: location
  kind: 'linux'
  sku: {
    name: 'S1'
    tier: 'Standard'
    capacity: 1
  }
  properties: {
    reserved: true // Required for Linux
  }
  tags: {
    environment: environment
    component: 'frontend'
    project: 'subscription-vending'
  }
}

// ============================================
// Backend API App Service
// ============================================

resource backendAppService 'Microsoft.Web/sites@2023-01-01' = {
  name: 'api-subvending-001'
  location: location
  kind: 'app,linux'
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    serverFarmId: backendAppServicePlan.id
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: 'NODE|18-lts'
      alwaysOn: true
      ftpsState: 'Disabled'
      minTlsVersion: '1.2'
      http20Enabled: true
      appSettings: [
        {
          name: 'NODE_ENV'
          value: 'production'
        }
        {
          name: 'PORT'
          value: '3001'
        }
        {
          name: 'USE_KEY_VAULT'
          value: 'true'
        }
        {
          name: 'KEY_VAULT_NAME'
          value: keyVaultName
        }
        {
          name: 'AZURE_SUBSCRIPTION_ID'
          value: subscriptionId
        }
        {
          name: 'AZURE_TENANT_ID'
          value: tenantId
        }
        {
          name: 'AZURE_CLIENT_ID'
          value: clientId
        }
        {
          name: 'DB_DATABASE'
          value: databaseName
        }
        {
          name: 'AZURE_SQL_PORT'
          value: '1433'
        }
        {
          name: 'AZURE_SQL_ENCRYPT'
          value: 'true'
        }
        {
          name: 'AZURE_SQL_TRUST_SERVER_CERTIFICATE'
          value: 'false'
        }
        {
          name: 'CONNECTION_POOL_MIN'
          value: '2'
        }
        {
          name: 'CONNECTION_POOL_MAX'
          value: '10'
        }
        {
          name: 'LOG_LEVEL'
          value: 'info'
        }
        {
          name: 'SECURITY_HEADERS_ENABLED'
          value: 'true'
        }
        {
          name: 'RATE_LIMIT_ENABLED'
          value: 'true'
        }
        {
          name: 'RATE_LIMIT_WINDOW_MS'
          value: '900000'
        }
        {
          name: 'RATE_LIMIT_MAX_REQUESTS'
          value: '100'
        }
        {
          name: 'APPLICATION_INSIGHTS_ENABLED'
          value: 'true'
        }
        {
          name: 'SECRET_CACHE_TTL'
          value: '3600000'
        }
        {
          name: 'SCM_DO_BUILD_DURING_DEPLOYMENT'
          value: 'true'
        }
        {
          name: 'WEBSITE_NODE_DEFAULT_VERSION'
          value: '~18'
        }
      ]
      cors: {
        allowedOrigins: [
          'https://app-subvending-001.azurewebsites.net'
          'http://localhost:5173'
        ]
        supportCredentials: false
      }
    }
  }
  tags: {
    environment: environment
    component: 'backend-api'
    project: 'subscription-vending'
  }
}

// ============================================
// Frontend App Service
// ============================================

resource frontendAppService 'Microsoft.Web/sites@2023-01-01' = {
  name: 'app-subvending-001'
  location: location
  kind: 'app,linux'
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    serverFarmId: frontendAppServicePlan.id
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: 'NODE|18-lts'
      alwaysOn: true
      ftpsState: 'Disabled'
      minTlsVersion: '1.2'
      http20Enabled: true
      appSettings: [
        {
          name: 'REACT_APP_API_URL'
          value: 'https://api-subvending-001.azurewebsites.net'
        }
        {
          name: 'REACT_APP_ENVIRONMENT'
          value: 'production'
        }
        {
          name: 'REACT_APP_LOG_LEVEL'
          value: 'info'
        }
        {
          name: 'SCM_DO_BUILD_DURING_DEPLOYMENT'
          value: 'true'
        }
        {
          name: 'WEBSITE_NODE_DEFAULT_VERSION'
          value: '~18'
        }
      ]
    }
  }
  tags: {
    environment: environment
    component: 'frontend-web'
    project: 'subscription-vending'
  }
}

// ============================================
// Outputs
// ============================================

output backendAppServiceName string = backendAppService.name
output backendAppServiceUrl string = 'https://${backendAppService.properties.defaultHostName}'
output backendPrincipalId string = backendAppService.identity.principalId

output frontendAppServiceName string = frontendAppService.name
output frontendAppServiceUrl string = 'https://${frontendAppService.properties.defaultHostName}'
output frontendPrincipalId string = frontendAppService.identity.principalId

output backendAppServicePlanName string = backendAppServicePlan.name
output frontendAppServicePlanName string = frontendAppServicePlan.name
