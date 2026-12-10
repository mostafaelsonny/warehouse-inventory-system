/*==============================================================================
  File     : sql/09_admin_audit/alter_user_audit.sql
  Project  : Warehouse Inventory System (Project 14)
  Branch   : feature/security-setup
  Trello   : DB-16

  Purpose  : Demonstrate MANAGER_USER altering USER2 without changing the
             password expected by the seed data, tests, and concurrency demos.
  Run      : From SQL*Plus in FREEPDB1, or invoke from the repository root.
==============================================================================*/

SET ECHO OFF
SET VERIFY OFF
SET SERVEROUTPUT ON
SET LINESIZE 200
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

DEFINE conn     = "localhost:1521/FREEPDB1"
DEFINE mgr_pwd  = "Mgr_Pass1234"
DEFINE u2_pwd   = "User2_Pass1234"

PROMPT === Part (c): Manager adjusts USER2's quota (password unchanged) ===
CONNECT manager_user/"&mgr_pwd"@&conn
ALTER USER user2 QUOTA 25M ON USERS;

PROMPT === Manager session: USERNAME, SID, SERIAL# ===
SELECT username, sid, serial#
FROM   v$session
WHERE  sid = SYS_CONTEXT('USERENV', 'SID');

PROMPT === Verify USER2 remains OPEN by reconnecting with the shared password ===
CONNECT user2/"&u2_pwd"@&conn
SELECT USER AS username FROM dual;

PROMPT [DB16_ALTER_USER] USER2 can connect; the pipeline password is unchanged.
