-- ==============================================================================
-- File: sql/07_reporting/02_analytical_queries.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Febronia (Reporting and Testing Lead)
-- Branch: feature/reporting-tests
-- Trello Task: DB-14
-- Description: Additional analytical query per Part (g) joining SUPPLIERS and
--              SHIPMENTS (LEFT JOIN) to summarize supplier performance without
--              duplicating V_SHIPMENTS_DETAILS.
-- ==============================================================================

SET LINESIZE 200;
SET PAGESIZE 50;

PROMPT [07_REPORTING] Running Supplier Performance Analytical Query (Part g)...

SELECT
    sp.supplierid                          AS supplier_id,
    sp.name                                AS supplier_name,
    sp.phone                               AS supplier_phone,
    COUNT(s.shipmentid)                    AS total_shipments,
    NVL(SUM(s.quantity), 0)                AS total_quantity_supplied,
    NVL(SUM(s.totalcost), 0)               AS total_cost_supplied,
    ROUND(NVL(AVG(s.totalcost), 0), 2)     AS avg_cost_per_shipment
FROM suppliers sp
LEFT JOIN shipments s
    ON sp.supplierid = s.supplierid
GROUP BY
    sp.supplierid,
    sp.name,
    sp.phone
ORDER BY
    total_cost_supplied DESC,
    sp.supplierid ASC;
