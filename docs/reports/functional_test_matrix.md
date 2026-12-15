# DB-20: Functional Testing & Cross-Component Verification Report

- **Trello Card:** `DB-20` (Functional Testing & Cross-Component Verification)
- **Assigned Member:** Febronia Adel (`febroniaadel`) — Re-verified in Final Integration Run by Mostafa (`mostafaelsonny`)
- **Execution Date:** 2026-12-11
- **Verified Environment:** Oracle AI Database 26ai Free (`23.26.4.0.0`) on `FREEPDB1` (SQL*Plus live execution)
- **Idempotency Check:** 2 consecutive clean `@run_all.sql` runs (`EXIT 0`, `0` unhandled errors, `0` leaked passwords in `logs/run_all_execution.log`)

---

## 1. End-to-End `@run_all.sql` Pipeline (Steps 1–9)

| Step | Script / Component | Status | Evidence / Notes |
|---|---|---|---|
| 1 | `sql/01_security/01_security_setup.sql` | **PASS** | `FREEPDB1` guard, `MANAGER_ROLE`, `MANAGER_USER`, `USER1`, `USER2` (`db07_privilege_log.png`, `db07_user_grants.png`) |
| 2 | `sql/02_schema/01_create_tables.sql` | **PASS** | 3 tables, 3 sequences (`101/201/1001`), 11 constraints, 8 indexes, 6 constraint rejections (`01_tables_creation.png`) |
| 3 | `sql/02_schema/02_create_log_table_and_trigger.sql` | **PASS** | `SHIPMENTS_LOG`, `TRG_SHIPMENTS_LOG`, `DELETE` rejected (`ORA-02290`), `INSERT`/`UPDATE` verified (`02_trigger_execution.png`) |
| 4 | `sql/03_data/01_seed_reference_data.sql` | **PASS** | 5 suppliers, 6 items (`USER1`), 6 historical shipments (`USER2`), Item `105` marked discontinued (`02_seed_data.png`, `01_user2_shipments.png`) |
| 5 | `sql/04_functions/01_analytical_functions.sql` | **PASS** | All 3 functions `VALID`, `NVL 0`, and tie-breaker verified (`04_functions_execution.png`) |
| 6 | `sql/05_procedures/01_register_shipment.sql` | **PASS** | Compiled `VALID` + `GRANT EXECUTE` to `USER2`; verified in Tests 2–5 & 8 (`07_automated_test_suite.png`) |
| 7 | `sql/06_views/01_relational_views.sql` | **PASS** | `V_SHIPMENTS_DETAILS` & `V_SHIPMENTS_SUMMARY` verified as `USER1` and `USER2` (`07_views_output.png`) |
| 8 | `sql/07_reporting/01_inventory_cursor_report.sql` & `02_analytical_queries.sql` | **PASS** | Cursor status report (Part f) and supplier performance query (Part g) (`05_cursor_report.png`, `06_additional_query.png`) |
| 9 | `sql/10_tests/01_automated_test_suite.sql` | **PASS** | All 8 automated tests passed cleanly (`07_automated_test_suite.png`, `10_run_all_success.png`) |

---

## 2. Reporting Verification (`sql/07_reporting/` — Clean Seed Baseline in Step 8)

### 2.1 `01_inventory_cursor_report.sql` (Part f)
- **Status:** **PASS** (`PL/SQL procedure successfully completed`)
- **Evidence:** `docs/screenshots/05_cursor_report.png`
- **Summary Metrics Observed (Clean Seed Baseline):**
  - Total Shipments Reported: `6`
  - In Stock Records (`>= 20`): `3`
  - Low Stock Records (`< 20`): `2`
  - Discontinued Item Records: `1` (Item `105` correctly prioritized as `DISCONTINUED ITEM` over `LOW STOCK`)

### 2.2 `02_analytical_queries.sql` (Part g)
- **Status:** **PASS** (`5 rows selected`)
- **Evidence:** `docs/screenshots/06_additional_query.png`
- **Columns Verified:** `SUPPLIER_ID`, `SUPPLIER_NAME`, `SUPPLIER_PHONE`, `TOTAL_SHIPMENTS`, `TOTAL_QUANTITY_SUPPLIED`, `TOTAL_COST_SUPPLIED`, `AVG_COST_PER_SHIPMENT`
- **Top Supplier (Clean Seed Baseline):** `201 Global Logistics Corp` (`1` shipment, `10` qty, `12000` total cost, `12000` avg cost; after Test 2 commits Shipment `1007`, rises to `2` shipments, `25` qty, `30000` total cost, `15000` avg cost).

---

## 3. Automated Test Suite (`sql/10_tests/01_automated_test_suite.sql` — Fresh Run)

| Test # | Component / Scenario | Expected Outcome | Observed Result (`07_automated_test_suite.png`) | Status |
|---|---|---|---|---|
| Test 1 | Analytical Functions via `DUAL` (Seed Baseline) | `Electronics = 5250`, `NonExistent = 0`, `Supplier 201 = 12000`, `Most Shipped = Wireless Ergonomic Mouse` | Exact match (`5250`, `0`, `12000`, `Wireless Ergonomic Mouse`) | **PASS** |
| Test 2 | Valid `REGISTER_SHIPMENT` (`101`, `201`, qty `15`) | Stock increments `25 -> 40`; Shipment `1007` (`18000`) inserted | `[PASS] Valid Shipment Registered. Stock updated: 25 -> 40` | **PASS** |
| Test 3 | Discontinued Item (`105`) | Raises `ORA-20001` | `[PASS] Caught expected ORA-20001 error` | **PASS** |
| Test 4a | Zero Quantity (`0`) | Raises `ORA-20002` | `[PASS] Zero qty caught expected ORA-20002 error` | **PASS** |
| Test 4b | Negative Quantity (`-5`) | Raises `ORA-20002` | `[PASS] Negative qty caught expected ORA-20002 error` | **PASS** |
| Test 5a | Non-Existent Item (`9999`) | Raises `ORA-20003` | `[PASS] Caught expected ORA-20003 error` | **PASS** |
| Test 5b | Non-Existent Supplier (`9999`) | Raises `ORA-20004` | `[PASS] Caught expected ORA-20004 error` | **PASS** |
| Test 6 | Trigger `UPDATE` + `SHIPMENTS_LOG` Audit | Both `INSERT` and `UPDATE` logged for Shipment `1007` | `LOGID 8 (UPDATE)` and `LOGID 7 (INSERT)` for `1007` | **PASS** |
| Test 7 | Relational Views (`v_shipments_details`, `v_shipments_summary`) | 7 detail rows; 3 category summary rows (`Electronics 4/80/33750`, `Furniture 2/20/4440`, `Storage 1/20/6400`) | Exact match on both views (`USER1` and `USER2`) | **PASS** |
| Test 8 | `USER2` Execute Privilege on `user1.register_shipment` | Succeeds (`40 -> 42`) and rolls back cleanly | `[PASS] USER2 executed user1.register_shipment (Stock: 40 -> 42).` | **PASS** |

---

## 4. Standalone & Concurrency Verification (`Parts a, c, d, h, i, j`)

| Script | Part | Verified Outcome | Evidence | Status |
|---|---|---|---|---|
| `sql/01_security/privilege_verification.sql` | (a) | `ADMIN_OPTION=YES` (`USER1`), `GRANTABLE=YES` (`SELECT ON ITEMS`), `0` grants on `SHIPMENTS_LOG` | `db07_privilege_log.png`, `db07_user_grants.png` | **PASS** |
| `sql/09_admin_audit/alter_user_audit.sql` & `session_profiling.sql` | (c) | `ALTER USER user2 QUOTA 25M`, `V$SESSION` (`MANAGER_USER`), **15 / 15 objects `VALID`** | `db16_audit_log.png` | **PASS** |
| `sql/04_functions/02_verify_functions.sql` | (d) | Post-test `Electronics = 8437.5`, `Supplier 201 = 30000`, `Tie-Breaker -> Enterprise Laptop 15-inch (101)` | `04_functions_execution.png` | **PASS** |
| `sql/06_views/02_verify_views.sql` | (h) | Both views verified as `USER1` and `USER2` | `07_views_output.png` | **PASS** |
| `sql/08_concurrency/01_row_level_blocking_*.sql` | (i) | `enq: TX - row lock contention`, `BLOCKER` vs `WAITING` in `V$SESSION`, clean resume after `ROLLBACK` | `08_concurrency_blocking.png`, `db22_concurrency_user2_resumed.png` | **PASS** |
| `sql/08_concurrency/02_deadlock_*.sql` | (j) | Circular deadlock (`SHIPMENTS 1001` ↔ `ITEMS 101`) raised **`ORA-00060`**, both sessions rolled back cleanly | `09_deadlock_ora00060.png` | **PASS** |

---

## 5. Conclusion
All 11 technical project requirements (**Parts `a`–`k`**, **12 / 12 Technical & Live Demo Marks**) and all 9 automated pipeline stages have been verified live on Oracle AI Database 26ai Free (`23.26.4.0.0`, `FREEPDB1`) with **zero invalid objects**, **zero unhandled errors**, and **zero password leaks** — paired with [DEFENSE_GUIDE.md](../DEFENSE_GUIDE.md) for the **+3 Marks Individual Question** (**15 Marks Total**).
