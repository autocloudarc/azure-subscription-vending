-- Add network address space and subnet columns to the request table

-- Address Space 1 and Subnets
ALTER TABLE [request] ADD address_space_1 VARCHAR(50) NULL;
ALTER TABLE [request] ADD subnet_1a VARCHAR(50) NULL;
ALTER TABLE [request] ADD subnet_1b VARCHAR(50) NULL;
ALTER TABLE [request] ADD subnet_1c VARCHAR(50) NULL;

-- Address Space 2 and Subnets
ALTER TABLE [request] ADD address_space_2 VARCHAR(50) NULL;
ALTER TABLE [request] ADD subnet_2a VARCHAR(50) NULL;
ALTER TABLE [request] ADD subnet_2b VARCHAR(50) NULL;
ALTER TABLE [request] ADD subnet_2c VARCHAR(50) NULL;

-- Address Space 3 and Subnets
ALTER TABLE [request] ADD address_space_3 VARCHAR(50) NULL;
ALTER TABLE [request] ADD subnet_3a VARCHAR(50) NULL;
ALTER TABLE [request] ADD subnet_3b VARCHAR(50) NULL;
ALTER TABLE [request] ADD subnet_3c VARCHAR(50) NULL;

PRINT '✅ Successfully added network address space and subnet columns to request table';
