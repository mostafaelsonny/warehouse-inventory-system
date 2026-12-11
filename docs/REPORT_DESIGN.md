# Reporting Architecture & Analytical Query Design (`DB-06`)

- **Project:** Warehouse Inventory System (Oracle Database 2 — Project 14)
- **Trello Task:** `DB-06` (Day 1 Design Deliverable; implemented and verified in `DB-14`)
- **Owner:** Febronia (`febroniaadel`) — QA & Reporting Lead
- **Branch:** `feature/reporting-tests`
- **Target Requirements:** Project 14 — Parts `(f)` and `(g)`, General Rules Section 4

---

## 1. Objective & Scope

This document defines the architecture and SQL/PL-SQL design for the reporting layer of the Warehouse Inventory System:

1. **Part (f) — Explicit Cursor Reporting Block:** Iterates over every shipment record joined with its item and supplier metadata, prints shipment details via `DBMS_OUTPUT.PUT_LINE`, and classifies each item's current warehouse state using a strict `IF / ELSIF / ELSE` priority chain (`DISCONTINUED ITEM` → `LOW STOCK` → `IN STOCK`).
2. **Part (g) — Additional Analytical SQL Query:** Joins at least two project tables (`SUPPLIERS` and `SHIPMENTS`) to provide supplier-level delivery performance metrics without repeating `V_SHIPMENTS_DETAILS`.

### Upstream Dependencies
- **Schema & Constraints (`DB-03` / `DB-08`):** Relies on canonical column names `ITEMS.ItemID`, `ITEMS.Name`, `ITEMS.Category`, `ITEMS.StockQuantity`, `ITEMS.IsDiscontinued`, `SUPPLIERS.SupplierID`, `SUPPLIERS.Name`, `SHIPMENTS.ShipmentID`, `SHIPMENTS.ItemID`, `SHIPMENTS.SupplierID`, `SHIPMENTS.ShipDate`, `SHIPMENTS.Quantity`, and `SHIPMENTS.TotalCost`.
- **Seed & User 2 Data (`DB-11`):** Final execution and screenshot capture depend on reference rows (`>= 5` items, `>= 5` suppliers), historical shipments (`>= 5` inserted by `USER2`), and marking Item `105` discontinued (`IsDiscontinued = 1`) **after** historical shipments are loaded.

---

## 2. Part (f): Explicit Cursor Inventory Reporting Block

### 2.1 Base Joined Query Design
The cursor joins all three operational tables with deterministic ordering (`ORDER BY s.shipmentid`) and avoids any Cartesian product by joining on primary/foreign keys:

```sql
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
JOIN items i      ON s.itemid = i.itemid
JOIN suppliers sp ON s.supplierid = sp.supplierid
ORDER BY s.shipmentid;
```

### 2.2 Status Classification Priority Rules
Per Project 14 Part (f) and General Rules Section 4:
1. **Priority 1 (`IsDiscontinued = 1`):** Must output `'DISCONTINUED ITEM'` **first**, even if `StockQuantity < 20` (for example, seed Item `105` has `StockQuantity = 5` and `IsDiscontinued = 1`, so it must evaluate to `'DISCONTINUED ITEM'`, not `'LOW STOCK'`).
2. **Priority 2 (`StockQuantity < 20`):** Must output `'LOW STOCK'` for active items below threshold `20`.
3. **Priority 3 (Otherwise):** Must output `'IN STOCK'` for active items with `StockQuantity >= 20`.
4. **Output Coverage:** General Rules Section 4 requires at least two different branches to appear in the output; with the planned seed data (Items `101–106`), all **three** branches appear.

```mermaid
flowchart TD
    A["Fetch cursor record r_rec (Shipments + Items + Suppliers)"] --> B{"r_rec.isdiscontinued = 1?"}
    B -- Yes --> C["v_status := 'DISCONTINUED ITEM'"]
    B -- No --> D{"r_rec.stockquantity < 20?"}
    D -- Yes --> E["v_status := 'LOW STOCK'"]
    D -- No --> F["v_status := 'IN STOCK'"]
    C --> G["DBMS_OUTPUT.PUT_LINE(item, category, supplier, shipdate, qty, cost, v_status)"]
    E --> G
    F --> G
```

### 2.3 PL/SQL Block Blueprint (`sql/07_reporting/01_inventory_cursor_report.sql`)
- Uses `SET SERVEROUTPUT ON SIZE UNLIMITED` so all lines print in SQL*Plus / SQL Developer.
- Uses an explicit cursor (`CURSOR c_shipment_report IS ...`) with a `Cursor FOR LOOP` (`FOR r_rec IN c_shipment_report LOOP ... END LOOP;`), which handles cursor `OPEN`, `FETCH`, and `CLOSE` automatically.
- Formats output columns with `RPAD`/`LPAD` and `TO_CHAR(r_rec.shipdate, 'YYYY-MM-DD')` plus summary counters for total reported shipments and per-status counts.
- **Note on Temporal Semantics:** `IsDiscontinued` and `StockQuantity` reflect the item's **current** state in `ITEMS`, while `ShipDate`, `Quantity`, and `TotalCost` reflect each historical `SHIPMENTS` row.

---

## 3. Part (g): Additional Analytical SQL Query

### 3.1 Design Rules
- Must join at least two project tables.
- Must return useful analytical information.
- Must **not** simply repeat View 1 (`V_SHIPMENTS_DETAILS`, which lists shipment line items with item name, category, and supplier name).

### 3.2 Selected Analytical Query: Supplier Delivery Performance Summary
Matches Project 14 Part (g)'s suggestion ("suppliers with number of shipments, total quantity and total cost"), enhanced with `LEFT OUTER JOIN` so suppliers with zero shipments are also visible with `0` totals (`NVL`), and ordered by total expenditure descending:

```sql
SELECT
    sp.supplierid,
    sp.name                         AS supplier_name,
    sp.phone                        AS supplier_phone,
    COUNT(s.shipmentid)             AS total_shipments,
    NVL(SUM(s.quantity), 0)         AS total_quantity_supplied,
    NVL(SUM(s.totalcost), 0)        AS total_shipment_cost,
    ROUND(NVL(AVG(s.totalcost), 0), 2) AS avg_cost_per_shipment
FROM suppliers sp
LEFT OUTER JOIN shipments s
    ON sp.supplierid = s.supplierid
GROUP BY sp.supplierid, sp.name, sp.phone
ORDER BY total_shipment_cost DESC, sp.supplierid ASC;
```

### 3.3 Why This Complements Existing Views
- `V_SHIPMENTS_DETAILS` is row-level per shipment (unaggregated).
- `V_SHIPMENTS_SUMMARY` aggregates shipments **per item `Category`**.
- The Part (g) query aggregates performance **per `Supplier`** and exposes suppliers with zero deliveries via `LEFT OUTER JOIN`, filling the vendor-analytics gap.

---

## 4. Target Deliverables & Implementation Alignment

| Artifact | Card | Current Status in Repo | Action Planned |
|---|---|---|---|
| `docs/REPORT_DESIGN.md` | `DB-06` | Approved & merged in `develop` | Complete Part (f) & (g) design reference |
| `docs/TEST_CASES.md` | `DB-06` | Approved & merged in `develop` | Unified team test matrix (`Parts a–k`) |
| `sql/07_reporting/01_inventory_cursor_report.sql` | `DB-14` | Implemented, merged & verified | Executed in `run_all.sql` Step 8 (`docs/screenshots/05_cursor_report.png`) |
| `sql/07_reporting/02_analytical_queries.sql` | `DB-14` | Implemented, merged & verified | Executed in `run_all.sql` Step 8 (`docs/screenshots/06_additional_query.png`) |
