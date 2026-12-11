-- ==============================================================================
-- File: sql/08_concurrency/01_row_level_blocking_user2.sql
-- Project: Warehouse Inventory System (Oracle Database 2 Project)
-- Trello Task: DB-22 (Part i)
-- Session: B - USER2 waits for USER1's row lock
--
-- Run in Terminal B after the USER1 script is paused.
-- The UPDATE should wait until USER1 releases the lock.
-- ==============================================================================
SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

SET ECHO OFF
CONNECT user2/User2_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON
SHOW USER
SHOW CON_NAME

PROMPT [DB-22] USER2 is updating the same shipment and should wait:
UPDATE user1.shipments
SET quantity = quantity + 3
WHERE shipmentid = 1001;

PROMPT [DB-22] UPDATE resumed after USER1 released the lock.
PAUSE After capturing the resumed UPDATE, press Enter to restore the row with ROLLBACK.

ROLLBACK;
PROMPT [DB-22] USER2 rolled back; the shipment row is restored.
