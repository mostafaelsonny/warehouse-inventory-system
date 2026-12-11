-- ==============================================================================
-- File: sql/05_procedures/01_register_shipment.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Ebrahim (PL/SQL Developer)
-- Branch: feature/procedures
-- Trello Task: DB-13
-- Description: Stored procedure REGISTER_SHIPMENT(p_item_id, p_supplier_id, p_quantity)
--              enforcing Project 14 Part (e) business rules:
--              - Validates quantity > 0, supplier exists, and item exists
--              - Raises -20001 if item's IsDiscontinued = 1
--              - Computes TotalCost = Quantity * UnitCost from ITEMS
--              - Inserts shipment with ShipDate = SYSDATE
--              - Increases item's StockQuantity by p_quantity
--              - Transaction control is handled strictly by the caller
-- ==============================================================================

PROMPT [05_PROCEDURES] Compiling Core Stored Procedure REGISTER_SHIPMENT...

CREATE OR REPLACE PROCEDURE register_shipment (
    p_item_id     IN  shipments.itemid%TYPE,
    p_supplier_id IN  shipments.supplierid%TYPE,
    p_quantity    IN  shipments.quantity%TYPE
) AS
    v_is_discontinued items.isdiscontinued%TYPE;
    v_unit_cost       items.unitcost%TYPE;
    v_supplier_count  NUMBER;
    v_total_cost      shipments.totalcost%TYPE;
BEGIN
    -- 1. Validate Quantity
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Shipment quantity must be strictly positive (> 0).');
    END IF;

    -- 2. Verify Item Existence, UnitCost, and Discontinued Status
    BEGIN
        SELECT isdiscontinued, unitcost
        INTO v_is_discontinued, v_unit_cost
        FROM items
        WHERE itemid = p_item_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20003, 'Specified Item ID (' || p_item_id || ') does not exist.');
    END;

    -- 3. Business Rule: Raise -20001 if IsDiscontinued = 1
    IF v_is_discontinued = 1 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Cannot register shipment for discontinued item ID: ' || p_item_id);
    END IF;

    -- 4. Verify Supplier Existence
    SELECT COUNT(*)
    INTO v_supplier_count
    FROM suppliers
    WHERE supplierid = p_supplier_id;

    IF v_supplier_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20004, 'Specified Supplier ID (' || p_supplier_id || ') does not exist.');
    END IF;

    -- 5. Compute TotalCost and Insert Shipment Record
    --    (Trigger TRG_SHIPMENTS_LOG fires automatically)
    v_total_cost := p_quantity * v_unit_cost;

    INSERT INTO shipments (shipmentid, itemid, supplierid, shipdate, quantity, totalcost)
    VALUES (seq_shipments.NEXTVAL, p_item_id, p_supplier_id, SYSDATE, p_quantity, v_total_cost);

    -- 6. Increase StockQuantity by p_quantity
    UPDATE items
    SET stockquantity = stockquantity + p_quantity
    WHERE itemid = p_item_id;

    -- NOTE: Transaction control is handled strictly by the caller (General Rules Section 4).

EXCEPTION
    WHEN OTHERS THEN
        RAISE;
END register_shipment;
/

GRANT EXECUTE ON register_shipment TO user2;

PROMPT [05_PROCEDURES] REGISTER_SHIPMENT compiled and granted to USER2 successfully!
