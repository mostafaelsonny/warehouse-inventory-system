-- ==============================================================================
-- File: sql/08_concurrency/01_row_level_blocking_demo.sql
-- Project: Warehouse Inventory System (Project 14)
-- Trello Task: DB-22 (Part i)
-- Session: C - MANAGER_USER monitor
--
-- Run this file in Terminal C only after USER2's UPDATE is waiting.
-- Run the USER1 and USER2 companion files in separate SQL*Plus sessions.
-- ==============================================================================
SET ECHO ON
SET FEEDBACK ON
SET PAGESIZE 50
SET LINESIZE 200
SET VERIFY OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

COLUMN username FORMAT A12
COLUMN event FORMAT A38
COLUMN session_role FORMAT A14

SET ECHO OFF
CONNECT manager_user/Mgr_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON
SHOW USER
SHOW CON_NAME

PROMPT [DB-22] Waiting session and blocking session on SHIPMENTS:
SELECT s.username,
       s.sid,
       s.serial#,
       s.event,
       s.blocking_session,
       CASE
           WHEN s.blocking_session IS NOT NULL THEN 'WAITING'
           WHEN s.sid IN (
               SELECT blocking_session
               FROM v$session
               WHERE blocking_session IS NOT NULL
           ) THEN 'BLOCKER'
           ELSE 'ACTIVE'
       END AS session_role
FROM v$session s
WHERE s.username IN ('USER1', 'USER2')
ORDER BY s.username, s.sid;
