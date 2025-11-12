-- Populate network data for test records with realistic CIDR values

-- Record 1 - Single address space
UPDATE [request] 
SET address_space_1 = '10.1.0.0/16',
    subnet_1a = '10.1.1.0/24',
    subnet_1b = '10.1.2.0/24',
    subnet_1c = '10.1.3.0/24'
WHERE id = 1;

-- Record 2 - Two address spaces (production mobile app)
UPDATE [request] 
SET address_space_1 = '10.2.0.0/16',
    subnet_1a = '10.2.1.0/24',
    subnet_1b = '10.2.2.0/24',
    subnet_1c = '10.2.3.0/24',
    address_space_2 = '10.3.0.0/16',
    subnet_2a = '10.3.1.0/24',
    subnet_2b = '10.3.2.0/24',
    subnet_2c = '10.3.3.0/24'
WHERE id = 2;

-- Record 3 - Single address space
UPDATE [request] 
SET address_space_1 = '10.4.0.0/16',
    subnet_1a = '10.4.10.0/24',
    subnet_1b = '10.4.20.0/24',
    subnet_1c = '10.4.30.0/24'
WHERE id = 3;

-- Record 4 - No networking (sandbox)
UPDATE [request] 
SET address_space_1 = NULL
WHERE id = 4;

-- Record 5 - Three address spaces (large staging e-commerce)
UPDATE [request] 
SET address_space_1 = '10.5.0.0/16',
    subnet_1a = '10.5.1.0/24',
    subnet_1b = '10.5.2.0/24',
    subnet_1c = '10.5.3.0/24',
    address_space_2 = '10.6.0.0/16',
    subnet_2a = '10.6.1.0/24',
    subnet_2b = '10.6.2.0/24',
    subnet_2c = '10.6.3.0/24',
    address_space_3 = '10.7.0.0/16',
    subnet_3a = '10.7.1.0/24',
    subnet_3b = '10.7.2.0/24',
    subnet_3c = '10.7.3.0/24'
WHERE id = 5;

-- Record 6 - Two address spaces (IoT platform)
UPDATE [request] 
SET address_space_1 = '10.8.0.0/16',
    subnet_1a = '10.8.5.0/24',
    subnet_1b = '10.8.10.0/24',
    subnet_1c = '10.8.15.0/24',
    address_space_2 = '10.9.0.0/16',
    subnet_2a = '10.9.5.0/24',
    subnet_2b = '10.9.10.0/24',
    subnet_2c = '10.9.15.0/24'
WHERE id = 6;

-- Record 7 - Single address space
UPDATE [request] 
SET address_space_1 = '10.10.0.0/16',
    subnet_1a = '10.10.1.0/24',
    subnet_1b = '10.10.2.0/24',
    subnet_1c = '10.10.3.0/24'
WHERE id = 7;

-- Record 8 - Three address spaces (production customer portal)
UPDATE [request] 
SET address_space_1 = '10.11.0.0/16',
    subnet_1a = '10.11.1.0/24',
    subnet_1b = '10.11.2.0/24',
    subnet_1c = '10.11.3.0/24',
    address_space_2 = '10.12.0.0/16',
    subnet_2a = '10.12.1.0/24',
    subnet_2b = '10.12.2.0/24',
    subnet_2c = '10.12.3.0/24',
    address_space_3 = '10.13.0.0/16',
    subnet_3a = '10.13.1.0/24',
    subnet_3b = '10.13.2.0/24',
    subnet_3c = '10.13.3.0/24'
WHERE id = 8;

-- Record 9 - Single address space
UPDATE [request] 
SET address_space_1 = '10.14.0.0/16',
    subnet_1a = '10.14.1.0/24',
    subnet_1b = '10.14.2.0/24',
    subnet_1c = '10.14.3.0/24'
WHERE id = 9;

-- Record 10 - Two address spaces
UPDATE [request] 
SET address_space_1 = '10.15.0.0/16',
    subnet_1a = '10.15.1.0/24',
    subnet_1b = '10.15.2.0/24',
    subnet_1c = '10.15.3.0/24',
    address_space_2 = '10.16.0.0/16',
    subnet_2a = '10.16.1.0/24',
    subnet_2b = '10.16.2.0/24',
    subnet_2c = '10.16.3.0/24'
WHERE id = 10;

PRINT '✅ Successfully populated network data with CIDR notation for test records';
