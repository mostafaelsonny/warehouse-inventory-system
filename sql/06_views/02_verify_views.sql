-- ==============================================================================
-- File: sql/06_views/02_verify_views.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Rovan (Functions and Views Developer)
-- Branch: feature/functions-views
-- Trello Task: DB-15
-- Description: Standalone verification script for DB-15 (Part h) acceptance
--              criteria. Verifies:
--                1. SELECT * on both views as owner (USER1)
--                2. SELECT * on both views as USER2 (proving GRANT SELECT works)
--                3. Summary totals by execution state:
--                   a) Clean seed baseline (before Step 9 automated test suite):
--                      - Electronics: 3 shipments, total qty 65, total cost 15750.00
--                      - Furniture:   2 shipments, total qty 20, total cost 4440.00
--                      - Storage:     1 shipment,  total qty 20, total cost 6400.00
--                   b) Post-@run_all.sql state (after Test 2 commits Shipment 1007:
--                      Item 101, qty 15, total cost 18000.00):
--                      - Electronics: 4 shipments, total qty 80, total cost 33750.00
--                      - Furniture:   2 shipments, total qty 20, total cost 4440.00
--                      - Storage:     1 shipment,  total qty 20, total cost 6400.00
--              Run in SQL*Plus / SQLcl / SQL Developer as USER1 on FREEPDB1,
--              capture screenshot as docs/screenshots/07_views_output.png.
-- ==============================================================================

SET LINESIZE 200;
SET PAGESIZE 50;

PROMPT [06_VIEWS_VERIFY] 1. Querying views as USER1 (Owner)...
SELECT * FROM v_shipments_details ORDER BY shipmentid;
SELECT * FROM v_shipments_summary ORDER BY category;

PROMPT [06_VIEWS_VERIFY] 2. Connecting as USER2 to verify GRANT SELECT privileges...
SET ECHO OFF;
CONNECT user2/User2_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON;

SELECT * FROM user1.v_shipments_details ORDER BY shipmentid;
SELECT * FROM user1.v_shipments_summary ORDER BY category;

PROMPT [06_VIEWS_VERIFY] 3. Restoring USER1 session...
SET ECHO OFF;
CONNECT user1/User1_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON;

PROMPT [06_VIEWS_VERIFY] Views verification completed successfully!
