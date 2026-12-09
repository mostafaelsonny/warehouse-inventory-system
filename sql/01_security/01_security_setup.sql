-- ==============================================================================
-- File: sql/01_security/01_security_setup.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Yousef (Security Engineer & DBA)
-- Branch: feature/security-setup
-- Trello Task: DB-07
-- Description: Creates role, manager user, and application users (User 1 & User 2)
--              in Oracle PDB (FREEPDB1) per General Rules Section 2.
-- ==============================================================================

-- 1. Connect to PDB as SYSDBA
-- CONN sys/password@localhost:1521/FREEPDB1 AS SYSDBA;

PROMPT [01_SECURITY] Initializing PDB Security & Roles...

-- Drop existing project users/role safely if needed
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

-- Step 2: Manager creates USER1 (Object Owner) and USER2 (Data Entry)
-- (In separate session: CONN manager_user/Mgr_Pass1234@localhost:1521/FREEPDB1)
CREATE USER user1 IDENTIFIED BY User1_Pass1234
    DEFAULT TABLESPACE USERS
    TEMPORARY TABLESPACE TEMP
    QUOTA UNLIMITED ON USERS;

-- DIRECT GRANTS to USER1 (Required for PL/SQL compilation per Section 4 & General Rules §2)
GRANT CREATE SESSION WITH ADMIN OPTION TO user1;
GRANT CREATE TABLE TO user1;
GRANT CREATE SEQUENCE TO user1;
GRANT CREATE VIEW TO user1;
GRANT CREATE PROCEDURE TO user1;
GRANT CREATE TRIGGER TO user1;

CREATE USER user2 IDENTIFIED BY User2_Pass1234
    DEFAULT TABLESPACE USERS
    TEMPORARY TABLESPACE TEMP
    QUOTA 50M ON USERS;

-- Step 3: USER1 grants CREATE SESSION to USER2 (using ADMIN OPTION from Step 2)
-- (In User 1 session: GRANT CREATE SESSION TO user2;)
GRANT CREATE SESSION TO user2;

-- Step 4: After USER1 creates tables & procedure (DB-08, DB-13), USER1 grants to USER2:
--   GRANT SELECT ON user1.items TO user2 WITH GRANT OPTION;
--   GRANT SELECT ON user1.suppliers TO user2;
--   GRANT SELECT, INSERT, UPDATE ON user1.shipments TO user2;
--   GRANT UPDATE ON user1.items TO user2; -- Required for Part (j) deadlock demo
--   GRANT EXECUTE ON user1.register_shipment TO user2;

PROMPT [01_SECURITY] Users and roles configured successfully!
