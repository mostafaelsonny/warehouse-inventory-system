-- ==============================================================================
-- File: sql/03_data/01_seed_reference_data.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Monzer (User 1 data loading) & Yousef (User 2 shipments)
-- Trello Task: DB-11
-- Description: Populates initial items, suppliers, historical shipments, and sets
--              one item to discontinued status (Parts a, b).
-- ==============================================================================

PROMPT [03_DATA] Ingesting Seed & Reference Data...

-- 1. Suppliers Data (Loaded by User 1)
INSERT INTO suppliers (supplierid, name, contactnumber, email, address)
VALUES (seq_suppliers.NEXTVAL, 'Global Logistics Corp', '+20-101-111-2222', 'info@globallogistics.com', 'Cairo Industrial Zone, Egypt');

INSERT INTO suppliers (supplierid, name, contactnumber, email, address)
VALUES (seq_suppliers.NEXTVAL, 'Tech Supply Hub', '+20-102-222-3333', 'sales@techsupplyhub.com', 'Smart Village, Giza, Egypt');

INSERT INTO suppliers (supplierid, name, contactnumber, email, address)
VALUES (seq_suppliers.NEXTVAL, 'Apex Industrial Parts', '+20-103-333-4444', 'contact@apexparts.com', 'Borg El Arab, Alexandria, Egypt');

INSERT INTO suppliers (supplierid, name, contactnumber, email, address)
VALUES (seq_suppliers.NEXTVAL, 'Delta Equipment Co', '+20-104-444-5555', 'support@deltaequipment.com', '10th of Ramadan City, Egypt');

INSERT INTO suppliers (supplierid, name, contactnumber, email, address)
VALUES (seq_suppliers.NEXTVAL, 'Prime Office Solutions', '+20-105-555-6666', 'orders@primeoffice.com', 'New Cairo, Egypt');

-- 2. Items Data (Loaded by User 1)
-- Item 101: In Stock (Stock >= 20)
INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued)
VALUES (seq_items.NEXTVAL, 'Enterprise Laptop 15-inch', 'Electronics', 1200.00, 25, 0);

-- Item 102: Low Stock (Stock < 20)
INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued)
VALUES (seq_items.NEXTVAL, 'Wireless Ergonomic Mouse', 'Electronics', 35.00, 15, 0);

-- Item 103: In Stock (Stock >= 20)
INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued)
VALUES (seq_items.NEXTVAL, 'Executive Mesh Office Chair', 'Furniture', 250.00, 30, 0);

-- Item 104: Low Stock (Stock < 20)
INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued)
VALUES (seq_items.NEXTVAL, 'Standing Desk Converter 36-inch', 'Furniture', 180.00, 8, 0);

-- Item 105: Discontinued Candidate (Has historical shipments, then marked discontinued)
INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued)
VALUES (seq_items.NEXTVAL, 'Legacy Dot-Matrix Receipt Printer', 'Electronics', 400.00, 5, 0);

-- Item 106: In Stock
INSERT INTO items (itemid, name, category, unitcost, stockquantity, isdiscontinued)
VALUES (seq_items.NEXTVAL, 'Heavy Duty Metal Storage Rack', 'Storage', 320.00, 40, 0);

COMMIT;

-- 3. Historical Shipments (Executed by User 2 - at least 5 valid rows per Project 14 Rule)
-- TotalCost = Quantity * UnitCost
INSERT INTO shipments (shipmentid, itemid, supplierid, shipmentdate, quantity, totalcost)
VALUES (seq_shipments.NEXTVAL, 101, 201, SYSDATE - 12, 10, 12000.00);

INSERT INTO shipments (shipmentid, itemid, supplierid, shipmentdate, quantity, totalcost)
VALUES (seq_shipments.NEXTVAL, 102, 202, SYSDATE - 9, 50, 1750.00);

INSERT INTO shipments (shipmentid, itemid, supplierid, shipmentdate, quantity, totalcost)
VALUES (seq_shipments.NEXTVAL, 103, 203, SYSDATE - 7, 12, 3000.00);

INSERT INTO shipments (shipmentid, itemid, supplierid, shipmentdate, quantity, totalcost)
VALUES (seq_shipments.NEXTVAL, 104, 204, SYSDATE - 4, 8, 1440.00);

INSERT INTO shipments (shipmentid, itemid, supplierid, shipmentdate, quantity, totalcost)
VALUES (seq_shipments.NEXTVAL, 105, 202, SYSDATE - 2, 5, 2000.00);

INSERT INTO shipments (shipmentid, itemid, supplierid, shipmentdate, quantity, totalcost)
VALUES (seq_shipments.NEXTVAL, 106, 205, SYSDATE - 1, 20, 6400.00);

COMMIT;

-- 4. Mark Item 105 as Discontinued AFTER loading historical shipments (Crucial Project 14 Rule)
UPDATE items
SET isdiscontinued = 1
WHERE itemid = 105;

COMMIT;

PROMPT [03_DATA] Seed and historical data successfully ingested!
