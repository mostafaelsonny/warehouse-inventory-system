-- ==============================================================================
-- File: sql/04_functions/01_analytical_functions.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Rovan (Functions and Views Developer)
-- Branch: feature/functions-views
-- Trello Task: DB-12
-- Description: Contains the three analytical functions specified in Part (d):
--              1. fn_avg_shipment_cost_by_category: Avg TotalCost by category (NVL 0)
--              2. fn_total_shipment_cost_by_supplier: Total cost by supplier (NVL 0)
--              3. fn_most_shipped_item: Top shipped item by quantity (tie broken by MIN ItemID)
-- ==============================================================================

PROMPT [04_FUNCTIONS] Compiling Analytical Functions...

-- Function 1: Average Shipment TotalCost for a specified Category
CREATE OR REPLACE FUNCTION fn_avg_shipment_cost_by_category (
    p_category IN items.category%TYPE
) RETURN NUMBER AS
    v_avg_cost shipments.totalcost%TYPE;
BEGIN
    SELECT NVL(AVG(s.totalcost), 0)
    INTO v_avg_cost
    FROM shipments s
    JOIN items i ON s.itemid = i.itemid
    WHERE UPPER(i.category) = UPPER(p_category);
    
    RETURN ROUND(v_avg_cost, 2);
EXCEPTION
    WHEN OTHERS THEN
        RETURN 0;
END fn_avg_shipment_cost_by_category;
/

-- Function 2: Total Cost of Shipments from a specified Supplier
CREATE OR REPLACE FUNCTION fn_total_shipment_cost_by_supplier (
    p_supplier_id IN suppliers.supplierid%TYPE
) RETURN NUMBER AS
    v_total_cost NUMBER(14,2);
BEGIN
    SELECT NVL(SUM(s.totalcost), 0)
    INTO v_total_cost
    FROM shipments s
    WHERE s.supplierid = p_supplier_id;
    
    RETURN ROUND(v_total_cost, 2);
EXCEPTION
    WHEN OTHERS THEN
        RETURN 0;
END fn_total_shipment_cost_by_supplier;
/

-- Function 3: Most Shipped Item by Total Quantity (Tie broken by smallest ItemID)
CREATE OR REPLACE FUNCTION fn_most_shipped_item
RETURN VARCHAR2 AS
    v_item_name items.name%TYPE;
BEGIN
    SELECT i.name
    INTO v_item_name
    FROM items i
    JOIN (
        SELECT itemid, SUM(quantity) AS total_qty
        FROM shipments
        GROUP BY itemid
    ) s_sum ON i.itemid = s_sum.itemid
    ORDER BY s_sum.total_qty DESC, i.itemid ASC
    FETCH FIRST 1 ROW ONLY;
    
    RETURN v_item_name;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 'NO_SHIPMENTS_FOUND';
    WHEN OTHERS THEN
        RETURN 'ERROR_RETRIEVING_DATA';
END fn_most_shipped_item;
/

SHOW ERRORS;

PROMPT [04_FUNCTIONS] Analytical functions compiled successfully!
