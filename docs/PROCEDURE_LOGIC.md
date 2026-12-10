# PL/SQL Logic Architecture: `REGISTER_SHIPMENT`

- **Project:** Warehouse Inventory System (Oracle Database 2 — Project 14)
- **Trello Task:** `DB-04`
- **Owner:** Ebrahim (`elgeneral`) — PL/SQL Developer
- **Branch:** `feature/procedures`
- **Target Requirement:** Project 14 — Part (e) & General Rules Section 4

---

## 1. Objective & Business Context

The stored procedure `REGISTER_SHIPMENT` is the core transactional business-logic unit of the Warehouse Inventory System. Whenever a new shipment arrives from a supplier, `REGISTER_SHIPMENT` validates the input and item status, calculates total cost from the item's unit cost, records the shipment in `SHIPMENTS` (which automatically triggers audit logging in `SHIPMENTS_LOG` via `TRG_SHIPMENTS_LOG`), and increments the item's `StockQuantity` in `ITEMS`.

---

## 2. Procedure Signature & Variables

```sql
CREATE OR REPLACE PROCEDURE register_shipment (
    p_item_id     IN  shipments.itemid%TYPE,
    p_supplier_id IN  shipments.supplierid%TYPE,
    p_quantity    IN  shipments.quantity%TYPE
)
```

### Parameters (`IN`)
| Parameter | Anchored Type | Description |
| :--- | :--- | :--- |
| `p_item_id` | `shipments.itemid%TYPE` | Target item identifier (`ITEMS.ItemID`). |
| `p_supplier_id` | `shipments.supplierid%TYPE` | Supplying vendor identifier (`SUPPLIERS.SupplierID`). |
| `p_quantity` | `shipments.quantity%TYPE` | Number of units received (must be `> 0`). |

### Local Variables
| Variable | Anchored / PL/SQL Type | Purpose |
| :--- | :--- | :--- |
| `v_is_discontinued` | `items.isdiscontinued%TYPE` | Stores `0` (active) or `1` (discontinued) for the item. |
| `v_unit_cost` | `items.unitcost%TYPE` | Unit cost fetched from `ITEMS` to compute `TotalCost`. |
| `v_supplier_count` | `NUMBER` | Verifies whether `p_supplier_id` exists in `SUPPLIERS`. |
| `v_total_cost` | `shipments.totalcost%TYPE` | Computed as `p_quantity * v_unit_cost`. |

---

## 3. Logic Flowchart

```mermaid
flowchart TD
    A["Start REGISTER_SHIPMENT(p_item_id, p_supplier_id, p_quantity)"] --> B{"p_quantity IS NULL OR <= 0?"}
    B -- Yes --> E1["RAISE_APPLICATION_ERROR(-20002, 'Quantity must be > 0')"]
    B -- No --> C["SELECT isdiscontinued, unitcost INTO ... FROM items WHERE itemid = p_item_id"]
    C -- NO_DATA_FOUND --> E2["RAISE_APPLICATION_ERROR(-20003, 'Item does not exist')"]
    C -- Found --> D{"v_is_discontinued = 1?"}
    D -- Yes --> E3["RAISE_APPLICATION_ERROR(-20001, 'Item is discontinued')"]
    D -- No --> F["SELECT COUNT(*) INTO v_supplier_count FROM suppliers WHERE supplierid = p_supplier_id"]
    F --> G{"v_supplier_count = 0?"}
    G -- Yes --> E4["RAISE_APPLICATION_ERROR(-20004, 'Supplier does not exist')"]
    G -- No --> H["v_total_cost := p_quantity * v_unit_cost"]
    H --> I["INSERT INTO shipments (shipmentid, itemid, supplierid, shipdate, quantity, totalcost) VALUES (seq_shipments.NEXTVAL, p_item_id, p_supplier_id, SYSDATE, p_quantity, v_total_cost);"]
    I --> J["Auto-fire Trigger: TRG_SHIPMENTS_LOG inserts audit row into SHIPMENTS_LOG"]
    J --> K["UPDATE items SET stockquantity = stockquantity + p_quantity WHERE itemid = p_item_id"]
    K --> L["End Procedure (NO COMMIT inside; caller controls transaction)"]
```

---

## 4. Step-by-Step Execution Algorithm

1. **Validate Quantity:**
   - If `p_quantity IS NULL OR p_quantity <= 0`, raise custom error **`-20002`** (`'Shipment quantity must be strictly positive (> 0).'`).
2. **Verify Item Existence & Fetch Details:**
   - Query `ITEMS` for `isdiscontinued` and `unitcost` using `SELECT ... INTO`.
   - Catch `NO_DATA_FOUND` and raise custom error **`-20003`** (`'Specified Item ID (...) does not exist.'`).
3. **Enforce Discontinued Item Rule (Part e Mandatory Rule):**
   - If `v_is_discontinued = 1`, immediately abort and raise **`RAISE_APPLICATION_ERROR(-20001, 'Cannot register shipment for discontinued item ID: ' || p_item_id)`**.
4. **Verify Supplier Existence:**
   - Check `SUPPLIERS` with `SELECT COUNT(*)`. If `0`, raise custom error **`-20004`** (`'Specified Supplier ID (...) does not exist.'`).
5. **Compute Total Cost & Insert Shipment:**
   - Calculate `v_total_cost := p_quantity * v_unit_cost`.
   - Insert into `SHIPMENTS` using `seq_shipments.NEXTVAL` and `SYSDATE`.
   - The `AFTER INSERT OR UPDATE` row trigger `TRG_SHIPMENTS_LOG` fires automatically and writes an `'INSERT'` audit record to `SHIPMENTS_LOG`.
6. **Update Item Stock:**
   - Run `UPDATE items SET stockquantity = stockquantity + p_quantity WHERE itemid = p_item_id;`.

---

## 5. Transaction Management & Atomicity Rules

- **No `COMMIT` Inside Procedure:** Per General Rules Section 4, `REGISTER_SHIPMENT` **must not** contain `COMMIT` or `ROLLBACK`. Transaction boundaries are controlled exclusively by the calling block or session (e.g., `User 1`, `User 2`, or automated test scripts).
- **Atomicity:** Because all validations occur before DML statements—and any unhandled or re-raised exception aborts the PL/SQL call—a failed invocation never leaves a partial state (no shipment row, no audit log row, and no stock increment).

---

## 6. Initial Test Cases Matrix

| Test ID | Scenario | Sample Inputs (`item_id`, `supplier_id`, `qty`) | Expected Result / Error Code | Verification Check |
| :--- | :--- | :--- | :--- | :--- |
| **TC-01** | **Valid Shipment** (Active Item) | `(101, 201, 15)` | Success (no error) | New row in `SHIPMENTS`, `TotalCost = 15 * UnitCost`, `ITEMS.StockQuantity` increased by `15`, `'INSERT'` row added in `SHIPMENTS_LOG`. |
| **TC-02** | **Discontinued Item** (Part e Rule) | `(105, 202, 10)` | `ORA-20001` | Transaction aborted; no row inserted in `SHIPMENTS` or `SHIPMENTS_LOG`; `StockQuantity` unchanged. |
| **TC-03** | **Zero or Negative Quantity** | `(101, 201, 0)` or `(101, 201, -5)` | `ORA-20002` | Rejected at Step 1; no DML executed. |
| **TC-04** | **Non-Existent Item ID** | `(9999, 201, 10)` | `ORA-20003` | `NO_DATA_FOUND` caught at Step 2; no DML executed. |
| **TC-05** | **Non-Existent Supplier ID** | `(101, 9999, 10)` | `ORA-20004` | Rejected at Step 4; no DML executed. |
