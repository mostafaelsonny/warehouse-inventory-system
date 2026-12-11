-- ==============================================================================
-- File: sql/08_concurrency/02_deadlock_user2.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Mostafa (Team Leader and Project Manager)
-- Branch: feature/integration-pipeline
-- Trello Task: DB-23 (Part j)
-- Session: B - USER2 locks Row R (ITEMS 101), then requests Row A (SHIPMENTS 1001)
--
-- Execution Order (two SQL*Plus terminals on FREEPDB1):
--   1. Terminal A: @sql/08_concurrency/02_deadlock_user1.sql  (locks SHIPMENTS 1001)
--   2. Terminal B: @sql/08_concurrency/02_deadlock_user2.sql  (locks ITEMS 101, pauses)
--   3. Terminal A: press Enter -> USER1 requests ITEMS(101) and WAITS
--   4. Terminal B: press Enter -> USER2 requests SHIPMENTS(1001), completing the
--      circular wait; Oracle detects the deadlock and raises ORA-00060 in one of
--      the two sessions (Session A USER1 in our recorded run; Session B completes
--      once Session A rolls back).
--   5. Both terminals: ROLLBACK restores clean data.
-- ==============================================================================

SET FEEDBACK ON
SET VERIFY OFF
SET LINESIZE 200
WHENEVER SQLERROR CONTINUE

SET ECHO OFF
CONNECT user2/User2_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON

SHOW USER
SHOW CON_NAME

PROMPT [DB-23 / STEP 2] USER2 locks Row R (USER1.ITEMS.itemid = 101) without COMMIT:
UPDATE user1.items
SET stockquantity = stockquantity + 1
WHERE itemid = 101;

PROMPT [DB-23] USER2 now holds lock on ITEMS(101).
PAUSE Press Enter in Terminal A first (so USER1 waits on ITEMS 101), then press Enter here to complete the circular wait...

PROMPT [DB-23 / STEP 4] USER2 now requests Row A (USER1.SHIPMENTS.shipmentid = 1001), triggering Oracle deadlock detection (ORA-00060 in one session):
UPDATE user1.shipments
SET quantity = quantity + 1
WHERE shipmentid = 1001;

PROMPT [DB-23 / STEP 5] Cleaning up Session B with ROLLBACK:
ROLLBACK;
PROMPT [DB-23] Session B (USER2) rolled back cleanly.
