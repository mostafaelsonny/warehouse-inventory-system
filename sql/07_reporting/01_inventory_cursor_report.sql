-- ==============================================================================
-- File: sql/07_reporting/01_inventory_cursor_report.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Febronia (Reporting & Testing Lead)
-- Trello Task: DB-14
-- Description: Explicit cursor FOR LOOP report classifying item status (Part f):
--              - Priority 1: DISCONTINUED ITEM (if IsDiscontinued = 1)
--              - Priority 2: LOW STOCK (if StockQuantity < 20)
--              - Priority 3: IN STOCK (otherwise)
-- ==============================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET LINESIZE 200;
SET PAGESIZE 50;

PROMPT [07_REPORTING] Generating Warehouse Inventory Status Report...

DECLARE
    -- Explicit Cursor iterating through items table
    CURSOR c_items IS
        SELECT itemid, name, category, unitcost, stockquantity, isdiscontinued
        FROM items
        ORDER BY itemid;

    v_status            VARCHAR2(25);
    v_total_items       NUMBER := 0;
    v_low_stock_count   NUMBER := 0;
    v_discontinued_count NUMBER := 0;
    v_in_stock_count    NUMBER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('========================================================================================');
    DBMS_OUTPUT.PUT_LINE('                      WAREHOUSE INVENTORY OPERATIONAL REPORT                            ');
    DBMS_OUTPUT.PUT_LINE('                          Generated: ' || TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS'));
    DBMS_OUTPUT.PUT_LINE('========================================================================================');
    DBMS_OUTPUT.PUT_LINE(
        RPAD('ID', 6) ||
        RPAD('ITEM NAME', 35) ||
        RPAD('CATEGORY', 16) ||
        LPAD('STOCK', 8) || '   ' ||
        RPAD('STATUS', 22)
    );
    DBMS_OUTPUT.PUT_LINE('----------------------------------------------------------------------------------------');

    FOR r_item IN c_items LOOP
        v_total_items := v_total_items + 1;

        -- Strict Priority Logic per Project 14 Rule (f)
        IF r_item.isdiscontinued = 1 THEN
            v_status := 'DISCONTINUED ITEM';
            v_discontinued_count := v_discontinued_count + 1;
        ELSIF r_item.stockquantity < 20 THEN
            v_status := 'LOW STOCK';
            v_low_stock_count := v_low_stock_count + 1;
        ELSE
            v_status := 'IN STOCK';
            v_in_stock_count := v_in_stock_count + 1;
        END IF;

        DBMS_OUTPUT.PUT_LINE(
            RPAD(TO_CHAR(r_item.itemid), 6) ||
            RPAD(SUBSTR(r_item.name, 1, 33), 35) ||
            RPAD(r_item.category, 16) ||
            LPAD(TO_CHAR(r_item.stockquantity), 8) || '   ' ||
            RPAD(v_status, 22)
        );
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('========================================================================================');
    DBMS_OUTPUT.PUT_LINE('SUMMARY METRICS:');
    DBMS_OUTPUT.PUT_LINE(' - Total Items In Catalog   : ' || v_total_items);
    DBMS_OUTPUT.PUT_LINE(' - In Stock Items (>= 20)   : ' || v_in_stock_count);
    DBMS_OUTPUT.PUT_LINE(' - Low Stock Items (< 20)   : ' || v_low_stock_count);
    DBMS_OUTPUT.PUT_LINE(' - Discontinued Items       : ' || v_discontinued_count);
    DBMS_OUTPUT.PUT_LINE('========================================================================================');
END;
/
