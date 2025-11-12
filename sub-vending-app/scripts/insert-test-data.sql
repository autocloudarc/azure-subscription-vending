-- Insert 9 test records for subscription vending application
-- These records will be in 'pending' status for approve/reject testing

-- Record 1: Development subscription for Web App Team
INSERT INTO [request] (
    requester_name, requester_email, requester_department,
    manager_name, manager_email, manager_department,
    approver_name, approver_email, approver_department,
    subscription_name, business_unit, monthly_budget_estimate,
    environment, region, product_line,
    rbac_group_name, rbac_group_role, hybrid_connectivity,
    tag_owner, tag_cost_center, tag_environment, tag_project_name, tag_project_id,
    tag_business_impact, tag_data_sensitivity,
    networking_require_hub_peering, networking_vnet_name, networking_address_space,
    policy_assignment_name, policy_assignment_type, policy_assign_immediately,
    managed_identities
) VALUES (
    'Sarah Johnson', 'sarah.johnson@company.com', 'Engineering',
    'Mike Chen', 'mike.chen@company.com', 'Engineering',
    'Lisa Wong', 'lisa.wong@company.com', 'Finance',
    'dev-webapp-frontend', 'Web Applications', 2500,
    'dev', 'East US', 'online',
    'WebApp-Developers', 'Contributor', 0,
    'Sarah Johnson', '2051', 'dev', 'webapp-frontend', 'PROJ-2024-001',
    'Medium', 'Internal',
    0, NULL, NULL,
    'Azure-Security-Baseline', 'Initiative', 1,
    NULL
);

-- Record 2: Production subscription for Mobile App Team
INSERT INTO [request] (
    requester_name, requester_email, requester_department,
    manager_name, manager_email, manager_department,
    approver_name, approver_email, approver_department,
    subscription_name, business_unit, monthly_budget_estimate,
    environment, region, product_line,
    rbac_group_name, rbac_group_role, hybrid_connectivity,
    tag_owner, tag_cost_center, tag_environment, tag_project_name, tag_project_id,
    tag_business_impact, tag_data_sensitivity,
    networking_require_hub_peering, networking_vnet_name, networking_address_space,
    policy_assignment_name, policy_assignment_type, policy_assign_immediately,
    managed_identities
) VALUES (
    'David Martinez', 'david.martinez@company.com', 'Mobile Development',
    'Emily Rodriguez', 'emily.rodriguez@company.com', 'Mobile Development',
    'James Wilson', 'james.wilson@company.com', 'Finance',
    'prd-mobile-app-backend', 'Mobile Solutions', 5000,
    'prd', 'West US', 'online',
    'MobileApp-Team', 'Contributor', 1,
    'David Martinez', '2052', 'prd', 'mobile-backend', 'PROJ-2024-002',
    'High', 'Confidential',
    1, 'vnet-mobile-prod', '10.1.0.0/16',
    'PCI-DSS-Compliance', 'Initiative', 1,
    NULL
);

-- Record 3: Test environment for Data Analytics Team
INSERT INTO [request] (
    requester_name, requester_email, requester_department,
    manager_name, manager_email, manager_department,
    approver_name, approver_email, approver_department,
    subscription_name, business_unit, monthly_budget_estimate,
    environment, region, product_line,
    rbac_group_name, rbac_group_role, hybrid_connectivity,
    tag_owner, tag_cost_center, tag_environment, tag_project_name, tag_project_id,
    tag_business_impact, tag_data_sensitivity,
    networking_require_hub_peering, networking_vnet_name, networking_address_space,
    policy_assignment_name, policy_assignment_type, policy_assign_immediately,
    managed_identities
) VALUES (
    'Jennifer Lee', 'jennifer.lee@company.com', 'Data Analytics',
    'Robert Kim', 'robert.kim@company.com', 'Data Analytics',
    'Lisa Wong', 'lisa.wong@company.com', 'Finance',
    'tst-analytics-platform', 'Business Intelligence', 3500,
    'tst', 'Central US', 'techPlatform',
    'Analytics-Engineers', 'Contributor', 0,
    'Jennifer Lee', '2053', 'tst', 'analytics-platform', 'PROJ-2024-003',
    'Medium', 'Internal',
    0, NULL, NULL,
    'Data-Governance-Policy', 'Policy', 1,
    NULL
);

-- Record 4: Sandbox for Innovation Team
INSERT INTO [request] (
    requester_name, requester_email, requester_department,
    manager_name, manager_email, manager_department,
    approver_name, approver_email, approver_department,
    subscription_name, business_unit, monthly_budget_estimate,
    environment, region, product_line,
    rbac_group_name, rbac_group_role, hybrid_connectivity,
    tag_owner, tag_cost_center, tag_environment, tag_project_name, tag_project_id,
    tag_business_impact, tag_data_sensitivity,
    networking_require_hub_peering, networking_vnet_name, networking_address_space,
    policy_assignment_name, policy_assignment_type, policy_assign_immediately,
    managed_identities
) VALUES (
    'Alex Thompson', 'alex.thompson@company.com', 'Innovation Lab',
    'Maria Garcia', 'maria.garcia@company.com', 'Innovation Lab',
    'James Wilson', 'james.wilson@company.com', 'Finance',
    'sandbox-ai-experimentation', 'Research & Development', 1500,
    'dev', 'East US 2', 'sandbox',
    'Innovation-Researchers', 'Owner', 0,
    'Alex Thompson', '2054', 'dev', 'ai-experimentation', 'PROJ-2024-004',
    'Low', 'Public',
    0, NULL, NULL,
    NULL, NULL, 0,
    NULL
);

-- Record 5: Staging environment for E-commerce Platform
INSERT INTO [request] (
    requester_name, requester_email, requester_department,
    manager_name, manager_email, manager_department,
    approver_name, approver_email, approver_department,
    subscription_name, business_unit, monthly_budget_estimate,
    environment, region, product_line,
    rbac_group_name, rbac_group_role, hybrid_connectivity,
    tag_owner, tag_cost_center, tag_environment, tag_project_name, tag_project_id,
    tag_business_impact, tag_data_sensitivity,
    networking_require_hub_peering, networking_vnet_name, networking_address_space,
    policy_assignment_name, policy_assignment_type, policy_assign_immediately,
    managed_identities
) VALUES (
    'Michael Brown', 'michael.brown@company.com', 'E-commerce',
    'Patricia Davis', 'patricia.davis@company.com', 'E-commerce',
    'Lisa Wong', 'lisa.wong@company.com', 'Finance',
    'stg-ecommerce-platform', 'Retail Operations', 4000,
    'stg', 'West US 2', 'online',
    'Ecommerce-DevOps', 'Contributor', 1,
    'Michael Brown', '2055', 'stg', 'ecommerce-platform', 'PROJ-2024-005',
    'High', 'Confidential',
    1, 'vnet-ecommerce-stg', '10.2.0.0/16',
    'CIS-Benchmark', 'Initiative', 1,
    NULL
);

-- Record 6: Development for IoT Platform
INSERT INTO [request] (
    requester_name, requester_email, requester_department,
    manager_name, manager_email, manager_department,
    approver_name, approver_email, approver_department,
    subscription_name, business_unit, monthly_budget_estimate,
    environment, region, product_line,
    rbac_group_name, rbac_group_role, hybrid_connectivity,
    tag_owner, tag_cost_center, tag_environment, tag_project_name, tag_project_id,
    tag_business_impact, tag_data_sensitivity,
    networking_require_hub_peering, networking_vnet_name, networking_address_space,
    policy_assignment_name, policy_assignment_type, policy_assign_immediately,
    managed_identities
) VALUES (
    'Rachel Green', 'rachel.green@company.com', 'IoT Solutions',
    'Daniel Taylor', 'daniel.taylor@company.com', 'IoT Solutions',
    'James Wilson', 'james.wilson@company.com', 'Finance',
    'dev-iot-edge-platform', 'Connected Devices', 3000,
    'dev', 'South Central US', 'techPlatform',
    'IoT-Developers', 'Contributor', 1,
    'Rachel Green', '2056', 'dev', 'iot-edge-platform', 'PROJ-2024-006',
    'Medium', 'Internal',
    1, 'vnet-iot-dev', '10.3.0.0/16',
    'IoT-Security-Policy', 'Policy', 1,
    NULL
);

-- Record 7: Quality Assurance environment
INSERT INTO [request] (
    requester_name, requester_email, requester_department,
    manager_name, manager_email, manager_department,
    approver_name, approver_email, approver_department,
    subscription_name, business_unit, monthly_budget_estimate,
    environment, region, product_line,
    rbac_group_name, rbac_group_role, hybrid_connectivity,
    tag_owner, tag_cost_center, tag_environment, tag_project_name, tag_project_id,
    tag_business_impact, tag_data_sensitivity,
    networking_require_hub_peering, networking_vnet_name, networking_address_space,
    policy_assignment_name, policy_assignment_type, policy_assign_immediately,
    managed_identities
) VALUES (
    'Kevin Anderson', 'kevin.anderson@company.com', 'Quality Assurance',
    'Laura Martinez', 'laura.martinez@company.com', 'Quality Assurance',
    'Lisa Wong', 'lisa.wong@company.com', 'Finance',
    'qua-automation-testing', 'Testing Services', 2000,
    'qua', 'North Central US', 'sharedApplicationPortfolio',
    'QA-Testers', 'Reader', 0,
    'Kevin Anderson', '2057', 'qua', 'automation-testing', 'PROJ-2024-007',
    'Low', 'Internal',
    0, NULL, NULL,
    'Testing-Standards-Policy', 'Policy', 1,
    NULL
);

-- Record 8: Production for Customer Portal
INSERT INTO [request] (
    requester_name, requester_email, requester_department,
    manager_name, manager_email, manager_department,
    approver_name, approver_email, approver_department,
    subscription_name, business_unit, monthly_budget_estimate,
    environment, region, product_line,
    rbac_group_name, rbac_group_role, hybrid_connectivity,
    tag_owner, tag_cost_center, tag_environment, tag_project_name, tag_project_id,
    tag_business_impact, tag_data_sensitivity,
    networking_require_hub_peering, networking_vnet_name, networking_address_space,
    policy_assignment_name, policy_assignment_type, policy_assign_immediately,
    managed_identities
) VALUES (
    'Jessica White', 'jessica.white@company.com', 'Customer Experience',
    'Christopher Lee', 'christopher.lee@company.com', 'Customer Experience',
    'James Wilson', 'james.wilson@company.com', 'Finance',
    'prd-customer-portal', 'Customer Services', 6000,
    'prd', 'East US', 'online',
    'Portal-Operations', 'Contributor', 1,
    'Jessica White', '2058', 'prd', 'customer-portal', 'PROJ-2024-008',
    'High', 'Restricted',
    1, 'vnet-portal-prod', '10.4.0.0/16',
    'HIPAA-Compliance', 'Initiative', 1,
    NULL
);

-- Record 9: Development for Blockchain Integration
INSERT INTO [request] (
    requester_name, requester_email, requester_department,
    manager_name, manager_email, manager_department,
    approver_name, approver_email, approver_department,
    subscription_name, business_unit, monthly_budget_estimate,
    environment, region, product_line,
    rbac_group_name, rbac_group_role, hybrid_connectivity,
    tag_owner, tag_cost_center, tag_environment, tag_project_name, tag_project_id,
    tag_business_impact, tag_data_sensitivity,
    networking_require_hub_peering, networking_vnet_name, networking_address_space,
    policy_assignment_name, policy_assignment_type, policy_assign_immediately,
    managed_identities
) VALUES (
    'Thomas Moore', 'thomas.moore@company.com', 'Blockchain Solutions',
    'Amanda Clark', 'amanda.clark@company.com', 'Blockchain Solutions',
    'Lisa Wong', 'lisa.wong@company.com', 'Finance',
    'dev-blockchain-integration', 'Digital Assets', 4500,
    'dev', 'West Europe', 'techPlatform',
    'Blockchain-Developers', 'Contributor', 0,
    'Thomas Moore', '2059', 'dev', 'blockchain-integration', 'PROJ-2024-009',
    'High', 'Confidential',
    0, NULL, NULL,
    'Blockchain-Security-Policy', 'Policy', 1,
    NULL
);

PRINT '✅ Successfully inserted 9 test records into the request table';
PRINT 'All records are in ''pending'' status and ready for approve/reject testing';
