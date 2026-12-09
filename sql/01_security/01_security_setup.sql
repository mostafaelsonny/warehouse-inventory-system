/*==============================================================================
  File     : sql/01_security/01_security_setup.sql
  Project  : Warehouse Inventory System (Project 14) - Oracle 26ai Free
  Branch   : feature/security-setup
  Author   : Yousef (Database Security Engineer)
  Status   : DRAFT v1 (Day 1) - to be executed in Day 2 (DB-07)

  Covers   : General Rules Section 2 (steps 1-4) and Part (c)

  Stage 1  DBA      : create MANAGER_USER + MANAGER_ROLE
  Stage 2  MANAGER  : create USER1 / USER2, direct grants to USER1, quota
  Stage 3  USER1    : GRANT CREATE SESSION to USER2 (uses ADMIN OPTION)
  Stage 4  USER1    : object privileges to USER2 (run AFTER the tables and
                      the REGISTER_SHIPMENT procedure exist - ORA-00942
                      otherwise)
  Stage 5  MANAGER  : ALTER USER demonstration + V$SESSION query (Part c)

  HOW TO RUN (SQL Developer): open this file, press F5 (Run Script).
  IMPORTANT: everything runs inside the PDB FREEPDB1, never CDB$ROOT.
  Edit the DEFINE lines below. Do NOT commit real passwords to GitHub.
==============================================================================*/

SET ECHO ON
SET VERIFY OFF
SET SERVEROUTPUT ON
SET LINESIZE 200
WHENEVER SQLERROR CONTINUE

-- ----------------------------------------------------------------------------
-- Connection settings and (test-only) passwords
-- ----------------------------------------------------------------------------
DEFINE conn     = "localhost:1521/FREEPDB1"
DEFINE sys_pwd  = "CHANGE_ME_SYS_PASSWORD"
DEFINE mgr_pwd  = "Manager#123"
DEFINE u1_pwd   = "User1#123"
DEFINE u2_pwd   = "User2#123"
DEFINE u2_new   = "User2#456"

/*==============================================================================
  STAGE 1 - DBA (SYS as SYSDBA @ FREEPDB1)
  Creates the Manager account and the custom role, then grants the role.
  SYS (not SYSTEM) is used because SELECT on SYS.V_$SESSION must be granted
  by the owner of that object.
==============================================================================*/
CONNECT sys/"&sys_pwd"@&conn AS SYSDBA

-- Safety check: must print FREEPDB1 (NOT CDB$ROOT)
SHOW CON_NAME

CREATE USER manager_user IDENTIFIED BY "&mgr_pwd";
CREATE ROLE manager_role;

-- System privileges granted to the role
GRANT CREATE SESSION        TO manager_role;
GRANT CREATE USER           TO manager_role;
GRANT ALTER USER            TO manager_role;
GRANT GRANT ANY PRIVILEGE   TO manager_role;

-- Object privilege granted to the role (needed for Part c / blocking demo)
GRANT SELECT ON sys.v_$session TO manager_role;

-- Give the role to the Manager
GRANT manager_role TO manager_user;

/*==============================================================================
  STAGE 2 - MANAGER (manager_user)
  Creates USER1 (object owner) and USER2 (data entry).
  USER1 gets its privileges DIRECTLY (not through a role) because PL/SQL
  objects (procedure, trigger, views) are compiled with definer's rights and
  roles are disabled during compilation.
==============================================================================*/
CONNECT manager_user/"&mgr_pwd"@&conn

CREATE USER user1 IDENTIFIED BY "&u1_pwd";
CREATE USER user2 IDENTIFIED BY "&u2_pwd";

-- Direct system privileges for USER1
GRANT CREATE SESSION   TO user1 WITH ADMIN OPTION;   -- so USER1 can pass it on
GRANT CREATE TABLE     TO user1;
GRANT CREATE SEQUENCE  TO user1;
GRANT CREATE VIEW      TO user1;
GRANT CREATE PROCEDURE TO user1;
GRANT CREATE TRIGGER   TO user1;

-- Quota on the default tablespace (avoids ORA-01950)
ALTER USER user1 QUOTA UNLIMITED ON USERS;

/*==============================================================================
  STAGE 3 - USER1
  Passes CREATE SESSION to USER2 using the ADMIN OPTION it received.
  (No WITH ADMIN OPTION here - USER2 must not be able to pass it further.)
==============================================================================*/
CONNECT user1/"&u1_pwd"@&conn

GRANT CREATE SESSION TO user2;

/*------------------------------------------------------------------------------
  >>> Between Stage 3 and Stage 4, USER1 creates the project objects:
      ITEMS, SUPPLIERS, SHIPMENTS, SHIPMENTS_LOG, sequences, REGISTER_SHIPMENT,
      views and trigger (owned by the design engineer's scripts, Day 2+).
------------------------------------------------------------------------------*/

/*==============================================================================
  STAGE 4 - USER1 -> USER2 object privileges
  RUN ONLY AFTER the objects above exist.
==============================================================================*/
CONNECT user1/"&u1_pwd"@&conn

-- SELECT on every project table
GRANT SELECT ON items         TO user2 WITH GRANT OPTION;  -- GRANT OPTION demo
GRANT SELECT ON suppliers     TO user2;
GRANT SELECT ON shipments     TO user2;
GRANT SELECT ON shipments_log TO user2;

-- Transaction table: data entry + blocking/deadlock demos
GRANT INSERT, UPDATE ON shipments TO user2;

-- Reference table: needed for the deadlock demo (Part j)
GRANT UPDATE ON items TO user2;

-- Stored procedure
GRANT EXECUTE ON register_shipment TO user2;

-- If SHIPMENTS gets its ID from a sequence default (not an identity column),
-- USER2 also needs SELECT on that sequence. Uncomment and fix the name:
-- GRANT SELECT ON shipments_seq TO user2;

/*==============================================================================
  STAGE 5 - MANAGER : Part (c)
  ALTER USER on USER2 (password change + lock/unlock), then show the current
  session's username, SID and SERIAL#. USER2 must NOT stay locked.
==============================================================================*/
CONNECT manager_user/"&mgr_pwd"@&conn

ALTER USER user2 IDENTIFIED BY "&u2_new";
ALTER USER user2 ACCOUNT LOCK;
ALTER USER user2 ACCOUNT UNLOCK;

-- From now on USER2's password is the new one
DEFINE u2_pwd = "&u2_new"

COLUMN username FORMAT A20
SELECT username, sid, serial#
FROM   v$session
WHERE  sid = SYS_CONTEXT('USERENV', 'SID');

/*==============================================================================
  OPTIONAL - full reset to re-run the script from scratch (test environment).
  Uncomment and run as SYS in FREEPDB1.
==============================================================================*/
-- CONNECT sys/"&sys_pwd"@&conn AS SYSDBA
-- DROP USER user2        CASCADE;
-- DROP USER user1        CASCADE;
-- DROP USER manager_user CASCADE;
-- DROP ROLE manager_role;
