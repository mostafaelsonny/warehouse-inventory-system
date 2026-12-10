-- ==============================================================================
-- File: sql/08_concurrency/01_row_level_blocking_demo.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Members: Mostafa (Session A Lead) and Yousef (Monitor / Session B)
-- Branch: feature/integration-pipeline
-- Trello Task: DB-22
-- Description: Interactive guide for demonstrating Oracle Row-Level Blocking on
--              SHIPMENTS between User 1 and User 2, monitored by Session C (Part i).
-- ==============================================================================

PROMPT ==============================================================================
PROMPT [08_CONCURRENCY] Part (i): Row-Level Blocking Demo on SHIPMENTS
PROMPT ==============================================================================

/*
-- INSTRUCTIONS FOR LIVE DEMO (General Rules Section 5 and Project 14 Part i):
-- Open 3 separate SQL*Plus / SQL Developer sessions connecting to FREEPDB1.

-- SESSION A (Terminal 1 - USER1 / Blocker):
   CONN user1/User1_Pass1234@localhost:1521/FREEPDB1;
   SELECT username, SYS_CONTEXT('USERENV', 'SID') AS session_a_sid FROM user_users;

   -- Step 1: Update one row of SHIPMENTS and do NOT commit
   UPDATE shipments
   SET quantity = quantity + 2
   WHERE shipmentid = 1001;
   -- DO NOT COMMIT YET!

-- SESSION B (Terminal 2 - USER2 / Waiting Session):
   CONN user2/User2_Pass1234@localhost:1521/FREEPDB1;
   SELECT username, SYS_CONTEXT('USERENV', 'SID') AS session_b_sid FROM user_users;

   -- Step 2: Update the SAME row in USER1.SHIPMENTS
   UPDATE user1.shipments
   SET quantity = quantity + 3
   WHERE shipmentid = 1001;
   -- OBSERVE: Session B waits (enq: TX - row lock contention)!

-- SESSION C (Terminal 3 - MANAGER_USER or SYSDBA / Monitor):
   CONN manager_user/Mgr_Pass1234@localhost:1521/FREEPDB1;
   -- Show USERNAME, SID, SERIAL#, EVENT, and BLOCKING_SESSION
   SELECT
       s.username,
       s.sid,
       s.serial#,
       s.event,
       s.blocking_session,
       CASE
           WHEN s.blocking_session IS NOT NULL THEN 'WAITING SESSION'
           ELSE 'BLOCKER / ACTIVE'
       END AS session_role
   FROM v$session s
   WHERE s.username IN ('USER1', 'USER2')
     AND (s.blocking_session IS NOT NULL OR s.sid IN (SELECT blocking_session FROM v$session WHERE blocking_session IS NOT NULL));

-- STEP 4: RELEASE LOCK
   -- In Session A (USER1): Execute COMMIT; (or ROLLBACK;)
   -- Observe Session B (USER2): Immediately completes ("1 row updated.")
   -- In Session B (USER2): Execute ROLLBACK; (or COMMIT;) to leave data clean.
*/
