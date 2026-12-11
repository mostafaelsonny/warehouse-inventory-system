-- ==============================================================================
-- File: sql/04_functions/02_verify_functions.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Rovan (Functions & Views Developer)
-- Branch: feature/functions-views
-- Trello Task: DB-12
-- Description: Standalone verification script for DB-12 acceptance criteria.
--              Run as USER1 in SQL*Plus / SQL Developer after DB-08, DB-11, and
--              01_analytical_functions.sql are deployed:
--                1. Verifies VALID object status and zero user_errors
--                2. Tests all 3 functions via SELECT ... FROM dual
--                3. Tests zero-match category ('NonExistent') and supplier (9999)
--                4. Demonstrates deterministic tie-breaking (MIN ItemID) safely
--                   using ROLLBACK so seed data is not mutated
-- ==============================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET LINESIZE 200;

PROMPT [04_FUNCTIONS_VERIFY] 1. Checking compilation status and USER_ERRORS...
SELECT object_name, object_type, status
FROM user_objects
WHERE object_type = 'FUNCTION'
ORDER BY object_name;

SELECT name, type, line, position, text
FROM user_errors
WHERE type = 'FUNCTION'
ORDER BY name, sequence;

PROMPT [04_FUNCTIONS_VERIFY] 2. Testing Analytical Functions via DUAL...
SELECT fn_avg_shipment_cost_by_category('Electronics')         AS avg_cost_electronics FROM dual;
SELECT fn_avg_shipment_cost_by_category('electronics')         AS avg_cost_case_insensitive FROM dual;
SELECT fn_avg_shipment_cost_by_category('NonExistent')         AS avg_cost_nonexistent_zero FROM dual;
SELECT fn_total_shipment_cost_by_supplier(201)                 AS total_cost_supplier_201 FROM dual;
SELECT fn_total_shipment_cost_by_supplier(202)                 AS total_cost_supplier_202 FROM dual;
SELECT fn_total_shipment_cost_by_supplier(9999)                AS total_cost_no_shipments_zero FROM dual;
SELECT fn_most_shipped_item()                                  AS most_shipped_item_baseline FROM dual;

PROMPT [04_FUNCTIONS_VERIFY] 3. Testing Tie-Breaker (Item 101 vs Item 102 at equal total units)...
DECLARE
    v_101       NUMBER;
    v_102       NUMBER;
    v_delta     NUMBER;
    v_unit_cost items.unitcost%TYPE;
    v_winner    items.name%TYPE;
BEGIN
    SELECT NVL(SUM(quantity), 0) INTO v_101 FROM shipments WHERE itemid = 101;
    SELECT NVL(SUM(quantity), 0) INTO v_102 FROM shipments WHERE itemid = 102;
    v_delta := v_102 - v_101;

    IF v_delta > 0 THEN
        SELECT unitcost INTO v_unit_cost FROM items WHERE itemid = 101;

        INSERT INTO shipments (shipmentid, itemid, supplierid, shipdate, quantity, totalcost)
        VALUES (seq_shipments.NEXTVAL, 101, 201, SYSDATE, v_delta, v_delta * v_unit_cost);
    END IF;

    SELECT fn_most_shipped_item()
    INTO v_winner
    FROM dual;

    IF v_winner = 'Enterprise Laptop 15-inch' THEN
        DBMS_OUTPUT.PUT_LINE('[PASS] Tie-breaker returned smallest ItemID (101) at ' || v_102 || ' units each: ' || v_winner);
    ELSE
        DBMS_OUTPUT.PUT_LINE('[FAIL] Unexpected tie-breaker result: ' || v_winner);
    END IF;

    -- Roll back temporary shipment so baseline seed data remains unchanged
    ROLLBACK;
END;
/

PROMPT [04_FUNCTIONS_VERIFY] Verification complete!
