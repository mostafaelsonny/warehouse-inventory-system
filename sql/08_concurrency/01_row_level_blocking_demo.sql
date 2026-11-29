-- ==============================================================================
-- File: sql/08_concurrency/01_row_level_blocking_demo.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Members: Mostafa (Session 1 Lead) & Yousef (Session 2 / Monitor)
-- Trello Task: DB-22
-- Description: Interactive guide and queries for demonstrating Oracle Row-Level
--              Locking and session blocking (Part i).
-- ==============================================================================

PROMPT ==============================================================================
PROMPT [08_CONCURRENCY] Part (i): Demonstrating Row-Level Blocking Between Sessions
PROMPT ==============================================================================

/*
-- INSTRUCTIONS FOR LIVE DEMO:
-- Open 2 separate SQL*Plus / Terminal windows connecting to FREEPDB1.

-- TERMINAL 1 (Session 1 - USER1):
   CONN user1/User1_Pass1234@localhost:1521/FREEPDB1;
   SELECT SYS_CONTEXT('USERENV', 'SID') AS session1_sid FROM dual;
   
   -- Step 1: Update Item 101 without committing (holds TX lock on row 101)
   UPDATE items
   SET stockquantity = stockquantity + 5
   WHERE itemid = 101;
   -- DO NOT COMMIT YET!

-- TERMINAL 2 (Session 2 - USER2):
   CONN user2/User2_Pass1234@localhost:1521/FREEPDB1;
   SELECT SYS_CONTEXT('USERENV', 'SID') AS session2_sid FROM dual;
   
   -- Step 2: Try to update the SAME row 101
   UPDATE user1.items
   SET stockquantity = stockquantity + 10
   WHERE itemid = 101;
   -- OBSERVE: Terminal 2 hangs in waiting state (Row-Level Blocking)!

-- TERMINAL 3 (DBA Monitor Session - SYS or WAREHOUSE_MGR):
   -- Query blocking session from V$SESSION
   SELECT 
       s.blocking_session,
       s.sid           AS waiting_session,
       s.serial#,
       s.username,
       s.wait_class,
       s.seconds_in_wait
   FROM v$session s
   WHERE s.blocking_session IS NOT NULL;

-- RESOLUTION:
   -- In Terminal 1 (Session 1): Execute COMMIT;
   -- Observe Terminal 2: Immediately resumes and prints "1 row updated."
   -- In Terminal 2: Execute COMMIT;
*/
