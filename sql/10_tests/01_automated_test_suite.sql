-- ==============================================================================
-- File: sql/10_tests/01_automated_test_suite.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Febronia (Testing Lead) and Ebrahim
-- Branch: feature/reporting-tests
-- Trello Task: DB-17 and DB-20
-- Description: Automated verification script testing all components:
--              - Analytical functions via DUAL
--              - Valid REGISTER_SHIPMENT call and stock increment
--              - Negative tests: Discontinued item (ORA-20001) and Invalid qty (ORA-20002)
--              - Trigger audit verification in SHIPMENTS_LOG
--              - Relational Views output
-- ==============================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED;

PROMPT [10_TESTS] Running Automated Verification Test Suite...

-- Test 1: Calling Analytical Functions via DUAL (Section 5 and General Rules §4)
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
        RAISE_APPLICATION_ERROR(-20099, '[FAIL] Stock quantity was not incremented correctly!');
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
    RAISE_APPLICATION_ERROR(-20098, '[FAIL] Procedure should have raised ORA-20001 for discontinued item!');
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -20001 THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Caught expected ORA-20001 error: ' || SQLERRM);
        ELSIF SQLCODE = -20098 THEN
            RAISE;
        ELSE
            RAISE_APPLICATION_ERROR(-20099, '[FAIL] Unexpected error code: ' || SQLCODE || ' - ' || SQLERRM);
        END IF;
END;
/

-- Test 4: Negative Tests: Invalid Quantity (Qty = 0 and Qty = -5 -> ORA-20002)
PROMPT 4. Testing Exception on Zero and Negative Quantity (ORA-20002)...
BEGIN
    register_shipment(
        p_item_id     => 101,
        p_supplier_id => 201,
        p_quantity    => 0
    );
    RAISE_APPLICATION_ERROR(-20098, '[FAIL] Procedure should have raised ORA-20002 for zero quantity!');
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -20002 THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Zero qty caught expected ORA-20002 error: ' || SQLERRM);
        ELSIF SQLCODE = -20098 THEN
            RAISE;
        ELSE
            RAISE_APPLICATION_ERROR(-20099, '[FAIL] Unexpected error code: ' || SQLCODE || ' - ' || SQLERRM);
        END IF;
END;
/

BEGIN
    register_shipment(
        p_item_id     => 101,
        p_supplier_id => 201,
        p_quantity    => -5
    );
    RAISE_APPLICATION_ERROR(-20098, '[FAIL] Procedure should have raised ORA-20002 for negative quantity!');
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -20002 THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Negative qty caught expected ORA-20002 error: ' || SQLERRM);
        ELSIF SQLCODE = -20098 THEN
            RAISE;
        ELSE
            RAISE_APPLICATION_ERROR(-20099, '[FAIL] Unexpected error code: ' || SQLCODE || ' - ' || SQLERRM);
        END IF;
END;
/

-- Test 5: Negative Tests: Non-Existent Item (ORA-20003) and Supplier (ORA-20004)
PROMPT 5. Testing Exceptions on Missing Item (ORA-20003) and Missing Supplier (ORA-20004)...
BEGIN
    register_shipment(
        p_item_id     => 9999,
        p_supplier_id => 201,
        p_quantity    => 5
    );
    RAISE_APPLICATION_ERROR(-20098, '[FAIL] Procedure should have raised ORA-20003 for missing item!');
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -20003 THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Caught expected ORA-20003 error: ' || SQLERRM);
        ELSIF SQLCODE = -20098 THEN
            RAISE;
        ELSE
            RAISE_APPLICATION_ERROR(-20099, '[FAIL] Unexpected error code: ' || SQLCODE || ' - ' || SQLERRM);
        END IF;
END;
/

BEGIN
    register_shipment(
        p_item_id     => 101,
        p_supplier_id => 9999,
        p_quantity    => 5
    );
    RAISE_APPLICATION_ERROR(-20098, '[FAIL] Procedure should have raised ORA-20004 for missing supplier!');
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -20004 THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Caught expected ORA-20004 error: ' || SQLERRM);
        ELSIF SQLCODE = -20098 THEN
            RAISE;
        ELSE
            RAISE_APPLICATION_ERROR(-20099, '[FAIL] Unexpected error code: ' || SQLCODE || ' - ' || SQLERRM);
        END IF;
END;
/

-- Test 6: Demonstrating Trigger UPDATE Action and Verifying Audit Log (Part k)
PROMPT 6. Demonstrating Trigger UPDATE Event and Verifying SHIPMENTS_LOG...
UPDATE shipments
SET quantity = quantity
WHERE shipmentid = (SELECT MAX(shipmentid) FROM shipments);
COMMIT;

SELECT logid, shipmentid, actiontype, TO_CHAR(actiontime, 'YYYY-MM-DD HH24:MI:SS') AS log_time
FROM shipments_log
ORDER BY logid DESC
FETCH FIRST 6 ROWS ONLY;

-- Test 7: Verifying Relational Views Output
PROMPT 7. Verifying Relational Views...
SELECT * FROM v_shipments_details ORDER BY shipmentid;
SELECT * FROM v_shipments_summary ORDER BY category;

-- Test 8: Verifying USER2 EXECUTE Privilege on user1.register_shipment (Part a and e)
PROMPT 8. Testing USER2 Execution of user1.register_shipment...
SET ECHO OFF;
CONNECT user2/User2_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON;
SET SERVEROUTPUT ON SIZE UNLIMITED;

DECLARE
    v_stock_before NUMBER;
    v_stock_after  NUMBER;
BEGIN
    SELECT stockquantity INTO v_stock_before FROM user1.items WHERE itemid = 101;

    user1.register_shipment(
        p_item_id     => 101,
        p_supplier_id => 201,
        p_quantity    => 2
    );

    SELECT stockquantity INTO v_stock_after FROM user1.items WHERE itemid = 101;

    IF v_stock_after = (v_stock_before + 2) THEN
        DBMS_OUTPUT.PUT_LINE('[PASS] USER2 executed user1.register_shipment (Stock: ' || v_stock_before || ' -> ' || v_stock_after || ').');
    ELSE
        RAISE_APPLICATION_ERROR(-20099, '[FAIL] USER2 execution did not increment stock cleanly!');
    END IF;

    -- Roll back temporary USER2 check so committed dataset stays at Seed + TC-01
    ROLLBACK;
END;
/

PROMPT [10_TESTS] Restoring USER1 session...
SET ECHO OFF;
CONNECT user1/User1_Pass1234@localhost:1521/FREEPDB1
SET ECHO ON;
SET SERVEROUTPUT ON SIZE UNLIMITED;

PROMPT [10_TESTS] Test Suite Completed Successfully!
