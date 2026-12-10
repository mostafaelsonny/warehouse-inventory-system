-- ==============================================================================
-- File: sql/07_reporting/01_inventory_cursor_report.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Febronia (Reporting and Testing Lead)
-- Branch: feature/reporting-tests
-- Trello Task: DB-14
-- Description: Explicit cursor FOR LOOP over joined query displaying each shipment
--              record (Item Name, Category, Supplier Name, Ship Date, Quantity,
--              Total Cost) and item stock status per Part (f):
--              - Priority 1: DISCONTINUED ITEM (when IsDiscontinued = 1)
--              - Priority 2: LOW STOCK (when StockQuantity < 20)
--              - Priority 3: IN STOCK (otherwise)
-- ==============================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET LINESIZE 200;
SET PAGESIZE 50;

PROMPT [07_REPORTING] Generating Shipments and Inventory Status Report...

DECLARE
    -- Cursor FOR LOOP over joined query (Shipments + Items + Suppliers)
    CURSOR c_shipment_report IS
        SELECT
            s.shipmentid,
            i.name            AS item_name,
            i.category,
            sp.name           AS supplier_name,
            s.shipdate,
            s.quantity,
            s.totalcost,
            i.stockquantity,
            i.isdiscontinued
        FROM shipments s
        JOIN items i ON s.itemid = i.itemid
        JOIN suppliers sp ON s.supplierid = sp.supplierid
        ORDER BY s.shipmentid;

    v_status             VARCHAR2(25);
    v_total_shipments    NUMBER := 0;
    v_low_stock_count    NUMBER := 0;
    v_discontinued_count NUMBER := 0;
    v_in_stock_count     NUMBER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('===================================================================================================================');
    DBMS_OUTPUT.PUT_LINE('                             WAREHOUSE SHIPMENTS and STOCK STATUS REPORT                                             ');
    DBMS_OUTPUT.PUT_LINE('                                Generated: ' || TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS'));
    DBMS_OUTPUT.PUT_LINE('===================================================================================================================');
    DBMS_OUTPUT.PUT_LINE(
        RPAD('ITEM NAME', 34) ||
        RPAD('CATEGORY', 14) ||
        RPAD('SUPPLIER', 24) ||
        RPAD('SHIP DATE', 13) ||
        LPAD('QTY', 6) ||
        LPAD('TOTAL COST', 12) || '   ' ||
        RPAD('STATUS', 20)
    );
    DBMS_OUTPUT.PUT_LINE('-------------------------------------------------------------------------------------------------------------------');

    FOR r_rec IN c_shipment_report LOOP
        v_total_shipments := v_total_shipments + 1;

        -- Strict Priority Logic per Project 14 Rule (f)
        IF r_rec.isdiscontinued = 1 THEN
            v_status := 'DISCONTINUED ITEM';
            v_discontinued_count := v_discontinued_count + 1;
        ELSIF r_rec.stockquantity < 20 THEN
            v_status := 'LOW STOCK';
            v_low_stock_count := v_low_stock_count + 1;
        ELSE
            v_status := 'IN STOCK';
            v_in_stock_count := v_in_stock_count + 1;
        END IF;

        DBMS_OUTPUT.PUT_LINE(
            RPAD(SUBSTR(r_rec.item_name, 1, 32), 34) ||
            RPAD(r_rec.category, 14) ||
            RPAD(SUBSTR(r_rec.supplier_name, 1, 22), 24) ||
            RPAD(TO_CHAR(r_rec.shipdate, 'YYYY-MM-DD'), 13) ||
            LPAD(TO_CHAR(r_rec.quantity), 6) ||
            LPAD(TO_CHAR(r_rec.totalcost, '999,990.00'), 12) || '   ' ||
            RPAD(v_status, 20)
        );
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('===================================================================================================================');
    DBMS_OUTPUT.PUT_LINE('SUMMARY METRICS:');
    DBMS_OUTPUT.PUT_LINE(' - Total Shipments Reported  : ' || v_total_shipments);
    DBMS_OUTPUT.PUT_LINE(' - In Stock Records (>= 20)  : ' || v_in_stock_count);
    DBMS_OUTPUT.PUT_LINE(' - Low Stock Records (< 20)  : ' || v_low_stock_count);
    DBMS_OUTPUT.PUT_LINE(' - Discontinued Item Records : ' || v_discontinued_count);
    DBMS_OUTPUT.PUT_LINE('===================================================================================================================');
END;
/
