-- ==============================================================================
-- File: sql/03_data/01_seed_reference_data.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Monzer (User 1 data) and Yousef (User 2 shipment inserts)
-- Branch: feature/schema-tables
-- Trello Task: DB-11
-- Description: Enforces exact General Rules Section 2 and Project 14 sequence:
--              1) USER1 inserts reference data (Suppliers and Items) + grants
--              2) USER2 connects and inserts >= 5 valid rows into SHIPMENTS
--              3) USER1 marks Item 105 as IsDiscontinued = 1 AFTER shipments load
-- ==============================================================================

PROMPT [03_DATA] Step 1 (USER1): Loading Reference Data (Suppliers and Items)...

-- Precondition: Connected as USER1 on FREEPDB1
-- 1. Suppliers Data (Loaded by User 1 - at least 5 rows)
INSERT INTO suppliers (supplierid, name, phone)
VALUES (seq_suppliers.NEXTVAL, 'Global Logistics Corp', '+20-101-111-2222');

INSERT INTO suppliers (supplierid, name, phone)
VALUES (seq_suppliers.NEXTVAL, 'Tech Supply Hub', '+20-102-222-3333');

INSERT INTO suppliers (supplierid, name, phone)
VALUES (seq_suppliers.NEXTVAL, 'Apex Industrial Parts', '+20-103-333-4444');

INSERT INTO suppliers (supplierid, name, phone)
VALUES (seq_suppliers.NEXTVAL, 'Delta Equipment Co', '+20-104-444-5555');

INSERT INTO suppliers (supplierid, name, phone)
VALUES (seq_suppliers.NEXTVAL, 'Prime Office Solutions', '+20-105-555-6666');

-- 2. Items Data (Loaded by User 1 - at least 5 rows)
-- In Stock
INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued)
VALUES (seq_items.NEXTVAL, 'Enterprise Laptop 15-inch', 'Electronics', 1200.00, 25, 0);

-- Low Stock
INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued)
VALUES (seq_items.NEXTVAL, 'Wireless Ergonomic Mouse', 'Electronics', 35.00, 15, 0);

-- In Stock
INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued)
VALUES (seq_items.NEXTVAL, 'Executive Mesh Office Chair', 'Furniture', 250.00, 30, 0);

-- Low Stock
INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued)
VALUES (seq_items.NEXTVAL, 'Standing Desk Converter 36', 'Furniture', 180.00, 8, 0);

-- Discontinued Candidate
INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued)
VALUES (seq_items.NEXTVAL, 'Legacy Dot-Matrix Printer', 'Electronics', 400.00, 5, 0);

-- In Stock
INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued)
VALUES (seq_items.NEXTVAL, 'Heavy Duty Metal Storage Rack', 'Storage', 320.00, 40, 0);

COMMIT;

-- Grant required object privileges to USER2 (including WITH GRANT OPTION and sequence access)
GRANT SELECT ON items TO user2 WITH GRANT OPTION;
GRANT SELECT ON suppliers TO user2;
GRANT SELECT, INSERT, UPDATE ON shipments TO user2;
GRANT UPDATE ON items TO user2;
GRANT SELECT ON seq_shipments TO user2;

-- 3. Historical Shipments (Executed by USER2 - at least 5 valid rows per Project 14 Rule)
PROMPT [03_DATA] Step 2 (USER2): Switching session to USER2 to insert historical shipments...
SET ECHO OFF;
CONNECT user2/User2_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON;

-- TotalCost = Quantity * UnitCost
INSERT INTO user1.shipments (shipmentid, itemid, supplierid, shipdate, quantity, totalcost)
VALUES (user1.seq_shipments.NEXTVAL, 101, 201, SYSDATE - 12, 10, 12000.00);

INSERT INTO user1.shipments (shipmentid, itemid, supplierid, shipdate, quantity, totalcost)
VALUES (user1.seq_shipments.NEXTVAL, 102, 202, SYSDATE - 9, 50, 1750.00);

INSERT INTO user1.shipments (shipmentid, itemid, supplierid, shipdate, quantity, totalcost)
VALUES (user1.seq_shipments.NEXTVAL, 103, 203, SYSDATE - 7, 12, 3000.00);

INSERT INTO user1.shipments (shipmentid, itemid, supplierid, shipdate, quantity, totalcost)
VALUES (user1.seq_shipments.NEXTVAL, 104, 204, SYSDATE - 4, 8, 1440.00);

INSERT INTO user1.shipments (shipmentid, itemid, supplierid, shipdate, quantity, totalcost)
VALUES (user1.seq_shipments.NEXTVAL, 105, 202, SYSDATE - 2, 5, 2000.00);

INSERT INTO user1.shipments (shipmentid, itemid, supplierid, shipdate, quantity, totalcost)
VALUES (user1.seq_shipments.NEXTVAL, 106, 205, SYSDATE - 1, 20, 6400.00);

COMMIT;

-- 4. Return to USER1 and mark Item 105 as Discontinued AFTER loading historical shipments
PROMPT [03_DATA] Step 3 (USER1): Marking Item 105 as discontinued...
SET ECHO OFF;
CONNECT user1/User1_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON;

UPDATE items
SET isdiscontinued = 1
WHERE itemid = 105;

COMMIT;

PROMPT [03_DATA] Seed and historical data successfully ingested!
