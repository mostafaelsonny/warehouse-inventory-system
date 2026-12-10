-- ==============================================================================
-- File: sql/02_schema/02_create_log_table_and_trigger.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Monzer (Database Design and SQL Engineer)
-- Branch: feature/schema-tables
-- Trello Task: DB-09
-- Description: Creates SHIPMENTS_LOG auditing table and row-level trigger
--              TRG_SHIPMENTS_LOG firing AFTER INSERT OR UPDATE on SHIPMENTS (Part k).
-- ==============================================================================

PROMPT [02_SCHEMA] Creating Audit Table and Trigger...
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK;
SET SERVEROUTPUT ON SIZE UNLIMITED;
SET LINESIZE 200;
SET PAGESIZE 100;

-- Drop each object independently; only "not found" errors are safe to ignore.
DECLARE
    PROCEDURE drop_if_exists(p_statement VARCHAR2) IS
    BEGIN
        EXECUTE IMMEDIATE p_statement;
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE NOT IN (-942, -2289) THEN
                RAISE;
            END IF;
    END drop_if_exists;
BEGIN
    drop_if_exists('DROP TABLE shipments_log CASCADE CONSTRAINTS');
    drop_if_exists('DROP SEQUENCE seq_shipments_log');
END;
/

CREATE SEQUENCE seq_shipments_log START WITH 1 INCREMENT BY 1 NOCACHE;

-- Audit Table (Matches General Rules Section 4)
CREATE TABLE shipments_log (
    logid           NUMBER(10)          NOT NULL,
    shipmentid      NUMBER(10)          NOT NULL,
    actiontype      VARCHAR2(10)        NOT NULL,
    actiontime      TIMESTAMP           DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT pk_shipments_log PRIMARY KEY (logid),
    CONSTRAINT chk_log_action CHECK (actiontype IN ('INSERT', 'UPDATE'))
);

-- Row-Level Trigger on SHIPMENTS
CREATE OR REPLACE TRIGGER trg_shipments_log
AFTER INSERT OR UPDATE ON shipments
FOR EACH ROW
DECLARE
    v_action VARCHAR2(10);
BEGIN
    IF INSERTING THEN
        v_action := 'INSERT';
    ELSIF UPDATING THEN
        v_action := 'UPDATE';
    END IF;

    INSERT INTO shipments_log (logid, shipmentid, actiontype, actiontime)
    VALUES (seq_shipments_log.NEXTVAL, :NEW.shipmentid, v_action, SYSTIMESTAMP);
END trg_shipments_log;
/

PROMPT === TRG_SHIPMENTS_LOG status and triggering events ===
SELECT t.trigger_name, t.status, t.triggering_event, o.status AS object_status
FROM user_triggers t
JOIN user_objects o
  ON o.object_name = t.trigger_name
 AND o.object_type = 'TRIGGER'
WHERE t.trigger_name = 'TRG_SHIPMENTS_LOG';

PROMPT === CHK_LOG_ACTION definition and status ===
SELECT constraint_name, constraint_type, search_condition, status
FROM user_constraints
WHERE table_name = 'SHIPMENTS_LOG'
  AND constraint_name = 'CHK_LOG_ACTION';

PROMPT === CHK_LOG_ACTION must reject actiontype = DELETE ===
DECLARE
BEGIN
    -- Use a literal log ID; a rejected row must not consume SEQ_SHIPMENTS_LOG.NEXTVAL.
    INSERT INTO shipments_log (logid, shipmentid, actiontype, actiontime)
    VALUES (999999, 1001, 'DELETE', SYSTIMESTAMP);

    RAISE_APPLICATION_ERROR(-20097, 'CHK_LOG_ACTION accepted actiontype = DELETE.');
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -20097 THEN
            RAISE;
        ELSIF SQLCODE <> -2290 THEN
            RAISE_APPLICATION_ERROR(
                -20096,
                'Expected ORA-02290, got ' || SQLCODE || ' ' || SQLERRM
            );
        END IF;
        DBMS_OUTPUT.PUT_LINE('[PASS] CHK_LOG_ACTION rejected actiontype = DELETE with ORA-02290.');
END;
/

PROMPT === SEQ_SHIPMENTS_LOG remains at its initial value ===
SELECT sequence_name, last_number
FROM user_sequences
WHERE sequence_name = 'SEQ_SHIPMENTS_LOG';

ROLLBACK;
PROMPT [02_SCHEMA] Audit table and trigger compiled successfully!
