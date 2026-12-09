-- ==============================================================================
-- File: sql/01_security/01_security_setup.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Yousef (Security Engineer & DBA)
-- Branch: feature/security-setup
-- Trello Task: DB-07
-- Description: Executes General Rules Section 2 Steps 1-3 strictly across roles:
--              Step 1 (PDB SYSDBA): Creates MANAGER_ROLE and MANAGER_USER
--              Step 2 (MANAGER_USER): Creates USER1 & USER2 + direct grants/quota
--              Step 3 (USER1): Grants CREATE SESSION to USER2
-- ==============================================================================

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK;

PROMPT [01_SECURITY] Step 1 (SYSDBA on FREEPDB1): Creating MANAGER_ROLE and MANAGER_USER...

-- Precondition: Run this script while connected to FREEPDB1 as SYSDBA:
--   CONN sys/<password>@localhost:1521/FREEPDB1 AS SYSDBA

-- Drop existing project users/role safely if re-running
BEGIN
    FOR u IN (SELECT username FROM all_users WHERE username IN ('USER1', 'USER2', 'MANAGER_USER')) LOOP
        EXECUTE IMMEDIATE 'DROP USER ' || u.username || ' CASCADE';
    END LOOP;
    EXECUTE IMMEDIATE 'DROP ROLE manager_role';
EXCEPTION
    WHEN OTHERS THEN NULL;
END;
/

-- Step 1: DBA creates MANAGER_USER and MANAGER_ROLE
CREATE ROLE manager_role;
GRANT CREATE SESSION, CREATE USER, ALTER USER, GRANT ANY PRIVILEGE TO manager_role;
GRANT SELECT ON sys.v_$session TO manager_role;
GRANT SELECT ON sys.v_$lock TO manager_role;

CREATE USER manager_user IDENTIFIED BY Mgr_Pass1234
    DEFAULT TABLESPACE USERS
    TEMPORARY TABLESPACE TEMP
    QUOTA UNLIMITED ON USERS;

GRANT manager_role TO manager_user;
ALTER USER manager_user DEFAULT ROLE ALL;

-- Step 2: Switch session to MANAGER_USER to create USER1 & USER2 (General Rules §2)
PROMPT [01_SECURITY] Step 2: Connecting as MANAGER_USER to create USER1 and USER2...
SET ECHO OFF;
CONNECT manager_user/Mgr_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON;

CREATE USER user1 IDENTIFIED BY User1_Pass1234
    DEFAULT TABLESPACE USERS
    TEMPORARY TABLESPACE TEMP
    QUOTA UNLIMITED ON USERS;

-- DIRECT GRANTS to USER1 (Required for PL/SQL compilation per Section 4 & General Rules §2)
GRANT CREATE SESSION TO user1 WITH ADMIN OPTION;
GRANT CREATE TABLE TO user1;
GRANT CREATE SEQUENCE TO user1;
GRANT CREATE VIEW TO user1;
GRANT CREATE PROCEDURE TO user1;
GRANT CREATE TRIGGER TO user1;

CREATE USER user2 IDENTIFIED BY User2_Pass1234
    DEFAULT TABLESPACE USERS
    TEMPORARY TABLESPACE TEMP
    QUOTA 50M ON USERS;

-- Step 3: Switch session to USER1 and grant CREATE SESSION to USER2 (using ADMIN OPTION)
PROMPT [01_SECURITY] Step 3: Connecting as USER1 to grant CREATE SESSION to USER2...
SET ECHO OFF;
CONNECT user1/User1_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON;

GRANT CREATE SESSION TO user2;

PROMPT [01_SECURITY] Security hierarchy configured cleanly under USER1!
