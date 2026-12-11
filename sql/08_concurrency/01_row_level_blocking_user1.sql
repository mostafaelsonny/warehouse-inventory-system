-- ==============================================================================
-- File: sql/08_concurrency/01_row_level_blocking_user1.sql
-- Project: Warehouse Inventory System (Oracle Database 2 Project)
-- Trello Task: DB-22 (Part i)
-- Session: A - USER1 holds the row lock
--
-- Run in Terminal A. Leave this script paused after the UPDATE.
-- Start USER2 and capture the monitor output before pressing Enter here.
-- ==============================================================================
SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

SET ECHO OFF
CONNECT user1/User1_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON
SHOW USER
SHOW CON_NAME

PROMPT [DB-22] USER1 is updating shipment 1001 and will hold the lock:
UPDATE shipments
SET quantity = quantity + 2
WHERE shipmentid = 1001;

PROMPT [DB-22] Lock held. Start USER2, then run the Session C monitor.
PAUSE After saving the blocking evidence, press Enter to release with ROLLBACK.

ROLLBACK;
PROMPT [DB-22] USER1 rolled back; the shipment row is restored.
