-- ==============================================================================
-- File: sql/01_security/01_security_setup.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Yousef (Security Engineer & DBA)
-- Trello Task: DB-07
-- Description: Creates roles, manager user, and application users (User 1 & User 2)
--              in the Oracle PDB (FREEPDB1) with appropriate quotas and privileges.
-- ==============================================================================

-- 1. Connect to PDB as SYSDBA
-- CONN sys/password@localhost:1521/FREEPDB1 AS SYSDBA;

PROMPT [01_SECURITY] Initializing PDB Security & Roles...

-- Drop existing test users safely if needed
BEGIN
    FOR u IN (SELECT username FROM all_users WHERE username IN ('USER1', 'USER2', 'WAREHOUSE_MGR')) LOOP
        EXECUTE IMMEDIATE 'DROP USER ' || u.username || ' CASCADE';
    END LOOP;
EXCEPTION
    WHEN OTHERS THEN NULL;
END;
/

-- Create Manager Role with Admin privileges
CREATE ROLE manager_role;
GRANT CREATE SESSION, CREATE USER, ALTER USER, GRANT ANY PRIVILEGE TO manager_role;
GRANT SELECT ON sys.v_$session TO manager_role;
GRANT SELECT ON sys.v_$lock TO manager_role;

-- Create Warehouse Manager
CREATE USER warehouse_mgr IDENTIFIED BY Mgr_Pass1234
    DEFAULT TABLESPACE USERS
    TEMPORARY TABLESPACE TEMP
    QUOTA UNLIMITED ON USERS;

GRANT manager_role TO warehouse_mgr WITH ADMIN OPTION;
GRANT CREATE SESSION TO warehouse_mgr WITH ADMIN OPTION;

-- Create User 1 (Schema Owner)
CREATE USER user1 IDENTIFIED BY User1_Pass1234
    DEFAULT TABLESPACE USERS
    TEMPORARY TABLESPACE TEMP
    QUOTA UNLIMITED ON USERS;

-- DIRECT GRANTS to User 1 (Required for PL/SQL compilation per Section 4)
GRANT CREATE SESSION TO user1 WITH ADMIN OPTION;
GRANT CREATE TABLE TO user1;
GRANT CREATE SEQUENCE TO user1;
GRANT CREATE VIEW TO user1;
GRANT CREATE PROCEDURE TO user1;
GRANT CREATE TRIGGER TO user1;

-- Create User 2 (Data Operator)
CREATE USER user2 IDENTIFIED BY User2_Pass1234
    DEFAULT TABLESPACE USERS
    TEMPORARY TABLESPACE TEMP
    QUOTA 50M ON USERS;

GRANT CREATE SESSION TO user2;

PROMPT [01_SECURITY] Users and roles configured successfully!
