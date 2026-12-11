-- ==============================================================================
-- File: sql/08_concurrency/02_deadlock_simulation.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Mostafa (Team Leader and Project Manager)
-- Branch: feature/integration-pipeline
-- Trello Task: DB-23 (Part j)
-- Description: Master guide and verification script for the circular deadlock
--              demonstration between SHIPMENTS (Row A = 1001) and ITEMS
--              (Row R = 101) triggering ORA-00060 per General Rules Section 5.
--
-- Companion runnable session scripts:
--   - Terminal A (USER1): @sql/08_concurrency/02_deadlock_user1.sql
--   - Terminal B (USER2): @sql/08_concurrency/02_deadlock_user2.sql
--
-- Why USER2 needs UPDATE on both SHIPMENTS and ITEMS:
--   General Rules Section 2 Step 4 requires USER1 to grant UPDATE on the
--   transaction table (SHIPMENTS) and the reference table named in Part (j)
--   (ITEMS) so USER2 can participate in both blocking (Part i) and deadlock
--   (Part j). Both grants are applied in sql/03_data/01_seed_reference_data.sql.
-- ==============================================================================

SET FEEDBACK ON
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 50

PROMPT ==============================================================================
PROMPT [08_CONCURRENCY] Part (j): Deadlock Verification Guide (SHIPMENTS <-> ITEMS)
PROMPT ==============================================================================
PROMPT
PROMPT Run the two companion scripts in separate SQL*Plus terminals on FREEPDB1:
PROMPT   1. Terminal A: @sql/08_concurrency/02_deadlock_user1.sql  (locks SHIPMENTS 1001)
PROMPT   2. Terminal B: @sql/08_concurrency/02_deadlock_user2.sql  (locks ITEMS 101)
PROMPT   3. Terminal A: press Enter -> USER1 attempts UPDATE ITEMS(101) and WAITS
PROMPT   4. Terminal B: press Enter -> USER2 attempts UPDATE SHIPMENTS(1001), completing the cycle;
PROMPT      Oracle raises ORA-00060 in one session (Session A USER1 in the recorded run)
PROMPT   5. Both terminals execute ROLLBACK to undo the open transactions cleanly.
PROMPT
PROMPT Checking current baseline values of Row A (SHIPMENTS 1001) and Row R (ITEMS 101):

SET ECHO OFF
CONNECT user1/User1_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON

SELECT shipmentid, itemid, supplierid, quantity, totalcost
FROM shipments
WHERE shipmentid = 1001;

SELECT itemid, name, stockquantity, isdiscontinued
FROM items
WHERE itemid = 101;
