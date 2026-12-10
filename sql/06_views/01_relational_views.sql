-- ==============================================================================
-- File: sql/06_views/01_relational_views.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Rovan (Functions and Views Developer)
-- Branch: feature/functions-views
-- Trello Task: DB-15
-- Description: Implements relational views specified in Part (h):
--              1. V_Shipments_DETAILS: Shipments with Item Name, Category and Supplier Name
--              2. V_Shipments_SUMMARY: Number of shipments, total Quantity and
--                 total TotalCost per Item Category
-- ==============================================================================

PROMPT [06_VIEWS] Creating Relational Views...

-- 1. Detailed Shipments View
CREATE OR REPLACE VIEW v_shipments_details AS
SELECT 
    s.shipmentid,
    s.shipdate,
    i.itemid,
    i.name            AS item_name,
    i.category,
    sp.supplierid,
    sp.name           AS supplier_name,
    sp.phone          AS supplier_phone,
    s.quantity,
    s.totalcost
FROM shipments s
JOIN items i ON s.itemid = i.itemid
JOIN suppliers sp ON s.supplierid = sp.supplierid;

-- 2. Summary Shipments View (Per Item Category per Project 14 Part h)
CREATE OR REPLACE VIEW v_shipments_summary AS
SELECT 
    i.category,
    COUNT(s.shipmentid)        AS total_shipments_count,
    NVL(SUM(s.quantity), 0)    AS total_quantity,
    NVL(SUM(s.totalcost), 0)   AS total_cost
FROM shipments s
JOIN items i ON s.itemid = i.itemid
GROUP BY i.category;

-- Grant Read Access to User 2
GRANT SELECT ON v_shipments_details TO user2;
GRANT SELECT ON v_shipments_summary TO user2;

PROMPT [06_VIEWS] Relational views created and granted successfully!
