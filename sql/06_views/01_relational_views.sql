-- ==============================================================================
-- File: sql/06_views/01_relational_views.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Rovan (Functions & Views Developer)
-- Trello Task: DB-15
-- Description: Implements relational views specified in Part (h):
--              1. V_SHIPMENTS_DETAILS: Multi-table join view with detailed data
--              2. V_SHIPMENTS_SUMMARY: Aggregate view grouped by Category & Supplier
-- ==============================================================================

PROMPT [06_VIEWS] Creating Relational Views...

-- 1. Detailed Shipments View
CREATE OR REPLACE VIEW v_shipments_details AS
SELECT 
    s.shipmentid,
    s.shipmentdate,
    i.itemid,
    i.name            AS item_name,
    i.category,
    sp.supplierid,
    sp.name           AS supplier_name,
    sp.contactnumber,
    s.quantity,
    s.totalcost
FROM shipments s
JOIN items i ON s.itemid = i.itemid
JOIN suppliers sp ON s.supplierid = sp.supplierid;

-- 2. Summary Shipments View
CREATE OR REPLACE VIEW v_shipments_summary AS
SELECT 
    i.category,
    sp.name           AS supplier_name,
    COUNT(s.shipmentid) AS total_shipments_count,
    SUM(s.quantity)     AS total_quantity_received,
    SUM(s.totalcost)    AS total_expenditure
FROM shipments s
JOIN items i ON s.itemid = i.itemid
JOIN suppliers sp ON s.supplierid = sp.supplierid
GROUP BY i.category, sp.name;

-- Grant Read Access to User 2
GRANT SELECT ON v_shipments_details TO user2;
GRANT SELECT ON v_shipments_summary TO user2;

PROMPT [06_VIEWS] Relational views created and granted successfully!
