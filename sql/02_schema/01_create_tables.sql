-- ==============================================================================
-- File: sql/02_schema/01_create_tables.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Monzer (Database Design and SQL Engineer)
-- Branch: feature/schema-tables
-- Trello Task: DB-08
-- Description: DDL script executed by USER1 creating ITEMS, SUPPLIERS, SHIPMENTS
--              with exact names/types per General Rules Section 3 and Project 14:
--              - Suppliers.Phone VARCHAR2(20)
--              - Money columns (UnitCost, TotalCost) NUMBER(10,2)
--              - Shipments.ShipDate DATE DEFAULT SYSDATE
-- ==============================================================================

PROMPT [02_SCHEMA] Creating Relational Schema Tables as USER1...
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
    -- Keep a DB-08-only rebuild clean even after DB-09 has run.
    drop_if_exists('DROP TABLE shipments_log CASCADE CONSTRAINTS');
    drop_if_exists('DROP TABLE shipments CASCADE CONSTRAINTS');
    drop_if_exists('DROP TABLE items CASCADE CONSTRAINTS');
    drop_if_exists('DROP TABLE suppliers CASCADE CONSTRAINTS');
    drop_if_exists('DROP SEQUENCE seq_shipments_log');
    drop_if_exists('DROP SEQUENCE seq_items');
    drop_if_exists('DROP SEQUENCE seq_suppliers');
    drop_if_exists('DROP SEQUENCE seq_shipments');
END;
/

-- Sequences for Primary Keys
CREATE SEQUENCE seq_items START WITH 101 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_suppliers START WITH 201 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_shipments START WITH 1001 INCREMENT BY 1 NOCACHE;

-- 1. ITEMS Table
CREATE TABLE items (
    itemid          NUMBER(10)          NOT NULL,
    name            VARCHAR2(100)       NOT NULL,
    category        VARCHAR2(50)        NOT NULL,
    unitcost        NUMBER(10,2)        DEFAULT 0.00 NOT NULL,
    stockquantity   NUMBER(10)          DEFAULT 0 NOT NULL,
    isdiscontinued  NUMBER(1)           DEFAULT 0 NOT NULL,
    CONSTRAINT pk_items PRIMARY KEY (itemid),
    CONSTRAINT chk_items_cost CHECK (unitcost >= 0),
    CONSTRAINT chk_items_stock CHECK (stockquantity >= 0),
    CONSTRAINT chk_items_discontinued CHECK (isdiscontinued IN (0, 1))
);

-- 2. SUPPLIERS Table
CREATE TABLE suppliers (
    supplierid      NUMBER(10)          NOT NULL,
    name            VARCHAR2(100)       NOT NULL,
    phone           VARCHAR2(20)        NOT NULL,
    CONSTRAINT pk_suppliers PRIMARY KEY (supplierid),
    CONSTRAINT uq_suppliers_phone UNIQUE (phone)
);

-- 3. SHIPMENTS Table (Transaction Table)
CREATE TABLE shipments (
    shipmentid      NUMBER(10)          NOT NULL,
    itemid          NUMBER(10)          NOT NULL,
    supplierid      NUMBER(10)          NOT NULL,
    shipdate        DATE                DEFAULT SYSDATE NOT NULL,
    quantity        NUMBER(10)          NOT NULL,
    totalcost       NUMBER(10,2)        NOT NULL,
    CONSTRAINT pk_shipments PRIMARY KEY (shipmentid),
    CONSTRAINT fk_shipments_item FOREIGN KEY (itemid) REFERENCES items (itemid),
    CONSTRAINT fk_shipments_supplier FOREIGN KEY (supplierid) REFERENCES suppliers (supplierid),
    CONSTRAINT chk_shipments_qty CHECK (quantity > 0),
    CONSTRAINT chk_shipments_cost CHECK (totalcost >= 0)
);

-- Performance B-Tree Indexes on Foreign Keys and Search Columns
CREATE INDEX idx_shipments_itemid ON shipments (itemid);
CREATE INDEX idx_shipments_supplierid ON shipments (supplierid);
CREATE INDEX idx_shipments_date ON shipments (shipdate);
CREATE INDEX idx_items_category ON items (category);

PROMPT [02_SCHEMA] Verifying six constraint rejections...
DECLARE
    PROCEDURE expect_ora(p_code NUMBER, p_label VARCHAR2, p_sql VARCHAR2) IS
    BEGIN
        EXECUTE IMMEDIATE p_sql;
        RAISE_APPLICATION_ERROR(-20098, p_label || ': the constraint accepted the row.');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20098 THEN
                RAISE;
            ELSIF SQLCODE <> p_code THEN
                RAISE_APPLICATION_ERROR(
                    -20097,
                    p_label || ': expected ' || p_code || ', got ' || SQLCODE || ' ' || SQLERRM
                );
            END IF;
            DBMS_OUTPUT.PUT_LINE('[PASS] ' || p_label || ' rejected the row with ' || p_code || '.');
    END expect_ora;
BEGIN
    -- Literal IDs avoid consuming sequence values used by the seed data and tests.
    EXECUTE IMMEDIATE 'INSERT INTO suppliers (supplierid, name, phone) VALUES (9005, ''Probe Supplier'', ''+20-100-000-0001'')';
    EXECUTE IMMEDIATE 'INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued) VALUES (9007, ''Probe Item'', ''Test'', 1, 1, 0)';

    expect_ora(-2290, 'chk_items_cost (unitcost = -50)',
        'INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued) VALUES (9001, ''P'', ''Test'', -50, 1, 0)');
    expect_ora(-2290, 'chk_items_stock (stockquantity = -1)',
        'INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued) VALUES (9002, ''P'', ''Test'', 1, -1, 0)');
    expect_ora(-2290, 'chk_items_discontinued (isdiscontinued = 2)',
        'INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued) VALUES (9003, ''P'', ''Test'', 1, 1, 2)');
    expect_ora(-2290, 'chk_shipments_qty (quantity = 0)',
        'INSERT INTO shipments (shipmentid, itemid, supplierid, quantity, totalcost) VALUES (9004, 9007, 9005, 0, 10)');
    expect_ora(-2291, 'fk_shipments_item (itemid 99999)',
        'INSERT INTO shipments (shipmentid, itemid, supplierid, quantity, totalcost) VALUES (9008, 99999, 9005, 1, 10)');
    expect_ora(-1, 'uq_suppliers_phone (duplicate phone)',
        'INSERT INTO suppliers (supplierid, name, phone) VALUES (9006, ''P2'', ''+20-100-000-0001'')');
END;
/

PROMPT [02_SCHEMA] Dictionary verification as USER1...
PROMPT === TABLES ===
SELECT table_name
FROM user_tables
ORDER BY table_name;

PROMPT === SEQUENCES (LAST_NUMBER must remain 101 / 201 / 1001) ===
SELECT sequence_name, last_number
FROM user_sequences
ORDER BY sequence_name;

PROMPT === CONSTRAINTS (all eleven must be ENABLED) ===
SELECT table_name, constraint_name, constraint_type, status
FROM user_constraints
WHERE table_name IN ('ITEMS', 'SUPPLIERS', 'SHIPMENTS')
  AND constraint_name NOT LIKE 'SYS_%'
ORDER BY table_name, constraint_name;

PROMPT === INDEXES ===
SELECT index_name, table_name
FROM user_indexes
WHERE table_name IN ('ITEMS', 'SUPPLIERS', 'SHIPMENTS')
ORDER BY table_name, index_name;

ROLLBACK;
PROMPT [02_SCHEMA] Constraint probes complete: six rejections verified, no rows kept.

PROMPT [02_SCHEMA] Tables, sequences, and indexes created successfully!
