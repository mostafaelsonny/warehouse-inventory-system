-- ==============================================================================
-- File: sql/05_procedures/01_register_shipment.sql
-- Project: Warehouse Inventory System (Project 14)
-- Assigned Member: Ebrahim (PL/SQL Developer)
-- Trello Task: DB-13
-- Description: Stored procedure REGISTER_SHIPMENT enforcing business rules (Part e):
--              - Validates inputs (Qty > 0, Cost >= 0)
--              - Checks if item is discontinued -> raises ORA-20001
--              - Inserts shipment record with SYSDATE
--              - Updates items stock quantity (+ quantity)
--              - NO COMMIT inside the procedure!
-- ==============================================================================

PROMPT [05_PROCEDURES] Compiling Core Stored Procedure REGISTER_SHIPMENT...

CREATE OR REPLACE PROCEDURE register_shipment (
    p_item_id     IN  shipments.itemid%TYPE,
    p_supplier_id IN  shipments.supplierid%TYPE,
    p_quantity    IN  shipments.quantity%TYPE,
    p_unit_cost   IN  items.unitcost%TYPE,
    p_shipment_id OUT shipments.shipmentid%TYPE
) AS
    v_is_discontinued items.isdiscontinued%TYPE;
    v_total_cost      NUMBER(12,2);
BEGIN
    -- 1. Input Validation
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Shipment quantity must be strictly positive (> 0).');
    END IF;

    IF p_unit_cost IS NULL OR p_unit_cost < 0 THEN
        RAISE_APPLICATION_ERROR(-20003, 'Unit cost cannot be negative.');
    END IF;

    -- 2. Verify Item Existence and Discontinued Status
    BEGIN
        SELECT isdiscontinued
        INTO v_is_discontinued
        FROM items
        WHERE itemid = p_item_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20004, 'Specified Item ID (' || p_item_id || ') does not exist in inventory.');
    END;

    -- Crucial Rule: Discontinued items must NOT be registered
    IF v_is_discontinued = 1 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Cannot register shipment for a discontinued item (Item ID: ' || p_item_id || ').');
    END IF;

    -- 3. Calculate Total Cost & Generate PK
    v_total_cost := p_quantity * p_unit_cost;
    p_shipment_id := seq_shipments.NEXTVAL;

    -- 4. Insert Shipment Record (Audit trigger TRG_SHIPMENTS_LOG fires automatically)
    INSERT INTO shipments (shipmentid, itemid, supplierid, shipmentdate, quantity, totalcost)
    VALUES (p_shipment_id, p_item_id, p_supplier_id, SYSDATE, p_quantity, v_total_cost);

    -- 5. Restock Inventory: Increment Item Stock Quantity
    UPDATE items
    SET stockquantity = stockquantity + p_quantity
    WHERE itemid = p_item_id;

    -- NOTE: DO NOT COMMIT inside this procedure per Project 14 Rule (e) specifications!
    -- Transaction boundary is controlled by the caller.

EXCEPTION
    WHEN OTHERS THEN
        RAISE;
END register_shipment;
/

PROMPT [05_PROCEDURES] REGISTER_SHIPMENT compiled successfully!
