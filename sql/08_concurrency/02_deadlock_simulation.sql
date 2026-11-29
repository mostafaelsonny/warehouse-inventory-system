-- ==============================================================================
-- File: sql/08_concurrency/02_deadlock_simulation.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Mostafa (Team Lead) & Monzer
-- Trello Task: DB-23
-- Description: Interactive guide demonstrating cross-dependency deadlock simulation
--              triggering ORA-00060 (Part j).
-- ==============================================================================

PROMPT ==============================================================================
PROMPT [08_CONCURRENCY] Part (j): Deadlock Simulation (Triggering ORA-00060)
PROMPT ==============================================================================

/*
-- INSTRUCTIONS FOR LIVE DEADLOCK DEMO:
-- Open 2 separate Terminal sessions connecting to FREEPDB1.

-- STEP 1: Session 1 (User 1) locks Row 101
   CONN user1/User1_Pass1234@localhost:1521/FREEPDB1;
   UPDATE items SET stockquantity = stockquantity + 1 WHERE itemid = 101;
   -- DO NOT COMMIT!

-- STEP 2: Session 2 (User 2) locks Row 102
   CONN user2/User2_Pass1234@localhost:1521/FREEPDB1;
   UPDATE user1.items SET stockquantity = stockquantity + 1 WHERE itemid = 102;
   -- DO NOT COMMIT!

-- STEP 3: Session 1 requests Row 102 (Held by Session 2)
   -- In Session 1 Terminal:
   UPDATE items SET stockquantity = stockquantity + 1 WHERE itemid = 102;
   -- Session 1 enters wait state...

-- STEP 4: Session 2 requests Row 101 (Held by Session 1) -> CREATES CIRCULAR WAIT!
   -- In Session 2 Terminal:
   UPDATE user1.items SET stockquantity = stockquantity + 1 WHERE itemid = 101;

-- EXPECTED RESULT:
   -- Oracle background deadlock detector notices the circular dependency within seconds.
   -- One of the sessions is selected as the victim and receives:
   -- ORA-00060: deadlock detected while waiting for resource
   
-- CLEANUP:
   -- In the session that received ORA-00060: ROLLBACK;
   -- In the other session: COMMIT;
*/
