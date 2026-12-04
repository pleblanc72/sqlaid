-- Lab 3, Task 1, step 5 (PDF page 6). Run against ProjectClearPath.
-- Azure SQL Database supports creating the key without a shared password.

IF DB_NAME() <> N'ProjectClearPath'
    THROW 50001, 'Select ProjectClearPath before running this script.', 1;

IF NOT EXISTS (
    SELECT 1 FROM sys.symmetric_keys
    WHERE name = N'##MS_DatabaseMasterKey##'
)
    CREATE MASTER KEY;
