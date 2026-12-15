# 📦 Warehouse Inventory System — Final Technical Project Report
**Oracle Database 2 Practical Project (Project 14 — 15-Mark Official Grading Rubric)**

| Field | Details |
|---|---|
| **Project Title** | Warehouse Inventory System (Project 14) |
| **Database Engine** | Oracle AI Database 26ai Free — Release `23.26.4.0.0` (Multitenant PDB: `FREEPDB1`) |
| **Client & Verification** | Oracle SQL*Plus (`23.26.4.0.0`) — Live End-to-End Verification |
| **Repository** | `https://github.com/mostafaelsonny/warehouse-inventory-system` |
| **Trello Sprint Board** | `https://trello.com/b/gDM77eYl/db-warehouse-inventory-system-7-day-sprint` |
| **Date** | December 15, 2026 |
| **Cover Sheet** | [`Project_Cover_Sheet.pdf`](Project_Cover_Sheet.pdf) (Official Format: [`specs/Database2_Project_Cover_Sheet.pdf`](specs/Database2_Project_Cover_Sheet.pdf)) |

---

## 1. Engineering Team & Role Distribution

| Member | GitHub Handle | Role | Assigned Deliverables |
|---|---|---|---|
| **Mostafa** | `@mostafaelsonny` | **Team Leader & Integration Engineer** | Git Governance, `run_all.sql` Pipeline, Concurrency Demos (Parts `i` & `j`), Code Review & Final Release |
| **Yousef** | `@youssefahmed36` | **Database Security Engineer (DBA)** | PDB Security Architecture, Roles/Users/Grants (Part `a`), `ALTER USER` & `V$SESSION` Audit (Part `c`), Blocking Monitor |
| **Monzer** | `@montherhassan` | **Database Design & SQL Engineer** | ERD & Data Dictionary, Schema DDL/Constraints/Sequences/Indexes (Part `b`), Audit Table & Trigger (Part `k`), Seed Data |
| **Ebrahim** | `@elgeneral` | **PL/SQL Developer** | Stored Procedure `REGISTER_SHIPMENT` (Part `e`), Custom Exception Logic (`-20001`..`-20004`), Validation Suite |
| **Rovan** | `@rovanrafaat` | **Functions & Views Developer** | Analytical Functions with `NVL` & Tie-Breaker (Part `d`), `V_SHIPMENTS_DETAILS` & `V_SHIPMENTS_SUMMARY` (Part `h`) |
| **Febronia** | `@febroniaadel` | **QA & Reporting Lead** | Explicit Cursor Status Report (Part `f`), Supplier Performance Query (Part `g`), Test Matrix & QA Evidence |

---

## 2. Executive Summary & Grading Rubric Coverage (15 Marks Total)

The **Warehouse Inventory System** implements a complete enterprise Oracle database architecture for inbound supplier shipments, automated audit logging, transactional stock control, analytical reporting, and multi-session concurrency control inside Pluggable Database **`FREEPDB1`**.

| Part | Weight | Requirement Summary | Primary Script(s) | Verification Evidence | Status |
|---|:---:|---|---|---|---|
| **(a)** | **2.0** | DBA → Manager (`MANAGER_ROLE`) → `USER1` (direct grants + `ADMIN OPTION` + `QUOTA UNLIMITED`) → `USER2` (`CREATE SESSION`, `SELECT` + `GRANT OPTION`, `INSERT/UPDATE`, `EXECUTE`, `>=5` shipments) + Dictionary Proof | `sql/01_security/01_security_setup.sql`, `privilege_verification.sql`, `sql/03_data/01_seed_reference_data.sql` | `db07_privilege_log.png`, `db07_user_grants.png`, `01_user2_shipments.png` | ✅ **PASS** |
| **(b)** | **1.0** | Tables `ITEMS`, `SUPPLIERS`, `SHIPMENTS`, sequences, PK/FK/CHECK/UNIQUE constraints, canonical types (`Phone VARCHAR2(20)`, `NUMBER(10,2)`, `ShipDate DATE`), `>=5` reference rows, Item `105` discontinued after historical shipments | `sql/02_schema/01_create_tables.sql`, `sql/03_data/01_seed_reference_data.sql` | `01_tables_creation.png`, `02_seed_data.png` | ✅ **PASS** |
| **(c)** | **0.5** | `MANAGER_USER` runs `ALTER USER` on `USER2` (keeping `OPEN`) and queries `V$SESSION` via `SYS_CONTEXT('USERENV','SID')` in the same session | `sql/09_admin_audit/alter_user_audit.sql`, `session_profiling.sql` | `db16_audit_log.png` | ✅ **PASS** |
| **(d)** | **1.5** | 3 Analytical Functions (`NVL 0`, tie-broken by `MIN(ItemID)`, tested via `SELECT ... FROM dual`) | `sql/04_functions/01_analytical_functions.sql`, `02_verify_functions.sql` | `04_functions_execution.png` | ✅ **PASS** |
| **(e)** | **1.5** | `REGISTER_SHIPMENT(p_item_id, p_supplier_id, p_quantity)` raising `-20001`..`-20004`, computing `TotalCost`, updating `StockQuantity`, **no internal `COMMIT`** | `sql/05_procedures/01_register_shipment.sql`, `sql/10_tests/01_automated_test_suite.sql` | `05_procedure_valid_and_exception_positive.png`, `05_procedure_valid_and_exception_ora20001.png`, `07_automated_test_suite.png` | ✅ **PASS** |
| **(f)** | **1.0** | Explicit Cursor `FOR LOOP` over joined query with `IF/ELSIF/ELSE` priority (`DISCONTINUED ITEM` → `LOW STOCK` → `IN STOCK`) | `sql/07_reporting/01_inventory_cursor_report.sql` | `05_cursor_report.png` | ✅ **PASS** |
| **(g)** | **0.5** | Additional multi-table analytical SQL query not repeating View 1 (`SUPPLIERS LEFT JOIN SHIPMENTS`) | `sql/07_reporting/02_analytical_queries.sql` | `06_additional_query.png` | ✅ **PASS** |
| **(h)** | **1.0** | Views `V_SHIPMENTS_DETAILS` and `V_SHIPMENTS_SUMMARY` (per Category) with `SELECT *` verification | `sql/06_views/01_relational_views.sql`, `02_verify_views.sql` | `07_views_output.png` | ✅ **PASS** |
| **(i)** | **1.0** | 3-session Row-Level Blocking demo on `SHIPMENTS` (`enq: TX - row lock contention`, `V$SESSION` blocker/waiter, clean resume) | `sql/08_concurrency/01_row_level_blocking_*.sql` | `08_concurrency_blocking.png`, `db22_concurrency_user2_resumed.png` | ✅ **PASS** |
| **(j)** | **1.0** | 2-session Circular Deadlock between `SHIPMENTS` and `ITEMS` producing `ORA-00060` + `ROLLBACK` in both sessions | `sql/08_concurrency/02_deadlock_*.sql` | `09_deadlock_ora00060.png` | ✅ **PASS** |
| **(k)** | **1.0** | `SHIPMENTS_LOG` table and `TRG_SHIPMENTS_LOG` (`AFTER INSERT OR UPDATE FOR EACH ROW`) with `INSERT` and `UPDATE` audit proof | `sql/02_schema/02_create_log_table_and_trigger.sql`, `sql/10_tests/01_automated_test_suite.sql` | `02_trigger_execution.png`, `07_automated_test_suite.png` | ✅ **PASS** |
| **(+)** | **3.0** | **Individual Question** — Answered live by each student during the project discussion (concept + code walkthrough + on-the-spot SQL modification) | `docs/DEFENSE_GUIDE.md` | Role-by-Role Viva Q&A + Live Challenge Drills | 🎯 **DEFENSE READY** |
| **Total** | **15.0** | **15 / 15 Oracle Objects `VALID` · 0 Unhandled Errors · 2x Idempotent Pipeline Verified (`12.0` Demo + `3.0` Individual)** | **`run_all.sql`** | **`10_run_all_success.png`** | ✅ **12 / 12 + 3 Viva** |

---

## 3. System Architecture & Entity Relationship Diagram (ERD)

![Figure 1 — Entity Relationship Diagram for the Warehouse Inventory System](ERD.png)

- **Reference Tables:** `ITEMS (ItemID PK, Name, Category, UnitCost, StockQuantity, IsDiscontinued)` and `SUPPLIERS (SupplierID PK, Name, Phone UNIQUE)`.
- **Transaction Table:** `SHIPMENTS (ShipmentID PK, ItemID FK, SupplierID FK, ShipDate, Quantity, TotalCost)`.
- **Audit Table:** `SHIPMENTS_LOG (LogID PK, ShipmentID, ActionType CHECK ('INSERT','UPDATE'), ActionTime TIMESTAMP DEFAULT SYSTIMESTAMP)`.
- **Sequences:** `SEQ_ITEMS (101)`, `SEQ_SUPPLIERS (201)`, `SEQ_SHIPMENTS (1001)`, `SEQ_SHIPMENTS_LOG (1)`.

---

## 4. Detailed Part-by-Part Technical Verification (`Parts a–k`)

> **Evidence Capture Methodology:** All 19 figures below originate directly from live **Oracle AI Database 26ai Free (`23.26.4.0.0`, `FREEPDB1`)** SQL*Plus executions. Figures `5` and `18` are direct VS Code integrated SQL*Plus terminal screenshots; Figures `2–4`, `6–17`, and `19` are full-output PNG renderings of saved SQL*Plus execution transcripts (including combined multi-session transcripts for Figures `16` and `17`) so that every output row, error code, and verification check is preserved without cropping or exposing connection passwords.

### Part (a): Multi-Level Security, Roles, Privileges, ADMIN/GRANT Options & `USER2` Ingestion [2 Marks]
- **Execution Chain:** `DBA (SYSDBA @ FREEPDB1)` creates `MANAGER_USER` and `MANAGER_ROLE` (`CREATE SESSION`, `CREATE USER`, `ALTER USER`, `GRANT ANY PRIVILEGE`, `SELECT ON SYS.V_$SESSION`, `SELECT ON SYS.V_$LOCK`) → `MANAGER_USER` creates `USER1` (direct grants + `CREATE SESSION WITH ADMIN OPTION` + `QUOTA UNLIMITED ON USERS`) and `USER2` → `USER1` grants `CREATE SESSION` to `USER2` and grants object privileges (`SELECT ON ITEMS WITH GRANT OPTION`, `SELECT ON SUPPLIERS`, `SELECT/INSERT/UPDATE ON SHIPMENTS`, `UPDATE ON ITEMS`, `SELECT ON SEQ_SHIPMENTS`, `EXECUTE ON REGISTER_SHIPMENT`).
- **Least Privilege Proof:** `USER2` has **zero privileges on `SHIPMENTS_LOG`** because `TRG_SHIPMENTS_LOG` executes with owner (`USER1`) rights (General Rules §4).

![Figure 2 — Part (a): DBA, Role, System, and Object Privilege Dictionary Verification (ADMIN_OPTION=YES and GRANTABLE=YES)](screenshots/db07_privilege_log.png)

![Figure 3 — Part (a): USER1 and USER2 Privilege Dictionary Verification (Zero Privileges on SHIPMENTS_LOG for USER2)](screenshots/db07_user_grants.png)

![Figure 4 — Part (a): USER2 Inserting 6 Valid Historical Shipments into USER1.SHIPMENTS (6 rows created and verified)](screenshots/01_user2_shipments.png)

---

### Part (b): Relational Schema DDL, Constraints, Sequences & Reference Data [1 Mark]
- All 3 operational tables, 4 sequences, 11 named constraints, and 8 indexes are created cleanly under `USER1`.
- Six automated negative constraint probes verify rejection of negative `UnitCost` (`-2290`), negative `StockQuantity` (`-2290`), invalid `IsDiscontinued = 2` (`-2290`), zero `Quantity` (`-2290`), invalid `ItemID` FK (`-2291`), and duplicate `Phone` (`-1`).
- Reference data loads 5 suppliers and 6 items; `USER2` loads 6 historical shipments (`TotalCost = Quantity * UnitCost`); then `USER1` marks Item `105` (`Legacy Dot-Matrix Printer`) as `IsDiscontinued = 1`.

![Figure 5 — Part (b): Dictionary Verification of Tables, Sequences (101/201/1001), Enabled Constraints, and Indexes](screenshots/01_tables_creation.png)

![Figure 6 — Part (b): Seeded SUPPLIERS (5), ITEMS (6, Item 105 Marked IsDiscontinued=1), and SHIPMENTS (6 Historical + Shipment 1007)](screenshots/02_seed_data.png)

---

### Part (c): `ALTER USER` Administration & `V$SESSION` Profiling [0.5 Marks]
- `MANAGER_USER` executes `ALTER USER user2 QUOTA 25M ON USERS` (keeping `USER2` `OPEN` and preserving the pipeline password), then immediately queries `V$SESSION WHERE sid = SYS_CONTEXT('USERENV', 'SID')` in the same session, and `session_profiling.sql` audits all 15 `USER1` objects (`15 / 15 VALID`).

![Figure 7 — Part (c): ALTER USER, Manager V$SESSION Profiling, and 15/15 Valid Objects Audit](screenshots/db16_audit_log.png)

---

### Part (d): Three Analytical Functions with `NVL` & Tie-Breaker [1.5 Marks]
1. `fn_avg_shipment_cost_by_category(p_category)` — case-insensitive `UPPER` match, `NVL(AVG(s.totalcost), 0)`, `ROUND(..., 2)`.
2. `fn_total_shipment_cost_by_supplier(p_supplier_id)` — `NVL(SUM(s.totalcost), 0)`, `ROUND(..., 2)`.
3. `fn_most_shipped_item()` — aggregates total `Quantity` per item, orders by `total_qty DESC, itemid ASC FETCH FIRST 1 ROW ONLY`, returning `'NO_SHIPMENTS_FOUND'` on `NO_DATA_FOUND`.
- Verified live via `SELECT ... FROM dual`, including zero-match inputs (`0`) and an explicit **tie-breaker test** (`Item 101` vs `Item 102` tied at `50` units → deterministically returns `'Enterprise Laptop 15-inch'`, smallest `ItemID = 101`, then rolls back cleanly).

![Figure 8 — Part (d): Analytical Functions Compilation (VALID), DUAL Queries, Zero-Match NVL, and Tie-Breaker PASS](screenshots/04_functions_execution.png)

---

### Part (e): Stored Procedure `REGISTER_SHIPMENT` & Exception Handling [1.5 Marks]
- Validates `Quantity > 0` (`-20002`), Item existence (`-20003`), `IsDiscontinued = 0` (`-20001`), and Supplier existence (`-20004`).
- Computes `TotalCost = p_quantity * v_unit_cost`, inserts into `SHIPMENTS` with `ShipDate = SYSDATE`, fires `TRG_SHIPMENTS_LOG`, and increments `ITEMS.StockQuantity` by `p_quantity` with **no internal `COMMIT`**.
- Verified with valid calls by both `USER1` (`25 -> 40`) and `USER2` (`40 -> 42` with `ROLLBACK`), plus all 4 negative error codes (`ORA-20001`..`ORA-20004`).

![Figure 9 — Part (e): USER_SOURCE Proof (Zero Internal COMMIT/ROLLBACK) and Valid REGISTER_SHIPMENT Execution (Stock 25->40, Shipment 1007, LOGID 7 INSERT)](screenshots/05_procedure_valid_and_exception_positive.png)

![Figure 10 — Part (e): Discontinued Item 105 Rejected with ORA-20001 (Shipments & Log Unchanged at 7 -> 7)](screenshots/05_procedure_valid_and_exception_ora20001.png)

![Figure 11 — Part (e) & Full Automated Test Suite (Tests 1–8: Stock 25->40, ORA-20001..20004, Trigger, Views, and USER2 Execute 40->42)](screenshots/07_automated_test_suite.png)

---

### Part (f): Explicit Cursor Inventory Status Report [1 Mark]
- Uses `SET SERVEROUTPUT ON SIZE UNLIMITED` and an explicit `CURSOR c_shipment_report` with a `Cursor FOR LOOP` over `SHIPMENTS JOIN ITEMS JOIN SUPPLIERS`.
- Enforces strict priority: `IF isdiscontinued = 1` → `'DISCONTINUED ITEM'`, `ELSIF stockquantity < 20` → `'LOW STOCK'`, `ELSE` → `'IN STOCK'`. All three branches appear in the output (`3 In Stock`, `2 Low Stock`, `1 Discontinued`).

![Figure 12 — Part (f): Explicit Cursor FOR LOOP Status Report Showing All 3 Branches (3 In Stock, 2 Low Stock, 1 Discontinued)](screenshots/05_cursor_report.png)

---

### Part (g): Additional Analytical SQL Query (Supplier Performance) [0.5 Marks]
- Joins `SUPPLIERS LEFT JOIN SHIPMENTS` (`sql/07_reporting/02_analytical_queries.sql`) to compute per-supplier shipment count, total quantity supplied, total cost supplied, and average cost per shipment — distinct from both `V_SHIPMENTS_DETAILS` (row-level) and `V_SHIPMENTS_SUMMARY` (grouped by Category).

![Figure 13 — Part (g): Supplier Delivery Performance Analytical Query (SUPPLIERS LEFT JOIN SHIPMENTS)](screenshots/06_additional_query.png)

---

### Part (h): Relational Views (`V_SHIPMENTS_DETAILS` & `V_SHIPMENTS_SUMMARY`) [1 Mark]
- Both views are owned by `USER1` and granted `SELECT` to `USER2`.
- Verified live with `SELECT *` from both `USER1` and `USER2` sessions, showing all 7 shipment detail rows and all 3 category summary rows (`Electronics: 4 / 80 / 33750`, `Furniture: 2 / 20 / 4440`, `Storage: 1 / 20 / 6400`).

![Figure 14 — Part (h): V_SHIPMENTS_DETAILS and V_SHIPMENTS_SUMMARY Verified Under Both USER1 and USER2](screenshots/07_views_output.png)

---

### Part (i): Row-Level Blocking Demonstration (`V$SESSION` Blocker vs. Waiter) [1 Mark]
- **Session A (`USER1`)** updates `SHIPMENTS(1001)` without committing; **Session B (`USER2`)** attempts to update `SHIPMENTS(1001)` and blocks on `enq: TX - row lock contention`.
- **Session C (`MANAGER_USER`)** queries `V$SESSION`, displaying `USERNAME`, `SID`, `SERIAL#`, `EVENT`, and `BLOCKING_SESSION` with explicit `BLOCKER` vs. `WAITING` labels.
- When `USER1` executes `ROLLBACK`, `USER2`'s update immediately resumes and completes cleanly.

![Figure 15 — Part (i): MANAGER_USER V$SESSION Blocking Monitor Showing USER1 (BLOCKER, SID 60) vs. USER2 (WAITING on enq: TX - row lock contention, SID 220)](screenshots/08_concurrency_blocking.png)

![Figure 16 — Part (i): Combined Two-Session SQL*Plus Transcript Showing Session A (USER1) ROLLBACK and Session B (USER2) Resuming Cleanly](screenshots/db22_concurrency_user2_resumed.png)

---

### Part (j): Circular Deadlock Demonstration (`ORA-00060`) [1 Mark]
- **Session A (`USER1`)** locks Row A (`SHIPMENTS.shipmentid = 1001`) without commit.
- **Session B (`USER2`)** locks Row R (`USER1.ITEMS.itemid = 101`) without commit.
- **Session A** requests Row R (`ITEMS 101`) and waits; **Session B** requests Row A (`SHIPMENTS 1001`).
- Oracle automatically detects the circular wait and aborts Session A's waiting statement with **`ORA-00060: deadlock detected while waiting for resource`**.
- Both sessions execute explicit **`ROLLBACK;`** (because Oracle only rolls back the failed statement, not the whole transaction), restoring `SHIPMENTS(1001).quantity = 10` and `ITEMS(101).stockquantity = 40`.

![Figure 17 — Part (j): Combined Two-Session SQL*Plus Transcript of Live Circular Deadlock Between SHIPMENTS(1001) and ITEMS(101) — ORA-00060 in Session A & Clean ROLLBACK in Both Sessions](screenshots/09_deadlock_ora00060.png)

---

### Part (k): Audit Log Table & Row-Level Trigger (`TRG_SHIPMENTS_LOG`) [1 Mark]
- `TRG_SHIPMENTS_LOG` (`AFTER INSERT OR UPDATE ON shipments FOR EACH ROW`) logs every shipment insert and update into `SHIPMENTS_LOG (LogID, ShipmentID, ActionType, ActionTime)` using `INSERTING` / `UPDATING`.
- Verified with probe `INSERT` + `UPDATE` rows for `ShipmentID 9001` (`LOGID 1 INSERT`, `LOGID 2 UPDATE`), sequence reset, and `CHK_LOG_ACTION ENABLED` (`Figure 18`); `CHK_LOG_ACTION` rejecting `'DELETE'` with `ORA-02290` (`Figure 19`, Step 3); and production Shipment `1007` recording both `LOGID 7 (INSERT)` and `LOGID 8 (UPDATE)` (`Figure 11`).

![Figure 18 — Part (k): Probe INSERT/UPDATE Audit Logging, Sequence Reset, Trigger VALID Status, and CHK_LOG_ACTION Enabled](screenshots/02_trigger_execution.png)

---

## 5. End-to-End Automated Deployment Pipeline (`@run_all.sql`)

Running `@run_all.sql` from `SYS AS SYSDBA` on `FREEPDB1` executes all 9 stages deterministically with `WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK`, prevents `CONNECT` credentials from echoing into `logs/run_all_execution.log` (`0` password matches in the spooled log), and passes **two consecutive full executions** (proving 100% idempotency, shown in `Figure 19`).

![Figure 19 — Live Consecutive 2x @run_all.sql Idempotency Run (Run 1 Full Output Including Constraint Probes, DELETE Rejection, Cursor Report & Part g Query + Run 2 Re-Execution Completing with Zero Errors)](screenshots/10_run_all_success.png)

---

## 6. Key Engineering Decisions & Troubleshooting Log

1. **Direct Grants vs. Roles (`ORA-01031` Prevention):** Granted all object-creation privileges to `USER1` directly because PL/SQL definer's-rights compilation disables roles; kept `MANAGER_ROLE` exclusively for `MANAGER_USER`'s plain SQL admin work.
2. **No Internal `COMMIT` in `REGISTER_SHIPMENT`:** Transaction control remains exclusively with callers, enabling clean `ROLLBACK` in `USER2`'s automated test and transactional composability.
3. **Spooled Log Password Hygiene:** Wrapped all `CONNECT` statements across `01_security_setup.sql`, `01_seed_reference_data.sql`, `02_verify_views.sql`, `01_automated_test_suite.sql`, and all `08_concurrency/*.sql` scripts with `SET ECHO OFF` / `SET ECHO ON` so `logs/run_all_execution.log` contains `0` password strings (test-only lab passwords in local SQL scripts are documented as non-production per `01_security_setup.sql`, and documentation guides use `<PASSWORD>` placeholders).
4. **Canonical Contract Alignment:** Enforced `Suppliers.Phone VARCHAR2(20)`, `UnitCost`/`TotalCost NUMBER(10,2)`, `ShipDate DATE`, and `IsDiscontinued NUMBER(1) CHECK (IN (0,1))` identically across all scripts and documentation.
