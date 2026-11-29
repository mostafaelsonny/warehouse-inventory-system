-- ==============================================================================
-- File: sql/02_schema/01_create_tables.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Monzer (Database Design & SQL Engineer)
-- Trello Task: DB-08
-- Description: DDL script creating ITEMS, SUPPLIERS, and SHIPMENTS tables with
--              complete primary, foreign, and check constraints per project specifications.
-- ==============================================================================

PROMPT [02_SCHEMA] Creating Relational Schema Tables...

-- Drop tables if already exist
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE shipments CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE items CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE suppliers CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_items';
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_suppliers';
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_shipments';
EXCEPTION
    WHEN OTHERS THEN NULL;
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
    created_at      TIMESTAMP           DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT pk_items PRIMARY KEY (itemid),
    CONSTRAINT chk_items_cost CHECK (unitcost >= 0),
    CONSTRAINT chk_items_stock CHECK (stockquantity >= 0),
    CONSTRAINT chk_items_discontinued CHECK (isdiscontinued IN (0, 1))
);

-- 2. SUPPLIERS Table
CREATE TABLE suppliers (
    supplierid      NUMBER(10)          NOT NULL,
    name            VARCHAR2(100)       NOT NULL,
    contactnumber   VARCHAR2(25)        NOT NULL,
    email           VARCHAR2(100),
    address         VARCHAR2(200),
    created_at      TIMESTAMP           DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT pk_suppliers PRIMARY KEY (supplierid),
    CONSTRAINT uq_suppliers_contact UNIQUE (contactnumber)
);

-- 3. SHIPMENTS Table (Transactional Table)
CREATE TABLE shipments (
    shipmentid      NUMBER(10)          NOT NULL,
    itemid          NUMBER(10)          NOT NULL,
    supplierid      NUMBER(10)          NOT NULL,
    shipmentdate    DATE                DEFAULT SYSDATE NOT NULL,
    quantity        NUMBER(10)          NOT NULL,
    totalcost       NUMBER(12,2)        NOT NULL,
    CONSTRAINT pk_shipments PRIMARY KEY (shipmentid),
    CONSTRAINT fk_shipments_item FOREIGN KEY (itemid) REFERENCES items (itemid),
    CONSTRAINT fk_shipments_supplier FOREIGN KEY (supplierid) REFERENCES suppliers (supplierid),
    CONSTRAINT chk_shipments_qty CHECK (quantity > 0),
    CONSTRAINT chk_shipments_cost CHECK (totalcost >= 0)
);

-- Performance B-Tree Indexes on Foreign Keys and Search Columns
CREATE INDEX idx_shipments_itemid ON shipments (itemid);
CREATE INDEX idx_shipments_supplierid ON shipments (supplierid);
CREATE INDEX idx_shipments_date ON shipments (shipmentdate);
CREATE INDEX idx_items_category ON items (category);

PROMPT [02_SCHEMA] Tables, sequences, and indexes created successfully!
