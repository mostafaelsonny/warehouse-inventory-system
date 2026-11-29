-- ==============================================================================
-- File: sql/10_tests/01_automated_test_suite.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Febronia (Testing Lead) & Ebrahim
-- Trello Task: DB-17 & DB-20
-- Description: Automated verification script testing all components:
--              - Valid procedure call & inventory restocking
--              - Negative test: Discontinued item error ORA-20001
--              - Trigger audit verification in SHIPMENTS_LOG
--              - Analytical functions from DUAL
--              - Relational Views queries
-- ==============================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED;

PROMPT [10_TESTS] Running Automated Verification Test Suite...

-- Test 1: Calling Analytical Functions via DUAL (Section 5 Standard)
PROMPT 1. Testing Analytical Functions...
SELECT fn_avg_shipment_cost_by_category('Electronics') AS avg_cost_electronics FROM dual;
SELECT fn_avg_shipment_cost_by_category('NonExistentCategory') AS avg_cost_zero FROM dual;
SELECT fn_total_shipment_cost_by_supplier(201) AS total_supplier_201 FROM dual;
SELECT fn_most_shipped_item() AS most_shipped_item_name FROM dual;

-- Test 2: Valid REGISTER_SHIPMENT Execution
PROMPT 2. Testing Valid REGISTER_SHIPMENT Execution...
DECLARE
    v_new_shipment_id shipments.shipmentid%TYPE;
    v_stock_before    items.stockquantity%TYPE;
    v_stock_after     items.stockquantity%TYPE;
BEGIN
    SELECT stockquantity INTO v_stock_before FROM items WHERE itemid = 101;
    
    register_shipment(
        p_item_id     => 101,
        p_supplier_id => 201,
        p_quantity    => 15,
        p_unit_cost   => 1200.00,
        p_shipment_id => v_new_shipment_id
    );
    
    SELECT stockquantity INTO v_stock_after FROM items WHERE itemid = 101;
    
    IF v_stock_after = (v_stock_before + 15) THEN
        DBMS_OUTPUT.PUT_LINE('[PASS] Valid Shipment Registered. New ID: ' || v_new_shipment_id || ', Stock updated: ' || v_stock_before || ' -> ' || v_stock_after);
    ELSE
        DBMS_OUTPUT.PUT_LINE('[FAIL] Stock quantity was not incremented correctly!');
    END IF;
    
    COMMIT;
END;
/

-- Test 3: Negative Test: Attempting Shipment for Discontinued Item (Item 105)
PROMPT 3. Testing Exception on Discontinued Item (Item 105)...
DECLARE
    v_dummy_id shipments.shipmentid%TYPE;
BEGIN
    register_shipment(
        p_item_id     => 105,
        p_supplier_id => 202,
        p_quantity    => 10,
        p_unit_cost   => 400.00,
        p_shipment_id => v_dummy_id
    );
    DBMS_OUTPUT.PUT_LINE('[FAIL] Procedure should have raised ORA-20001 for discontinued item!');
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -20001 THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Caught expected ORA-20001 error: ' || SQLERRM);
        ELSE
            DBMS_OUTPUT.PUT_LINE('[FAIL] Unexpected error code: ' || SQLCODE || ' - ' || SQLERRM);
        END IF;
END;
/

-- Test 4: Verifying Audit Log Entries from Trigger
PROMPT 4. Verifying SHIPMENTS_LOG Auditing Entries...
SELECT logid, shipmentid, actiontype, TO_CHAR(actiontime, 'YYYY-MM-DD HH24:MI:SS') AS log_time, performed_by
FROM shipments_log
ORDER BY logid DESC
FETCH FIRST 5 ROWS ONLY;

-- Test 5: Verifying Relational Views Output
PROMPT 5. Verifying Relational Views...
SELECT * FROM v_shipments_summary;

PROMPT [10_TESTS] Test Suite Completed Successfully!
