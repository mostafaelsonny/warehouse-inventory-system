# Warehouse Inventory System — Analytical Functions Design (`DB-05`)

- **Trello Card:** `[Day 1] DB-05: SQL Joins, Aggregation & Analytical Functions Design`
- **Project:** Warehouse Inventory System (Project 14)
- **Owner:** Rovan (`rovanrafaat` — Functions & Views Developer)
- **Branch:** `feature/functions-views`
- **Target Specification:** Project 14 Part `(d)` & General Rules Sections `1`, `2`, `4`, and Section `5` (`PL/SQL Functions`)

---

## 1. Objective & Strategic Context

This document defines the mathematical formulas, join logic, edge-case handling, and Pure SQL verification queries for the three analytical functions required in **Project 14 Part (d)** prior to PL/SQL compilation in **DB-12** (`sql/04_functions/01_analytical_functions.sql`):

1. **Average Shipment Cost by Item Category** (`fn_avg_shipment_cost_by_category`)
2. **Total Shipment Cost by Supplier** (`fn_total_shipment_cost_by_supplier`)
3. **Most Shipped Item by Total Quantity** (`fn_most_shipped_item`)

All designs strictly follow **General Rules Section 4** and **PL/SQL Section 5** rules:
- Numeric aggregate functions (`AVG`, `SUM`) return `NUMBER` and must return `0` (via `NVL`) when no matching rows exist rather than `NULL`.
- The "most shipped" function returns `VARCHAR2` (the item's `Name`), breaks ties deterministically using the smallest primary key (`MIN(ItemID)` / `ORDER BY ... , i.ItemID ASC`), and returns a clear non-null fallback (`'NO_SHIPMENTS_FOUND'`) when `SHIPMENTS` is empty.
- All functions are read-only (`SELECT` only; no DML) so they can be invoked directly inside SQL queries (`SELECT fn(...) FROM dual`) without raising `ORA-14551`.

---

## 2. Schema Contract & Dependencies

This design aligns with the canonical relational schema in `sql/02_schema/01_create_tables.sql` and Monzer's `DB-03` specification (`docs/DATABASE_DESIGN.md`, merged in PR `#1`):

| Table | Role | Columns Used by Part `(d)` | Oracle Data Type | Constraints / Notes |
| :--- | :--- | :--- | :--- | :--- |
| `ITEMS` | Reference | `ITEMID` (PK), `NAME`, `CATEGORY`, `ISDISCONTINUED` | `NUMBER(10)`, `VARCHAR2(100)`, `VARCHAR2(50)`, `NUMBER(1)` | `CATEGORY` indexed (`idx_items_category`). Historical shipments of discontinued items remain valid in aggregations. |
| `SUPPLIERS` | Reference | `SUPPLIERID` (PK), `NAME` | `NUMBER(10)`, `VARCHAR2(100)` | Referenced by `SHIPMENTS.SUPPLIERID`. |
| `SHIPMENTS` | Transaction | `SHIPMENTID` (PK), `ITEMID` (FK), `SUPPLIERID` (FK), `QUANTITY`, `TOTALCOST` | `NUMBER(10)`, `NUMBER(10)`, `NUMBER(10)`, `NUMBER(10)`, `NUMBER(10,2)` | `QUANTITY > 0`, `TOTALCOST >= 0`. No `Status` column exists in Project 14, so all shipment rows are included. |

> **Discontinued Items & Aggregation Scope Note:** General Rules Section 3 states that cancelled or dropped records are ignored by Part `(d)` functions unless a project says otherwise. Because Project 14 (`SHIPMENTS`) has **no `Status` column**, that exclusion rule has nothing to apply to: `ITEMS.ISDISCONTINUED = 1` blocks only future shipments in `REGISTER_SHIPMENT`, while historical shipments already recorded before an item was marked discontinued (such as Item `105`'s `2000.00` shipment) remain included in all aggregations. Consequently, the `'Electronics'` average is `(12000 + 1750 + 2000) / 3 = 5250`, not `(12000 + 1750) / 2 = 6875`.

### Dependencies
- **Upstream (Depends On):**
  - `DB-03` (Monzer): Canonical table/column names and data types (ready for parallel SQL design).
  - `DB-08` & `DB-11` (Monzer + Yousef): Live tables and seed/historical shipments executed under `USER1` / `USER2` (required before live execution in `DB-12`).
  - Team Leader (Mostafa): Approval of this design draft and final naming alignment before `DB-12`.
- **Downstream (Required By):**
  - `DB-12` (Rovan): Compiling the three PL/SQL functions in `sql/04_functions/01_analytical_functions.sql`.
  - `DB-19` & `DB-21` (Mostafa): Pipeline integration (`run_all.sql`).
  - `DB-20` & `DB-24` (Febronia): Automated test verification (`sql/10_tests/01_automated_test_suite.sql`).

---

## 3. SQL Join & Oracle Syntax Principles

1. **Oracle Table Alias Rule (`Database2_Section2.pdf`):** Never use `AS` before a table alias in Oracle SQL (use `FROM shipments s JOIN items i`, not `FROM shipments AS s`). `AS` is used only for column aliases.
2. **`INNER JOIN` vs `LEFT JOIN` in Aggregation:**
   - For **scalar lookups** (`fn_avg_shipment_cost_by_category`, `fn_most_shipped_item`), an `INNER JOIN` between `SHIPMENTS` and `ITEMS` restricts the calculation to actual shipment records, while `NVL(AVG(s.TotalCost), 0)` ensures empty/unmatched categories return `0` instead of `NULL`.
   - For **full-coverage diagnostic verification** (inspecting all categories or all suppliers including those with zero shipments), `LEFT JOIN` from `ITEMS` or `SUPPLIERS` to `SHIPMENTS` preserves rows with no shipments so zero-activity entities are not silently dropped.
3. **Case-Insensitive Category Filtering:** Filter categories using `UPPER(i.Category) = UPPER(p_category)` so `'electronics'`, `'ELECTRONICS'`, and `'Electronics'` produce identical results.
4. **Anchored Types (`PL/SQL Section 5`):** Parameters and return/local variables in `DB-12` will use `%TYPE` (`items.category%TYPE`, `suppliers.supplierid%TYPE`, `items.name%TYPE`) to remain resilient to column size changes.

---

## 4. Detailed Function Designs & Pure SQL Queries

### 4.1 Function 1 — Average Shipment Cost by Category

- **Planned PL/SQL Signature:**
  ```sql
  fn_avg_shipment_cost_by_category(p_category IN items.category%TYPE) RETURN NUMBER
  ```
- **Mathematical Formula:**
  $$\text{AvgCost}(\text{category}) = \begin{cases} \dfrac{\sum_{s \in S_{\text{cat}}} s.\text{TotalCost}}{|S_{\text{cat}}|} & \text{if } |S_{\text{cat}}| > 0 \\ 0 & \text{if } |S_{\text{cat}}| = 0 \end{cases}$$
- **Pure SQL Verification Query (Single Category):**
  ```sql
  SELECT NVL(AVG(s.TotalCost), 0) AS avg_shipment_cost
  FROM shipments s
  JOIN items i
    ON s.ItemID = i.ItemID
  WHERE UPPER(i.Category) = UPPER(:p_category);
  ```
- **Pure SQL Diagnostic Query (All Categories via `LEFT JOIN` — No Dropped Categories):**
  ```sql
  SELECT i.Category,
         COUNT(s.ShipmentID)        AS shipment_count,
         NVL(AVG(s.TotalCost), 0)   AS avg_shipment_cost
  FROM items i
  LEFT JOIN shipments s
    ON i.ItemID = s.ItemID
  GROUP BY i.Category
  ORDER BY i.Category;
  ```
- **Edge Cases Handled:**
  - Category has multiple shipments → returns arithmetic mean of `s.TotalCost`.
  - Category exists in `ITEMS` with 0 shipments → `AVG(s.TotalCost)` evaluates to `NULL`, `NVL(..., 0)` converts it to `0`.
  - Non-existent category or `NULL` input → `NVL(..., 0)` returns `0`.
  - Mixed-case input (`'electronics'`) → matched accurately via `UPPER(...)`.

---

### 4.2 Function 2 — Total Shipment Cost by Supplier

- **Planned PL/SQL Signature:**
  ```sql
  fn_total_shipment_cost_by_supplier(p_supplier_id IN suppliers.supplierid%TYPE) RETURN NUMBER
  ```
- **Mathematical Formula:**
  $$\text{TotalCost}(\text{supplier}) = \begin{cases} \sum_{s \in S_{\text{sup}}} s.\text{TotalCost} & \text{if } |S_{\text{sup}}| > 0 \\ 0 & \text{if } |S_{\text{sup}}| = 0 \end{cases}$$
- **Pure SQL Verification Query (Single Supplier):**
  ```sql
  SELECT NVL(SUM(s.TotalCost), 0) AS supplier_total_cost
  FROM shipments s
  WHERE s.SupplierID = :p_supplier_id;
  ```
  *(Note: Because `SHIPMENTS.SupplierID` has a mandatory Foreign Key to `SUPPLIERS.SupplierID`, querying `SHIPMENTS` directly avoids an unnecessary join for a single ID lookup; a join with `SUPPLIERS` is used below when displaying supplier names across all suppliers.)*
- **Pure SQL Diagnostic Query (All Suppliers via `LEFT JOIN` — Includes Zero-Shipment Suppliers):**
  ```sql
  SELECT sp.SupplierID,
         sp.Name                      AS supplier_name,
         COUNT(s.ShipmentID)          AS shipment_count,
         NVL(SUM(s.TotalCost), 0)     AS supplier_total_cost
  FROM suppliers sp
  LEFT JOIN shipments s
    ON sp.SupplierID = s.SupplierID
  GROUP BY sp.SupplierID, sp.Name
  ORDER BY sp.SupplierID;
  ```
- **Edge Cases Handled:**
  - Supplier has 1 or more shipments → returns exact sum of `s.TotalCost`.
  - Existing supplier with 0 shipments → `SUM(s.TotalCost)` is `NULL`, `NVL(..., 0)` returns `0`.
  - Non-existent `SupplierID` or `NULL` input → `NVL(..., 0)` returns `0`.

---

### 4.3 Function 3 — Most Shipped Item (with Tie-Breaker)

- **Planned PL/SQL Signature:**
  ```sql
  fn_most_shipped_item RETURN VARCHAR2
  ```
- **Mathematical Formula:**
  1. Aggregate total shipped units per item: $Q(i) = \sum_{s \in S_i} s.\text{Quantity}$.
  2. Select the item maximizing $Q(i)$; if two or more items share the maximum $Q(i)$, select the item with $\min(i.\text{ItemID})$.
  3. Return $i.\text{Name}$; if $S = \emptyset$ (no shipments exist), return `'NO_SHIPMENTS_FOUND'`.
- **Pure SQL Verification Query (Top-1 Winner with Tie-Breaker):**
  ```sql
  SELECT i.Name AS most_shipped_item
  FROM items i
  JOIN shipments s
    ON i.ItemID = s.ItemID
  GROUP BY i.ItemID, i.Name
  ORDER BY SUM(s.Quantity) DESC, i.ItemID ASC
  FETCH FIRST 1 ROW ONLY;
  ```
- **Pure SQL Verification Query (Empty-Table Safe Wrapper):**
  ```sql
  SELECT NVL(
      (
          SELECT i.Name
          FROM items i
          JOIN shipments s
            ON i.ItemID = s.ItemID
          GROUP BY i.ItemID, i.Name
          ORDER BY SUM(s.Quantity) DESC, i.ItemID ASC
          FETCH FIRST 1 ROW ONLY
      ),
      'NO_SHIPMENTS_FOUND'
  ) AS most_shipped_item
  FROM dual;
  ```
  *(In PL/SQL during `DB-12`, an explicit `EXCEPTION WHEN NO_DATA_FOUND THEN RETURN 'NO_SHIPMENTS_FOUND';` block achieves the exact same behavior cleanly.)*
- **Pure SQL Diagnostic Query (Full Ranking Breakdown):**
  ```sql
  SELECT i.ItemID,
         i.Name,
         NVL(SUM(s.Quantity), 0) AS total_shipped_qty
  FROM items i
  LEFT JOIN shipments s
    ON i.ItemID = s.ItemID
  GROUP BY i.ItemID, i.Name
  ORDER BY total_shipped_qty DESC, i.ItemID ASC;
  ```
- **Edge Cases Handled:**
  - Normal dataset → returns `Name` of the item with highest `SUM(s.Quantity)`.
  - Tie between 2+ items → `ORDER BY SUM(s.Quantity) DESC, i.ItemID ASC` deterministically selects the item with the smallest `ItemID`.
  - Empty `SHIPMENTS` table → returns `'NO_SHIPMENTS_FOUND'` instead of raising an unhandled `NO_DATA_FOUND` or returning `NULL`.
  - Discontinued item with historical shipments → still counted accurately if it has the highest historical quantity, because `SHIPMENTS` records actual inbound history.

---

## 5. Mathematical & Edge-Case Verification Matrix

Using the approved seed/historical dataset in `sql/03_data/01_seed_reference_data.sql`:

| Shipment # | ItemID | Item Name | Category | SupplierID | Quantity | TotalCost |
| :---: | :---: | :--- | :--- | :---: | :---: | :---: |
| 1 | 101 | Enterprise Laptop 15-inch | Electronics | 201 | 10 | 12,000.00 |
| 2 | 102 | Wireless Ergonomic Mouse | Electronics | 202 | 50 | 1,750.00 |
| 3 | 103 | Executive Mesh Office Chair | Furniture | 203 | 12 | 3,000.00 |
| 4 | 104 | Standing Desk Converter 36 | Furniture | 204 | 8 | 1,440.00 |
| 5 | 105 | Legacy Dot-Matrix Printer | Electronics | 202 | 5 | 2,000.00 |
| 6 | 106 | Heavy Duty Metal Storage Rack | Storage | 205 | 20 | 6,400.00 |

### Verification Cases

Expected outputs are computed on the six seeded shipments, before the automated test suite runs. *(After a full `@run_all.sql` execution, `sql/10_tests/01_automated_test_suite.sql` commits an additional shipment for Item `101`, Supplier `201`, Quantity `15`, `TotalCost = 18,000.00`, so `'Electronics'` returns `8437.50`, Supplier `201` returns `30000`, and `fn_most_shipped_item` still returns `'Wireless Ergonomic Mouse'` since `25 < 50`.)*

| Test ID | Target Function | Input / Scenario | Mathematical Check | Expected Output |
| :--- | :--- | :--- | :--- | :--- |
| `TC-F1-01` | `fn_avg_shipment_cost_by_category` | `'Electronics'` | $(12000 + 1750 + 2000) / 3 = 15750 / 3$ *(includes historical Item `105`, not `6875`)* | `5250` (or `5250.00`) |
| `TC-F1-02` | `fn_avg_shipment_cost_by_category` | `'electronics'` (lowercase) | Case-insensitive `UPPER(...)` match | `5250` |
| `TC-F1-03` | `fn_avg_shipment_cost_by_category` | `'Furniture'` | $(3000 + 1440) / 2 = 4440 / 2$ | `2220` |
| `TC-F1-04` | `fn_avg_shipment_cost_by_category` | `'Storage'` | $6400 / 1$ | `6400` |
| `TC-F1-05` | `fn_avg_shipment_cost_by_category` | `'NonExistent'` / no shipments | `NVL(NULL, 0)` | `0` |
| `TC-F2-01` | `fn_total_shipment_cost_by_supplier` | `201` (`Global Logistics Corp`) | $12000$ | `12000` |
| `TC-F2-02` | `fn_total_shipment_cost_by_supplier` | `202` (`Tech Supply Hub`) | $1750 + 2000$ | `3750` |
| `TC-F2-03` | `fn_total_shipment_cost_by_supplier` | `999` (no shipments) | `NVL(NULL, 0)` | `0` |
| `TC-F3-01` | `fn_most_shipped_item` | Seed dataset | Max qty is `50` (`ItemID = 102`) vs `20`, `12`, `10`, `8`, `5` | `'Wireless Ergonomic Mouse'` |
| `TC-F3-02` | `fn_most_shipped_item` | **Tie scenario** (hypothetical `+40` qty on `ItemID = 101`) | Both `101` and `102` have `50`; `MIN(ItemID) = 101` | `'Enterprise Laptop 15-inch'` |
| `TC-F3-03` | `fn_most_shipped_item` | **Empty `SHIPMENTS` table** | 0 rows → fallback handler | `'NO_SHIPMENTS_FOUND'` |

---

## 6. Alignment Notes for `DB-12` (Resolved Per Review)

During repository inspection, naming differences were found between the **DB-05** Trello card and the existing implementation/test suite (`sql/04_functions/01_analytical_functions.sql` and `sql/10_tests/01_automated_test_suite.sql`), while the **DB-12** Trello card already uses the implementation names:

| Item | DB-05 Card Draft | Adopted Canonical Name (`DB-12` Card, `01_analytical_functions.sql` & `01_automated_test_suite.sql`) |
| :--- | :--- | :--- |
| Function 1 Name | `FN_AVG_SHIPMENT_COST_BY_CAT` | `fn_avg_shipment_cost_by_category` |
| Function 2 Name | `FN_SUPPLIER_TOTAL_COST` | `fn_total_shipment_cost_by_supplier` |
| Function 3 Name | `FN_MOST_SHIPPED_ITEM` | `fn_most_shipped_item` |
| Empty Table Return | `'NO SHIPMENTS'` | `'NO_SHIPMENTS_FOUND'` |
| Local Variable Type / Rounding | Raw `NUMBER` (`AVG`/`SUM`) | `shipments.totalcost%TYPE` / `NUMBER(14,2)` with `ROUND(..., 2)` |

**Resolution:** This design document standardizes all planned PL/SQL signatures, references, and `TC-F3-03` on the canonical long names (`fn_avg_shipment_cost_by_category`, `fn_total_shipment_cost_by_supplier`, `fn_most_shipped_item`) and `'NO_SHIPMENTS_FOUND'` (matching the updated `DB-05` and `DB-12` Trello cards, `sql/04_functions/01_analytical_functions.sql`, and `sql/10_tests/01_automated_test_suite.sql`) so `DB-12`, `DB-17`, `DB-20`, and `DB-24` remain consistent without altering any `.sql` files in this PR.

---

## 7. `DB-05` Acceptance Criteria Checklist

- [x] Studied and applied General Rules Section 4 & PL/SQL Section 5 standards (`CREATE FUNCTION`, `RETURN`, `DUAL`, `%TYPE`, `NVL`, tie-breaker).
- [x] Studied `INNER JOIN` vs `LEFT JOIN` behavior from Sections 1 & 2 and documented join rationale.
- [x] Designed all three analytical functions and Pure SQL verification queries.
- [x] Handled `NULL` / empty-result cases via `NVL` and tie-breaking via `i.ItemID ASC`.
- [x] Verified mathematical accuracy against the project seed dataset (`01_seed_reference_data.sql`).
- [x] Team Leader (`mostafaelsonny`) review and approval via PR to `develop`.
