-- ==============================================================================
-- File: sql/02_schema/02_create_log_table_and_trigger.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Monzer (Database Design & SQL Engineer)
-- Trello Task: DB-09
-- Description: Creates SHIPMENTS_LOG auditing table and the row-level trigger
--              TRG_SHIPMENTS_LOG firing AFTER INSERT OR UPDATE on SHIPMENTS (Part b).
-- ==============================================================================

PROMPT [02_SCHEMA] Creating Audit Table and Trigger...

-- Drop log table if exists
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE shipments_log CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_shipments_log';
EXCEPTION
    WHEN OTHERS THEN NULL;
END;
/

CREATE SEQUENCE seq_shipments_log START WITH 1 INCREMENT BY 1 NOCACHE;

-- Audit Table
CREATE TABLE shipments_log (
    logid           NUMBER(10)          NOT NULL,
    shipmentid      NUMBER(10)          NOT NULL,
    actiontype      VARCHAR2(10)        NOT NULL,
    actiontime      TIMESTAMP           DEFAULT SYSTIMESTAMP NOT NULL,
    performed_by    VARCHAR2(50)        DEFAULT USER NOT NULL,
    CONSTRAINT pk_shipments_log PRIMARY KEY (logid),
    CONSTRAINT chk_log_action CHECK (actiontype IN ('INSERT', 'UPDATE', 'DELETE'))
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

    INSERT INTO shipments_log (logid, shipmentid, actiontype, actiontime, performed_by)
    VALUES (seq_shipments_log.NEXTVAL, :NEW.shipmentid, v_action, SYSTIMESTAMP, USER);
END trg_shipments_log;
/

PROMPT [02_SCHEMA] Audit table and trigger compiled successfully!
