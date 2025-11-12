-- Update existing test records with proper Project IDs, Business Impact, and Data Sensitivity values
-- Business Impact: High, Medium, Low
-- Data Sensitivity: Public, Internal, Confidential, Restricted

-- Update Record 1 - Assuming ID 1
UPDATE [request] 
SET tag_project_id = '0001',
    tag_business_impact = 'Medium',
    tag_data_sensitivity = 'Internal'
WHERE id = 1;

-- Update Record 2 - Assuming ID 2
UPDATE [request] 
SET tag_project_id = '0002',
    tag_business_impact = 'High',
    tag_data_sensitivity = 'Confidential'
WHERE id = 2;

-- Update Record 3 - Assuming ID 3
UPDATE [request] 
SET tag_project_id = '0003',
    tag_business_impact = 'Medium',
    tag_data_sensitivity = 'Internal'
WHERE id = 3;

-- Update Record 4 - Assuming ID 4
UPDATE [request] 
SET tag_project_id = '0004',
    tag_business_impact = 'Low',
    tag_data_sensitivity = 'Public'
WHERE id = 4;

-- Update Record 5 - Assuming ID 5
UPDATE [request] 
SET tag_project_id = '0005',
    tag_business_impact = 'High',
    tag_data_sensitivity = 'Confidential'
WHERE id = 5;

-- Update Record 6 - Assuming ID 6
UPDATE [request] 
SET tag_project_id = '0006',
    tag_business_impact = 'Medium',
    tag_data_sensitivity = 'Internal'
WHERE id = 6;

-- Update Record 7 - Assuming ID 7
UPDATE [request] 
SET tag_project_id = '0007',
    tag_business_impact = 'Low',
    tag_data_sensitivity = 'Internal'
WHERE id = 7;

-- Update Record 8 - Assuming ID 8
UPDATE [request] 
SET tag_project_id = '0008',
    tag_business_impact = 'High',
    tag_data_sensitivity = 'Restricted'
WHERE id = 8;

-- Update Record 9 - Assuming ID 9
UPDATE [request] 
SET tag_project_id = '0009',
    tag_business_impact = 'High',
    tag_data_sensitivity = 'Confidential'
WHERE id = 9;

-- Update Record 10 - Assuming ID 10
UPDATE [request] 
SET tag_project_id = '0010',
    tag_business_impact = 'Medium',
    tag_data_sensitivity = 'Internal'
WHERE id = 10;

PRINT '✅ Successfully updated project IDs, business impact, and data sensitivity values';
PRINT 'Business Impact values: High, Medium, Low';
PRINT 'Data Sensitivity values: Public, Internal, Confidential, Restricted';
