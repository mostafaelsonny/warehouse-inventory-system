-- ==============================================================================
-- File: sql/08_concurrency/02_deadlock_simulation.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Mostafa (Team Lead)
-- Branch: feature/integration-pipeline
-- Trello Task: DB-23
-- Description: Interactive guide demonstrating deadlock between SHIPMENTS (row A)
--              and ITEMS (row R) triggering ORA-00060 (Part j).
-- ==============================================================================

PROMPT ==============================================================================
PROMPT [08_CONCURRENCY] Part (j): Deadlock Demo (SHIPMENTS and ITEMS -> ORA-00060)
PROMPT ==============================================================================

/*
-- INSTRUCTIONS FOR LIVE DEADLOCK DEMO (General Rules Section 5 and Project 14 Part j):
-- Ensure no uncommitted transactions exist before starting.
-- Row A = SHIPMENTS(shipmentid = 1001), Row R = ITEMS(itemid = 101).

-- STEP 1: Session 1 (USER1) updates Row A in SHIPMENTS (do NOT commit)
   CONN user1/User1_Pass1234@localhost:1521/FREEPDB1;
   UPDATE shipments SET quantity = quantity + 1 WHERE shipmentid = 1001;

-- STEP 2: Session 2 (USER2) updates Row R in ITEMS (do NOT commit)
   CONN user2/User2_Pass1234@localhost:1521/FREEPDB1;
   UPDATE user1.items SET stockquantity = stockquantity + 1 WHERE itemid = 101;

-- STEP 3: Session 1 (USER1) tries to update Row R in ITEMS -> WAITS!
   UPDATE items SET stockquantity = stockquantity + 1 WHERE itemid = 101;

-- STEP 4: Session 2 (USER2) tries to update Row A in SHIPMENTS -> DEADLOCK!
   UPDATE user1.shipments SET quantity = quantity + 1 WHERE shipmentid = 1001;

-- EXPECTED RESULT:
   -- Within a few seconds, one session receives:
   -- ORA-00060: deadlock detected while waiting for resource

-- STEP 5: CLEANUP IN BOTH SESSIONS
   -- Oracle only rolls back the failed statement, NOT the whole transaction!
   -- In Session 1: ROLLBACK;
   -- In Session 2: ROLLBACK;
*/
