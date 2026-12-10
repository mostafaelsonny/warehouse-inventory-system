/*==============================================================================
  File     : sql/01_security/01_security_setup.sql
  Project  : Warehouse Inventory System (Project 14)
  Branch   : feature/security-setup
  Author   : Yousef (Database Security Engineer)
  Trello   : DB-07

  Covers   : General Rules Section 2 setup steps 1-3

  Stage 1  DBA      : create MANAGER_USER + MANAGER_ROLE
  Stage 2  MANAGER  : create USER1 / USER2, direct grants to USER1, quota
  Stage 3  USER1    : GRANT CREATE SESSION to USER2 (uses ADMIN OPTION)
  Object grants : applied by data/procedure scripts after objects exist
  Part (c)      : demonstrated separately in privilege_verification.sql

  HOW TO RUN (SQL*Plus): from the repository root, run:
      <Oracle Home>\bin\sqlplus.exe /nolog
      SQL> @sql/01_security/01_security_setup.sql
  Replace <Oracle Home> with the installed Oracle home path if sqlplus is
  not on PATH.
  IMPORTANT: everything runs inside the PDB FREEPDB1, never CDB$ROOT.
  This bootstrap drops the project's MANAGER_USER, USER1, USER2, and role
  before recreating them. Run only in the project's development PDB. Edit the
  DEFINE lines below locally. Do NOT commit real passwords to GitHub.
==============================================================================*/

SET ECHO OFF
SET VERIFY OFF
SET SERVEROUTPUT ON
SET LINESIZE 200
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- ----------------------------------------------------------------------------
-- Connection settings and (test-only) passwords
-- ----------------------------------------------------------------------------
DEFINE conn     = "localhost:1521/FREEPDB1"
DEFINE sys_pwd  = "CHANGE_ME_SYS_PASSWORD"
DEFINE mgr_pwd  = "Mgr_Pass1234"
DEFINE u1_pwd   = "User1_Pass1234"
DEFINE u2_pwd   = "User2_Pass1234"

SET ECHO OFF
CONNECT sys/"&sys_pwd"@&conn AS SYSDBA
SET ECHO ON

/*==============================================================================
  STAGE 1 - DBA (SYS as SYSDBA @ FREEPDB1)
==============================================================================*/
DECLARE
    v_container VARCHAR2(128) := SYS_CONTEXT('USERENV', 'CON_NAME');
BEGIN
    IF v_container <> 'FREEPDB1' THEN
        RAISE_APPLICATION_ERROR(-20010, 'Connect to FREEPDB1, not ' || v_container);
    END IF;
END;
/

-- Repeatable project bootstrap: remove only this project's users and role.
BEGIN
    FOR u IN (
        SELECT username
        FROM all_users
        WHERE username IN ('USER1', 'USER2', 'MANAGER_USER')
    ) LOOP
        BEGIN
            EXECUTE IMMEDIATE 'DROP USER ' || u.username || ' CASCADE';
        EXCEPTION
            WHEN OTHERS THEN
                IF SQLCODE <> -1918 THEN RAISE; END IF;
        END;
    END LOOP;

    BEGIN
        EXECUTE IMMEDIATE 'DROP ROLE manager_role';
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE <> -1919 THEN RAISE; END IF;
    END;
END;
/

-- Safety check: must print FREEPDB1 (NOT CDB$ROOT)
SHOW CON_NAME

SET ECHO OFF
CREATE USER manager_user IDENTIFIED BY "&mgr_pwd"
    DEFAULT TABLESPACE USERS
    TEMPORARY TABLESPACE TEMP
    QUOTA UNLIMITED ON USERS;
SET ECHO ON
CREATE ROLE manager_role;

-- System privileges granted to the role
GRANT CREATE SESSION        TO manager_role;
GRANT CREATE USER           TO manager_role;
GRANT ALTER USER            TO manager_role;
GRANT GRANT ANY PRIVILEGE   TO manager_role;

-- Object privilege granted to the role (needed for Part c / blocking demo)
GRANT SELECT ON sys.v_$session TO manager_role;
GRANT SELECT ON sys.v_$lock TO manager_role;

-- Give the role to the Manager
GRANT manager_role TO manager_user;
ALTER USER manager_user DEFAULT ROLE ALL;

/*==============================================================================
  STAGE 2 - MANAGER (manager_user)
  Creates USER1 (object owner) and USER2 (data entry).
  USER1 gets its privileges DIRECTLY (not through a role) because PL/SQL
  objects (procedure, trigger, views) are compiled with definer's rights and
  roles are disabled during compilation.
==============================================================================*/
SET ECHO OFF
CONNECT manager_user/"&mgr_pwd"@&conn
SET ECHO ON

SET ECHO OFF
CREATE USER user1 IDENTIFIED BY "&u1_pwd"
    DEFAULT TABLESPACE USERS
    TEMPORARY TABLESPACE TEMP
    QUOTA UNLIMITED ON USERS;
CREATE USER user2 IDENTIFIED BY "&u2_pwd"
    DEFAULT TABLESPACE USERS
    TEMPORARY TABLESPACE TEMP
    QUOTA 50M ON USERS;
SET ECHO ON

-- Direct system privileges for USER1
-- Allow USER1 to grant CREATE SESSION to USER2.
GRANT CREATE SESSION   TO user1 WITH ADMIN OPTION;
GRANT CREATE TABLE     TO user1;
GRANT CREATE SEQUENCE  TO user1;
GRANT CREATE VIEW      TO user1;
GRANT CREATE PROCEDURE TO user1;
GRANT CREATE TRIGGER   TO user1;

/*==============================================================================
  STAGE 3 - USER1
  Passes CREATE SESSION to USER2 using the ADMIN OPTION it received.
  (No WITH ADMIN OPTION here - USER2 must not be able to pass it further.)
==============================================================================*/
SET ECHO OFF
CONNECT user1/"&u1_pwd"@&conn
SET ECHO ON

GRANT CREATE SESSION TO user2;

PROMPT [01_SECURITY] USER1 and USER2 created; USER1 has granted CREATE SESSION to USER2.
PROMPT [01_SECURITY] Object grants are applied later, after their project objects exist.
