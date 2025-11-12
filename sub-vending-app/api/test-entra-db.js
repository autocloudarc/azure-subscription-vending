#!/usr/bin/env node
/**
 * Test Entra ID authentication to Azure SQL Database
 * This script tests the DefaultAzureCredential and database connection
 */

const { DefaultAzureCredential } = require('@azure/identity');
const sql = require('mssql');
require('dotenv').config();

async function testEntraIdConnection() {
    console.log('\n🔐 Testing Entra ID (Azure AD) Authentication to SQL Database\n');
    console.log('═'.repeat(70));

    const server = process.env.DB_SERVER || 'svr-ghc-01.database.windows.net';
    const database = process.env.DB_DATABASE || 'vending';
    const clientId = process.env.AZURE_CLIENT_ID;

    console.log('📋 Configuration:');
    console.log(`   Server: ${server}`);
    console.log(`   Database: ${database}`);
    console.log(`   Client ID: ${clientId || 'Using DefaultAzureCredential'}`);
    console.log('═'.repeat(70));

    try {
        // Step 1: Acquire Azure AD token
        console.log('\n🔑 Step 1: Acquiring Azure AD access token...');
        const credential = new DefaultAzureCredential();
        const tokenResponse = await credential.getToken('https://database.windows.net/');

        console.log('✅ Token acquired successfully');
        console.log(`   Token expires: ${new Date(tokenResponse.expiresOnTimestamp).toISOString()}`);
        console.log(`   Token length: ${tokenResponse.token.length} characters`);

        // Step 2: Create database configuration
        console.log('\n🔧 Step 2: Creating database configuration...');
        const config = {
            server: server,
            database: database,
            port: 1433,
            authentication: {
                type: 'azure-active-directory-access-token',
                options: {
                    token: tokenResponse.token
                }
            },
            options: {
                encrypt: true,
                trustServerCertificate: false,
                enableArithAbort: true,
                connectionTimeout: 30000,
                requestTimeout: 30000,
            }
        };
        console.log('✅ Configuration created');

        // Step 3: Connect to database
        console.log('\n🔌 Step 3: Connecting to SQL Database...');
        const pool = await sql.connect(config);
        console.log('✅ Connected to Azure SQL Database successfully!');

        // Step 4: Test query
        console.log('\n📊 Step 4: Running test query...');
        const result = await pool.request().query('SELECT @@VERSION AS SqlVersion, CURRENT_USER AS CurrentUser');

        if (result.recordset && result.recordset.length > 0) {
            console.log('✅ Query executed successfully');
            console.log('\n📋 Connection Details:');
            console.log(`   Current User: ${result.recordset[0].CurrentUser}`);
            console.log(`   SQL Version: ${result.recordset[0].SqlVersion.substring(0, 100)}...`);
        }

        // Step 5: Test table access
        console.log('\n📊 Step 5: Testing table access...');
        try {
            const tableResult = await pool.request().query('SELECT TOP 1 * FROM [request]');
            console.log(`✅ Can read from [request] table (${tableResult.recordset.length} rows)`);
        } catch (tableError) {
            console.log(`⚠️  Cannot access [request] table: ${tableError.message}`);
        }

        // Close connection
        await pool.close();
        console.log('\n✅ Connection closed');

        console.log('\n' + '═'.repeat(70));
        console.log('🎉 Entra ID Authentication Test: SUCCESS');
        console.log('═'.repeat(70) + '\n');

    } catch (error) {
        console.error('\n❌ Error during testing:');
        console.error(`   Error: ${error.message}`);

        if (error.code) {
            console.error(`   Code: ${error.code}`);
        }

        if (error.originalError) {
            console.error(`   Original Error: ${error.originalError.message}`);
        }

        console.log('\n' + '═'.repeat(70));
        console.log('💡 Troubleshooting Tips:');
        console.log('═'.repeat(70));
        console.log('1. Ensure you\'re logged in with Azure CLI: az login');
        console.log('2. Check managed identity has SQL permissions:');
        console.log('   - Run the grant-entra-access.sql script in Azure Portal Query Editor');
        console.log('3. Verify the managed identity name matches in SQL:');
        console.log('   - Expected: data-ops-01');
        console.log('4. Ensure SQL Server has Azure AD admin configured');
        console.log('5. Check firewall rules allow your IP address');
        console.log('═'.repeat(70) + '\n');

        process.exit(1);
    }
}

// Run the test
testEntraIdConnection();
