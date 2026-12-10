/*==============================================================================
  File     : sql/09_admin_audit/session_profiling.sql
  Project  : Warehouse Inventory System (Project 14)
  Branch   : feature/security-setup
  Trello   : DB-16

  Purpose  : Profile MANAGER_USER's current session and audit USER1's schema
             dictionary, including object validity.
  Run      : From SQL*Plus in FREEPDB1, or invoke from the repository root.
==============================================================================*/

SET ECHO OFF
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 100
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

DEFINE conn     = "localhost:1521/FREEPDB1"
DEFINE mgr_pwd  = "Mgr_Pass1234"
DEFINE u1_pwd   = "User1_Pass1234"

COLUMN username FORMAT A15
COLUMN object_name FORMAT A32
COLUMN object_type FORMAT A15
COLUMN status FORMAT A10
COLUMN table_name FORMAT A24
COLUMN constraint_name FORMAT A32

PROMPT === MANAGER_USER session from V$SESSION ===
CONNECT manager_user/"&mgr_pwd"@&conn
SELECT username, sid, serial#
FROM   v$session
WHERE  sid = SYS_CONTEXT('USERENV', 'SID');

PROMPT === USER1 tables ===
CONNECT user1/"&u1_pwd"@&conn
SELECT table_name FROM user_tables ORDER BY table_name;

PROMPT === USER1 constraints ===
SELECT constraint_name, constraint_type, table_name, status
FROM   user_constraints
ORDER  BY table_name, constraint_name;

PROMPT === USER1 objects and status ===
SELECT object_name, object_type, status
FROM   user_objects
WHERE  object_type IN ('TABLE','SEQUENCE','VIEW','FUNCTION','PROCEDURE','TRIGGER')
ORDER  BY object_type, object_name;

PROMPT === Object validity audit (expect every row VALID) ===
SELECT object_type,
       COUNT(*) AS total,
       SUM(CASE WHEN status = 'VALID' THEN 1 ELSE 0 END) AS valid
FROM   user_objects
WHERE  object_type IN ('TABLE','SEQUENCE','VIEW','FUNCTION','PROCEDURE','TRIGGER')
GROUP  BY object_type
ORDER  BY object_type;

PROMPT [DB16_AUDIT] Dictionary and object validity audit complete.
