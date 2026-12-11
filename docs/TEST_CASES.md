# Unified Test Cases & Verification Matrix (`DB-06`)

- **Project:** Warehouse Inventory System (Oracle Database 2 — Project 14)
- **Trello Task:** `DB-06` (Day 1 Design Deliverable; executed in `DB-14`, `DB-17`, `DB-20`, and `DB-24`)
- **Owner:** Febronia (`febroniaadel`) — QA & Reporting Lead
- **Branch:** `feature/reporting-tests`
- **Target Specifications:** `Database-2_Projects_Ideas.pdf` (General Rules §§1–5 & Project 14 Parts `a`–`k`)

---

## 1. Purpose & Coordination Notes

This document serves as the team's single verification matrix from Day 1 through final sign-off (`DB-26`). It aligns:
- **Schema contract (`DB-03`):** Canonical tables `ITEMS`, `SUPPLIERS`, `SHIPMENTS`, and `SHIPMENTS_LOG`, plus sequences `SEQ_ITEMS`, `SEQ_SUPPLIERS`, `SEQ_SHIPMENTS`, and `SEQ_SHIPMENTS_LOG`.
- **Procedure contract (`DB-04`):** Coordinates directly with Ebrahim's test cases `TC-01`–`TC-05` in `docs/PROCEDURE_LOGIC.md`.
- **Execution Pipeline:** Automated checks target `run_all.sql` and `sql/10_tests/01_automated_test_suite.sql`; multi-session and privilege checks target `sql/01_security/`, `sql/08_concurrency/`, and `sql/09_admin_audit/`.

---

## 2. End-to-End Test Matrix (Parts `a`–`k`)

| Test ID | Project Part | Linked Card / Owner | Script / Session | Test Scenario & Inputs | Expected Result & Verification Criteria | Evidence Target (`DB-24`) |
|---|---|---|---|---|---|---|
| **SEC-01** | Part (a) | `DB-07` / Yousef | `sql/01_security/01_security_setup.sql` (Steps 1–3: `SYSDBA` → `MANAGER_USER` → `USER1`), `sql/03_data/01_seed_reference_data.sql` (lines 60–64), and `sql/05_procedures/01_register_shipment.sql` (line 80) | Create `MANAGER_ROLE`, `MANAGER_USER`, `USER1` (direct grants + `CREATE SESSION WITH ADMIN OPTION` + `QUOTA UNLIMITED`), `USER2`; `USER1` grants `CREATE SESSION` to `USER2`, grants object privileges in `01_seed_reference_data.sql` (`SELECT ON items WITH GRANT OPTION`, `SELECT ON suppliers`, `SELECT, INSERT, UPDATE ON shipments`, `UPDATE ON items`, `SELECT ON seq_shipments`), and grants `EXECUTE ON register_shipment` at the end of `01_register_shipment.sql` (line 80). | All accounts connect in PDB (`FREEPDB1`). Data dictionary queries (`DBA_SYS_PRIVS`, `DBA_ROLE_PRIVS`, `USER_TAB_PRIVS_MADE`, `USER_TAB_PRIVS_RECD`) show `ADMIN_OPTION = 'YES'` on `USER1`'s `CREATE SESSION` grant and `GRANTABLE = 'YES'` on the `USER1.ITEMS` `SELECT` grant, and confirm `USER2` holds `SELECT` on `ITEMS`, `SUPPLIERS` and `SHIPMENTS`, and holds no privilege on `SHIPMENTS_LOG` (the trigger runs with its owner's rights, General Rules §4), `INSERT`/`UPDATE` on `SHIPMENTS`, `UPDATE` on `ITEMS`, and `EXECUTE` on `REGISTER_SHIPMENT`. | `docs/screenshots/db07_privilege_log.png`, `docs/screenshots/db07_user_grants.png` |
| **SEC-02** | Part (a) | `DB-11` / Yousef & Monzer | `USER2` session (`sql/03_data/01_seed_reference_data.sql` User 2 step) | Connect as `USER2` and insert at least 5 valid rows into `USER1.SHIPMENTS` referencing existing `ITEMS` and `SUPPLIERS`. | All 5+ inserts succeed with `TotalCost = Quantity * UnitCost`; `SELECT COUNT(*) FROM user1.shipments` >= 5. | `docs/screenshots/01_user2_shipments.png` |
| **DDL-01** | Part (b) | `DB-08` / Monzer | `sql/02_schema/01_create_tables.sql` (`USER1`) | Create `ITEMS`, `SUPPLIERS`, `SHIPMENTS`, sequences, FK indexes; test constraint rejections (`UnitCost = -1`, `StockQuantity = -1`, `IsDiscontinued = 2`, `Quantity = 0`, duplicate `Phone`, invalid FK). | Tables and sequences exist under `USER1`; every negative constraint test raises `ORA-02290` (`CHECK`), `ORA-00001` (`UNIQUE`), or `ORA-02291` (`FK`). | `docs/screenshots/01_tables_creation.png` |
| **DATA-01** | Part (b) | `DB-11` / Monzer | `sql/03_data/01_seed_reference_data.sql` (`USER1`) | Load `>= 5` `SUPPLIERS` and `>= 5` `ITEMS` across categories and stock levels; after `USER2` loads historical shipments, update Item `105` to `IsDiscontinued = 1`. | Reference counts >= 5; Item `105` has historical shipment(s) before being marked `IsDiscontinued = 1`. | `docs/screenshots/02_seed_data.png` |
| **ADM-01** | Part (c) | `DB-16` / Yousef | `sql/09_admin_audit/` (`MANAGER_USER`) | Run `ALTER USER user2 ...` (e.g., quota/lock+unlock leaving `USER2` unlocked), then in the **same** `MANAGER_USER` session query `V$SESSION` where `sid = SYS_CONTEXT('USERENV','SID')`. | `USER2` remains `OPEN` (not locked); `V$SESSION` query outputs `USERNAME`, `SID`, and `SERIAL#` for the active manager session. | `docs/screenshots/db16_audit_log.png` |
| **FN-01** | Part (d) | `DB-12` / Rovan | `sql/04_functions/01_analytical_functions.sql` (`DUAL`) | Call `fn_avg_shipment_cost_by_category('Electronics')` and `fn_avg_shipment_cost_by_category('NonExistentCategory')`. | Returns exact rounded average for `'Electronics'` and **`0`** (not `NULL`) for `'NonExistentCategory'`. | `docs/screenshots/04_functions_execution.png` |
| **FN-02** | Part (d) | `DB-12` / Rovan | `sql/04_functions/01_analytical_functions.sql` (`DUAL`) | Call `fn_total_shipment_cost_by_supplier(201)` and a supplier ID with no shipments (e.g., `9999`). | Returns exact sum for Supplier `201` and **`0`** (not `NULL`) when no rows match. | `docs/screenshots/04_functions_execution.png` |
| **FN-03** | Part (d) | `DB-12` / Rovan | `sql/04_functions/01_analytical_functions.sql` (`DUAL`) | Call `fn_most_shipped_item()`, including a tie test where two items have identical total shipped `Quantity`. | Returns `ITEMS.Name` (`VARCHAR2`) of the highest-quantity item; ties are broken by the smallest `ItemID`. | `docs/screenshots/04_functions_execution.png` |
| **TC-01** | Part (e) | `DB-13`, `DB-17` / Ebrahim | `sql/05_procedures/01_register_shipment.sql` | Valid call: `register_shipment(101, 201, 15)` followed by caller `COMMIT`. | Succeeds without error; inserts row into `SHIPMENTS` with `ShipDate = SYSDATE` and `TotalCost = 15 * UnitCost`; increments Item `101` `StockQuantity` by `15`; fires `TRG_SHIPMENTS_LOG`; **no `COMMIT` inside procedure**. | `docs/screenshots/05_procedure_valid_and_exception_positive.png` |
| **TC-02** | Part (e) | `DB-13`, `DB-17` / Ebrahim | `sql/05_procedures/01_register_shipment.sql` | Discontinued item: `register_shipment(105, 202, 10)`. | Raises **`ORA-20001`**; no row added to `SHIPMENTS` or `SHIPMENTS_LOG`; `StockQuantity` unchanged. | `docs/screenshots/05_procedure_valid_and_exception_ora20001.png` |
| **TC-03** | Part (e) | `DB-17`, `DB-20` / Ebrahim & Febronia | `sql/10_tests/01_automated_test_suite.sql` | Invalid quantity: `register_shipment(101, 201, 0)` and `register_shipment(101, 201, -5)`. | Both calls raise **`ORA-20002`**; no DML executed. | `docs/screenshots/07_automated_test_suite.png` |
| **TC-04** | Part (e) | `DB-17`, `DB-20` / Ebrahim & Febronia | `sql/10_tests/01_automated_test_suite.sql` | Non-existent item: `register_shipment(9999, 201, 10)`. | Raises **`ORA-20003`**; no DML executed. | `docs/screenshots/07_automated_test_suite.png` |
| **TC-05** | Part (e) | `DB-17`, `DB-20` / Ebrahim & Febronia | `sql/10_tests/01_automated_test_suite.sql` | Non-existent supplier: `register_shipment(101, 9999, 10)`. | Raises **`ORA-20004`**; no DML executed. | `docs/screenshots/07_automated_test_suite.png` |
| **RPT-01** | Part (f) | `DB-14` / Febronia | `sql/07_reporting/01_inventory_cursor_report.sql` | Run explicit `Cursor FOR LOOP` block with `SET SERVEROUTPUT ON`. | Prints `Item Name`, `Category`, `Supplier Name`, `Ship Date`, `Quantity`, `Total Cost`, and status label; Item `105` prints `'DISCONTINUED ITEM'` (even with stock `< 20`), low-stock active items print `'LOW STOCK'`, and items with stock `>= 20` print `'IN STOCK'` (all 3 branches visible). | `docs/screenshots/05_cursor_report.png` |
| **QRY-01** | Part (g) | `DB-14` / Febronia | `sql/07_reporting/02_analytical_queries.sql` | Execute supplier performance query (`SUPPLIERS LEFT OUTER JOIN SHIPMENTS`). | Returns each supplier's shipment count, total quantity, and total cost; does not duplicate `V_SHIPMENTS_DETAILS`. | `docs/screenshots/06_additional_query.png` |
| **VW-01** | Part (h) | `DB-15` / Rovan | `sql/06_views/01_relational_views.sql` | Run `SELECT * FROM v_shipments_details` and `SELECT * FROM v_shipments_summary` (as `USER1` and `USER2`). | `V_SHIPMENTS_DETAILS` shows shipments with item name, category, and supplier name; `V_SHIPMENTS_SUMMARY` aggregates count, total quantity, and total cost **per `Category`**. | `docs/screenshots/07_views_output.png` |
| **CON-01** | Part (i) | `DB-22` / Mostafa & Yousef | `sql/08_concurrency/01_row_level_blocking_demo.sql` (3 sessions) | Session A (`USER1`) updates `SHIPMENTS` row `1001` (no commit); Session B (`USER2`) updates same row `1001` and waits; Session C (`MANAGER_USER`) queries `V$SESSION`. | Session B waits on `enq: TX - row lock contention`; Session C displays `USERNAME, SID, SERIAL#, EVENT, BLOCKING_SESSION` labeling blocker vs. waiter; after Session A `COMMIT`/`ROLLBACK`, Session B completes. | `docs/screenshots/08_concurrency_blocking.png`, `docs/screenshots/db22_concurrency_user2_resumed.png` |
| **CON-02** | Part (j) | `DB-23` / Mostafa | `sql/08_concurrency/02_deadlock_user1.sql` & `02_deadlock_user2.sql` (2 sessions) | `USER1` updates `SHIPMENTS(1001)`; `USER2` updates `ITEMS(101)`; `USER1` updates `ITEMS(101)` (waits); `USER2` updates `SHIPMENTS(1001)`. | One session receives **`ORA-00060: deadlock detected while waiting for resource`** within a few seconds; both sessions run `ROLLBACK` afterwards. | `docs/screenshots/09_deadlock_ora00060.png` |
| **TRG-01** | Part (k) | `DB-09`, `DB-20` / Monzer & Febronia | `sql/02_schema/02_create_log_table_and_trigger.sql` & `sql/10_tests/01_automated_test_suite.sql` (`USER1`) | Perform 1 new `INSERT` into `SHIPMENTS` (direct or via `REGISTER_SHIPMENT`) and 1 `UPDATE` on `SHIPMENTS`, then query `SHIPMENTS_LOG` as `USER1`. | Both `'INSERT'` and `'UPDATE'` rows appear in `SHIPMENTS_LOG` with matching `ShipmentID`, `LogID`, and `ActionTime` (`TIMESTAMP`). | `docs/screenshots/02_trigger_execution.png` |
| **PIPE-01** | Integration | `DB-19`, `DB-20` / Mostafa & Febronia | `run_all.sql` (`SYS AS SYSDBA` on `FREEPDB1`) | Connect to the PDB (`FREEPDB1`) as **`SYS AS SYSDBA`** and run `@run_all.sql` twice from the repository root, reconnecting as `SYS AS SYSDBA` before each run (`run_all.sql` has no `CONNECT` of its own and the test suite leaves the session as `USER1`, so the drop block in `01_security_setup.sql` lines 53–74 needs a `SYSDBA` session). | Idempotent end-to-end build and test execution completes without unexpected `ORA-` or `SP2-` errors across all 9 steps (including Part g in Step 8); `logs/run_all_execution.log` is generated cleanly without echoing passwords. | `docs/screenshots/10_run_all_success.png`, `docs/screenshots/db07_pipeline_log.png` |

---

## 3. Gaps Identified in Contract & Scripts (To Address in `DB-07` / `DB-13` / `DB-14` / `DB-17` / `DB-20`)

During Day 1 QA review aligned with the updated `develop` contract (`b2f6195`), the following items remain open for follow-up:

1. **CLOSED in PR #9:** `sql/07_reporting/02_analytical_queries.sql` added in PR #9.
2. **CLOSED in `f9a44fe`:** `sql/10_tests/01_automated_test_suite.sql` now covers negative quantity (`-5`), non-existent item (`-20003`, lines 107-121) and non-existent supplier (`-20004`, lines 122-138).
3. **CLOSED in `f9a44fe`:** the suite runs `UPDATE shipments` (line 145) and verifies both the `INSERT` and the `UPDATE` rows in `SHIPMENTS_LOG`.
4. **CLOSED in PR #7 (`7897622`) — Part (c), Privilege Verification & Remaining `USER2` Grants (`DB-07` / `DB-13` / `DB-16`):**
   - **CLOSED in PR #7:** `sql/01_security/privilege_verification.sql` and `sql/09_admin_audit/` (`alter_user_audit.sql`, `session_profiling.sql`) are now merged into `develop`.
   - `SHIPMENTS_LOG`: no `USER2` privilege is needed. The trigger runs with its owner's rights (General Rules §4, `docs/DATABASE_DESIGN.md` line 60), so `TRG-01` is demonstrated as `USER1`.
   - **CLOSED in `f9a44fe`:** `GRANT EXECUTE ON register_shipment TO user2;` now sits at the end of `sql/05_procedures/01_register_shipment.sql` (line 80), and `run_all.sql` contains no `GRANT` statements at all.

---

## 4. Completed Evidence Package (`DB-24`)

Final visual evidence is archived under `docs/screenshots/` and linked in `docs/reports/functional_test_matrix.md` and `docs/Final_Project_Report.md`:
- `docs/screenshots/db07_privilege_log.png` / `docs/screenshots/db07_user_grants.png` / `docs/screenshots/01_user2_shipments.png` — Part `(a)`
- `docs/screenshots/01_tables_creation.png` / `docs/screenshots/02_seed_data.png` — Part `(b)`
- `docs/screenshots/db16_audit_log.png` — Part `(c)`
- `docs/screenshots/04_functions_execution.png` — Part `(d)`
- `docs/screenshots/05_procedure_valid_and_exception_positive.png` / `docs/screenshots/05_procedure_valid_and_exception_ora20001.png` / `docs/screenshots/07_automated_test_suite.png` — Part `(e)` (`TC-01`–`TC-05` + `USER2`)
- `docs/screenshots/05_cursor_report.png` & `docs/screenshots/06_additional_query.png` — Part `(f)` & `(g)`
- `docs/screenshots/07_views_output.png` — Part `(h)`
- `docs/screenshots/08_concurrency_blocking.png` & `docs/screenshots/db22_concurrency_user2_resumed.png` — Part `(i)`
- `docs/screenshots/09_deadlock_ora00060.png` — Part `(j)`
- `docs/screenshots/02_trigger_execution.png` — Part `(k)`
- `docs/screenshots/10_run_all_success.png` & `docs/screenshots/db07_pipeline_log.png` — Automated pipeline (`run_all.sql`)
