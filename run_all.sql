-- ==============================================================================
-- Master Script: run_all.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Mostafa (Team Leader & Project Manager)
-- Trello Task: DB-19
-- Description: End-to-end automated deployment and execution pipeline.
--              Builds the entire project from scratch and runs all tests.
-- ==============================================================================

SET ECHO ON;
SET FEEDBACK ON;
SET SERVEROUTPUT ON SIZE UNLIMITED;
SET TIMING ON;

SPOOL logs/run_all_execution.log;

PROMPT ==============================================================================
PROMPT >>> STARTING WAREHOUSE INVENTORY SYSTEM AUTOMATED PIPELINE <<<
PROMPT ==============================================================================

PROMPT 1. [SCHEMA DDL] Creating tables, constraints, sequences, and indexes...
@@sql/02_schema/01_create_tables.sql

PROMPT 2. [AUDIT LOGGING] Creating log table and trigger...
@@sql/02_schema/02_create_log_table_and_trigger.sql

PROMPT 3. [DATA INGESTION] Loading reference data and historical shipments...
@@sql/03_data/01_seed_reference_data.sql

PROMPT 4. [FUNCTIONS] Compiling analytical functions...
@@sql/04_functions/01_analytical_functions.sql

PROMPT 5. [PROCEDURES] Compiling REGISTER_SHIPMENT procedure...
@@sql/05_procedures/01_register_shipment.sql

PROMPT 6. [VIEWS] Creating relational and summary views...
@@sql/06_views/01_relational_views.sql

PROMPT 7. [REPORTING] Executing explicit cursor status report...
@@sql/07_reporting/01_inventory_cursor_report.sql

PROMPT 8. [VERIFICATION] Running automated test suite...
@@sql/10_tests/01_automated_test_suite.sql

PROMPT ==============================================================================
PROMPT >>> PIPELINE EXECUTION COMPLETED SUCCESSFULLY! <<<
PROMPT ==============================================================================

SPOOL OFF;
