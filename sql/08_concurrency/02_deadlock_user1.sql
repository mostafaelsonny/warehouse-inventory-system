-- ==============================================================================
-- File: sql/08_concurrency/02_deadlock_user1.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Mostafa (Team Leader and Project Manager)
-- Branch: feature/integration-pipeline
-- Trello Task: DB-23 (Part j)
-- Session: A - USER1 locks Row A (SHIPMENTS 1001), then requests Row R (ITEMS 101)
--
-- Execution Order (two SQL*Plus terminals on FREEPDB1):
--   1. Terminal A: @sql/08_concurrency/02_deadlock_user1.sql  (pauses after Step 1)
--   2. Terminal B: @sql/08_concurrency/02_deadlock_user2.sql  (pauses after Step 2)
--   3. Terminal A: press Enter -> USER1 requests ITEMS(101) and WAITS
--   4. Terminal B: press Enter -> USER2 requests SHIPMENTS(1001), completing the
--      circular wait; Oracle aborts one session (Session A USER1 in our recorded
--      run) with ORA-00060: deadlock detected while waiting for resource.
--   5. Both terminals: ROLLBACK restores clean data.
-- ==============================================================================

SET FEEDBACK ON
SET VERIFY OFF
SET LINESIZE 200
WHENEVER SQLERROR CONTINUE

SET ECHO OFF
CONNECT user1/User1_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON

SHOW USER
SHOW CON_NAME

PROMPT [DB-23 / STEP 1] USER1 locks Row A (SHIPMENTS.shipmentid = 1001) without COMMIT:
UPDATE shipments
SET quantity = quantity + 1
WHERE shipmentid = 1001;

PROMPT [DB-23] USER1 now holds lock on SHIPMENTS(1001).
PAUSE Start 02_deadlock_user2.sql in Terminal B until it locks ITEMS(101), then press Enter here...

PROMPT [DB-23 / STEP 3] USER1 now requests Row R (ITEMS.itemid = 101) - will WAIT for USER2:
UPDATE items
SET stockquantity = stockquantity + 1
WHERE itemid = 101;

PROMPT [DB-23 / STEP 5] Cleaning up Session A with ROLLBACK (Oracle only rolls back the failed statement on ORA-00060):
ROLLBACK;
PROMPT [DB-23] Session A (USER1) rolled back cleanly.
