/*==============================================================================
  File     : sql/01_security/privilege_verification.sql
  Project  : Warehouse Inventory System (Project 14)
  Branch   : feature/security-setup
  Author   : Yousef (Database Security Engineer)
  Trello   : DB-07

  Purpose  : Data-dictionary queries that PROVE the privileges granted by
             01_security_setup.sql. Include the output in the report.

  What to look for:
    - ADMIN_OPTION = 'YES'  -> CREATE SESSION held by USER1
    - GRANTABLE    = 'YES'  -> SELECT on ITEMS held by USER2 (and made by USER1)

Run AFTER `run_all.sql` completes. It verifies grants, then demonstrates Part (c)
by changing USER2's password and lock state through MANAGER_USER. Edit the DEFINE
lines first. Run only in the project development PDB.
==============================================================================*/

SET ECHO OFF
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 100
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

DEFINE conn     = "localhost:1521/FREEPDB1"
DEFINE sys_pwd  = "CHANGE_ME_SYS_PASSWORD"
DEFINE mgr_pwd  = "Mgr_Pass1234"
DEFINE u1_pwd   = "User1_Pass1234"
DEFINE u2_pwd   = "User2_Pass1234"
DEFINE u2_new   = "User2_Pass5678"

COLUMN grantee       FORMAT A15
COLUMN privilege     FORMAT A22
COLUMN granted_role  FORMAT A15
COLUMN owner         FORMAT A8
COLUMN table_name    FORMAT A20
COLUMN grantor       FORMAT A8
COLUMN username      FORMAT A15
COLUMN account_status FORMAT A15

/*==============================================================================
  PART A - As DBA (SYS as SYSDBA): DBA_* views
==============================================================================*/
SET ECHO OFF
CONNECT sys/"&sys_pwd"@&conn AS SYSDBA
SET ECHO ON
SHOW CON_NAME

PROMPT === A1. Accounts created for the project (and that USER2 is not locked) ===
SELECT username, account_status, default_tablespace
FROM   dba_users
WHERE  username IN ('MANAGER_USER', 'USER1', 'USER2')
ORDER  BY username;

PROMPT === A2. Role granted to the Manager (ADMIN_OPTION column) ===
SELECT grantee, granted_role, admin_option, default_role
FROM   dba_role_privs
WHERE  grantee = 'MANAGER_USER';

PROMPT === A3. System privileges of the role and of the users ===
PROMPT     (expect ADMIN_OPTION = YES for USER1 / CREATE SESSION)
SELECT grantee, privilege, admin_option
FROM   dba_sys_privs
WHERE  grantee IN ('MANAGER_ROLE', 'USER1', 'USER2')
ORDER  BY grantee, privilege;

PROMPT === A4. Object privileges (expect GRANTABLE = YES for SELECT on ITEMS) ===
SELECT grantee, owner, table_name, privilege, grantable, grantor
FROM   dba_tab_privs
WHERE  grantee IN ('MANAGER_ROLE', 'USER2')
ORDER  BY grantee, table_name, privilege;

PROMPT === A5. Proof that USER1 has NO role-based privileges (direct grants only) ===
PROMPT     (expect: no rows)
SELECT grantee, granted_role
FROM   dba_role_privs
WHERE  grantee = 'USER1';

/*==============================================================================
  PART B - As USER1: USER_* views
==============================================================================*/
SET ECHO OFF
CONNECT user1/"&u1_pwd"@&conn
SET ECHO ON

PROMPT === B0. Verify USER1 can create and drop a table ===
CREATE TABLE db07_user1_ddl_test (id NUMBER PRIMARY KEY);
DROP TABLE db07_user1_ddl_test PURGE;

PROMPT === B1. System privileges held by USER1 (ADMIN_OPTION) ===
SELECT username, privilege, admin_option
FROM   user_sys_privs
ORDER  BY privilege;

PROMPT === B2. Object privileges USER1 has GRANTED (expect GRANTABLE = YES on ITEMS) ===
SELECT grantee, table_name, privilege, grantable
FROM   user_tab_privs_made
ORDER  BY grantee, table_name, privilege;

/*==============================================================================
  PART C - As USER2: what was received
==============================================================================*/
SET ECHO OFF
CONNECT user2/"&u2_pwd"@&conn
SET ECHO ON

PROMPT === C1. System privileges held by USER2 (ADMIN_OPTION should be NO) ===
SELECT username, privilege, admin_option
FROM   user_sys_privs
ORDER  BY privilege;

PROMPT === C2. Object privileges USER2 RECEIVED (expect GRANTABLE = YES on ITEMS) ===
SELECT owner, table_name, privilege, grantable, grantor
FROM   user_tab_privs_recd
ORDER  BY table_name, privilege;

/*==============================================================================
  PART D - As MANAGER: Part (c) check
==============================================================================*/
SET ECHO OFF
CONNECT manager_user/"&mgr_pwd"@&conn
SET ECHO ON

PROMPT === D1. Part (c): Manager modifies USER2 and leaves the account unlocked ===
SET ECHO OFF
ALTER USER user2 IDENTIFIED BY "&u2_new";
ALTER USER user2 ACCOUNT LOCK;
ALTER USER user2 ACCOUNT UNLOCK;
SET ECHO ON

PROMPT === D2. Current session of the Manager: username, SID, SERIAL# ===
SELECT username, sid, serial#
FROM   v$session
WHERE  sid = SYS_CONTEXT('USERENV', 'SID');

SET ECHO OFF
CONNECT sys/"&sys_pwd"@&conn AS SYSDBA
SET ECHO ON
PROMPT === D3. Confirm USER2 is OPEN after the Manager's change ===
SELECT username, account_status
FROM   dba_users
WHERE  username = 'USER2';

SET ECHO OFF
CONNECT user2/"&u2_new"@&conn
SET ECHO ON
PROMPT === E1. Confirm USER2 can connect after the password change ===
SELECT USER AS username FROM dual;
