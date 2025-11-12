-- Create user for managed identity (if not exists)
IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = 'data-ops-01')
BEGIN
    CREATE USER [data-ops-01] FROM EXTERNAL PROVIDER;
    PRINT 'User created for managed identity: data-ops-01';
END
ELSE
BEGIN
    PRINT 'User already exists: data-ops-01';
END
GO

-- Grant necessary permissions
ALTER ROLE db_datareader ADD MEMBER [data-ops-01];
ALTER ROLE db_datawriter ADD MEMBER [data-ops-01];
ALTER ROLE db_ddladmin ADD MEMBER [data-ops-01];
GO

-- Verify permissions
SELECT 
    dp.name AS UserName,
    dp.type_desc AS UserType,
    r.name AS RoleName
FROM sys.database_principals dp
LEFT JOIN sys.database_role_members drm ON dp.principal_id = drm.member_principal_id
LEFT JOIN sys.database_principals r ON drm.role_principal_id = r.principal_id
WHERE dp.name = 'data-ops-01';
GO
