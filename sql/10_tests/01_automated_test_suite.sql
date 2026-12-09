-- ==============================================================================
-- File: sql/10_tests/01_automated_test_suite.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Febronia (Testing Lead) & Ebrahim
-- Branch: feature/reporting-tests
-- Trello Task: DB-17 & DB-20
-- Description: Automated verification script testing all components:
--              - Analytical functions via DUAL
--              - Valid REGISTER_SHIPMENT call & stock increment
--              - Negative tests: Discontinued item (ORA-20001) & Invalid qty (ORA-20002)
--              - Trigger audit verification in SHIPMENTS_LOG
--              - Relational Views output
-- ==============================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED;

PROMPT [10_TESTS] Running Automated Verification Test Suite...

-- Test 1: Calling Analytical Functions via DUAL (Section 5 & General Rules §4)
PROMPT 1. Testing Analytical Functions...
SELECT fn_avg_shipment_cost_by_category('Electronics') AS avg_cost_electronics FROM dual;
SELECT fn_avg_shipment_cost_by_category('NonExistentCategory') AS avg_cost_zero FROM dual;
SELECT fn_total_shipment_cost_by_supplier(201) AS total_supplier_201 FROM dual;
SELECT fn_most_shipped_item() AS most_shipped_item_name FROM dual;

-- Test 2: Valid REGISTER_SHIPMENT Execution
PROMPT 2. Testing Valid REGISTER_SHIPMENT Execution...
DECLARE
    v_stock_before    items.stockquantity%TYPE;
    v_stock_after     items.stockquantity%TYPE;
BEGIN
    SELECT stockquantity INTO v_stock_before FROM items WHERE itemid = 101;
    
    register_shipment(
        p_item_id     => 101,
        p_supplier_id => 201,
        p_quantity    => 15
    );
    
    SELECT stockquantity INTO v_stock_after FROM items WHERE itemid = 101;
    
    IF v_stock_after = (v_stock_before + 15) THEN
        DBMS_OUTPUT.PUT_LINE('[PASS] Valid Shipment Registered. Stock updated: ' || v_stock_before || ' -> ' || v_stock_after);
    ELSE
        DBMS_OUTPUT.PUT_LINE('[FAIL] Stock quantity was not incremented correctly!');
    END IF;
    
    COMMIT;
END;
/

-- Test 3: Negative Test: Discontinued Item (Item 105 -> ORA-20001)
PROMPT 3. Testing Exception on Discontinued Item (Item 105)...
BEGIN
    register_shipment(
        p_item_id     => 105,
        p_supplier_id => 202,
        p_quantity    => 10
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

-- Test 4: Negative Test: Invalid Quantity (Qty = 0 -> ORA-20002)
PROMPT 4. Testing Exception on Zero Quantity (ORA-20002)...
BEGIN
    register_shipment(
        p_item_id     => 101,
        p_supplier_id => 201,
        p_quantity    => 0
    );
    DBMS_OUTPUT.PUT_LINE('[FAIL] Procedure should have raised ORA-20002 for zero quantity!');
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -20002 THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Caught expected ORA-20002 error: ' || SQLERRM);
        ELSE
            DBMS_OUTPUT.PUT_LINE('[FAIL] Unexpected error code: ' || SQLCODE || ' - ' || SQLERRM);
        END IF;
END;
/

-- Test 5: Verifying Audit Log Entries from Trigger
PROMPT 5. Verifying SHIPMENTS_LOG Auditing Entries...
SELECT logid, shipmentid, actiontype, TO_CHAR(actiontime, 'YYYY-MM-DD HH24:MI:SS') AS log_time
FROM shipments_log
ORDER BY logid DESC
FETCH FIRST 5 ROWS ONLY;

-- Test 6: Verifying Relational Views Output
PROMPT 6. Verifying Relational Views...
SELECT * FROM v_shipments_details ORDER BY shipmentid;
SELECT * FROM v_shipments_summary ORDER BY category;

PROMPT [10_TESTS] Test Suite Completed Successfully!
