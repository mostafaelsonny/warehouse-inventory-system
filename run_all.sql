-- ==============================================================================
-- Master Script: run_all.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Mostafa (Team Leader and Project Manager)
-- Branch: feature/integration-pipeline
-- Trello Task: DB-19
-- Description: End-to-end automated deployment pipeline enforcing:
--              - Immediate halt on any unhandled SQL/OS error (WHENEVER SQLERROR)
--              - Exact General Rules execution order:
--                SYSDBA -> MANAGER_USER -> USER1 -> USER2 -> USER1
--              Run while connected to FREEPDB1 as SYSDBA:
--                CONN sys/<password>@localhost:1521/FREEPDB1 AS SYSDBA
--                @run_all.sql
-- ==============================================================================

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK;
WHENEVER OSERROR EXIT FAILURE;

SET ECHO ON;
SET FEEDBACK ON;
SET SERVEROUTPUT ON SIZE UNLIMITED;
SET TIMING ON;

SPOOL logs/run_all_execution.log;

PROMPT ==============================================================================
PROMPT >>> STARTING WAREHOUSE INVENTORY SYSTEM AUTOMATED PIPELINE <<<
PROMPT ==============================================================================

PROMPT 1. [SECURITY SETUP] Creating Manager Role, Manager User, USER1 and USER2...
-- Executes Step 1 (SYSDBA) -> Step 2 (MANAGER_USER) -> Step 3 (USER1)
@@sql/01_security/01_security_setup.sql

PROMPT 2. [SCHEMA DDL] Creating tables, constraints, sequences, and indexes as USER1...
@@sql/02_schema/01_create_tables.sql

PROMPT 3. [AUDIT LOGGING] Creating SHIPMENTS_LOG table and trigger as USER1...
@@sql/02_schema/02_create_log_table_and_trigger.sql

PROMPT 4. [DATA INGESTION] Loading reference data (USER1), shipments (USER2), and discontinued update (USER1)...
@@sql/03_data/01_seed_reference_data.sql

PROMPT 5. [FUNCTIONS] Compiling analytical functions as USER1...
@@sql/04_functions/01_analytical_functions.sql

PROMPT 6. [PROCEDURES] Compiling REGISTER_SHIPMENT (grants EXECUTE to USER2)...
@@sql/05_procedures/01_register_shipment.sql

PROMPT 7. [VIEWS] Creating relational and summary views as USER1...
@@sql/06_views/01_relational_views.sql

PROMPT 8. [REPORTING] Executing explicit cursor status report (Part f) and supplier analytics query (Part g)...
@@sql/07_reporting/01_inventory_cursor_report.sql
@@sql/07_reporting/02_analytical_queries.sql

PROMPT 9. [VERIFICATION] Running automated test suite...
@@sql/10_tests/01_automated_test_suite.sql

PROMPT ==============================================================================
PROMPT >>> PIPELINE EXECUTION COMPLETED SUCCESSFULLY (ZERO UNHANDLED ERRORS) <<<
PROMPT ==============================================================================

SPOOL OFF;
