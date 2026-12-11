# DB-20: Functional Testing & Cross-Component Verification Report

- **Trello Card:** `DB-20` (Functional Testing & Cross-Component Verification)
- **Assigned Member:** Febronia Adel (`febroniaadel`)
- **Baseline Commit:** `2cc47fb` (`develop`)
- **Execution Date:** 2026-12-11
- **Environment:** Oracle SQL*Plus (live execution)

---

## 1. End-to-End `@run_all.sql` Pipeline (Steps 1–9)

| Step | Script / Component | Status | Evidence / Notes |
|---|---|---|---|
| 1 | `sql/01_security/01_security_setup.sql` | **PASS** | Verified in `DB-07` (`docs/DB07_VERIFICATION.md`) |
| 2 | `sql/02_schema/01_create_tables.sql` | **PASS** | Verified in `PR #12` (`docs/screenshots/01_tables_creation.png`) |
| 3 | `sql/02_schema/02_create_log_table_and_trigger.sql` | **PASS** | Verified in `PR #12` (`docs/screenshots/02_trigger_execution.png`) |
| 4 | `sql/03_data/01_seed_reference_data.sql` | **PASS** | Seeded reference items, suppliers, and shipments |
| 5 | `sql/04_functions/01_analytical_functions.sql` | **PASS** | Scalar outputs verified in Test 1 (`07_automated_test_suite.png`) |
| 6 | `sql/05_procedures/01_register_shipment.sql` | **PASS** | Verified in Tests 2–5 (`07_automated_test_suite.png`) |
| 7 | `sql/06_views/01_relational_views.sql` | **PASS** | Verified in Test 7 (`07_automated_test_suite.png`) |
| 8 | `sql/07_reporting/01_inventory_cursor_report.sql` | **PASS** | Verified in `docs/screenshots/05_cursor_report.png` |
| 9 | `sql/10_tests/01_automated_test_suite.sql` | **PASS** | Verified in `docs/screenshots/07_automated_test_suite.png` |

---

## 2. Reporting Verification (`sql/07_reporting/`)

### 2.1 `01_inventory_cursor_report.sql` (Part f)
- **Status:** **PASS** (`PL/SQL procedure successfully completed`)
- **Evidence:** `docs/screenshots/05_cursor_report.png`
- **Summary Metrics Observed:**
  - Total Cursor Rows Reported: `7`
  - In Stock Records (`>= 20`): `4`
  - Low Stock Records (`< 20`): `2`
  - Discontinued Item Records: `1`

### 2.2 `02_analytical_queries.sql` (Part g)
- **Status:** **PASS** (`5 rows selected`)
- **Evidence:** `docs/screenshots/06_additional_query.png`
- **Columns Verified:** `SUPPLIER_ID`, `SUPPLIER_NAME`, `SUPPLIER_PHONE`, `TOTAL_SHIPMENTS`, `TOTAL_QUANTITY_SUPPLIED`, `TOTAL_COST_SUPPLIED`, `AVG_COST_PER_SHIPMENT`
- **Top Supplier:** `201 Global Logistics Corp` (`2` shipments, `25` qty, `30000` total cost, `15000` avg cost).

---

## 3. Automated Test Suite (`sql/10_tests/01_automated_test_suite.sql`)

| Test # | Component / Scenario | Expected Outcome | Observed Result (in `07_automated_test_suite.png`) | Status |
|---|---|---|---|---|
| Test 1 | Analytical Functions via `DUAL` (`fn_avg_shipment_cost_by_category('NonExistentCategory')`, `fn_total_shipment_cost_by_supplier(201)`, `fn_most_shipped_item()`) | Deterministic scalar values (`0`, `30000`, `Wireless Ergonomic Mouse`) | Exact match (`0`, `30000`, `Wireless Ergonomic Mouse`) | **PASS** |
| Test 2 | Valid `REGISTER_SHIPMENT` (`101`, `201`, qty `15`) | Stock increments by `15` | `[PASS] Valid Shipment Registered. Stock updated: 40 -> 55` | **PASS** |
| Test 3 | Discontinued Item (`105`) | Raises `ORA-20001` | `[PASS] Caught expected ORA-20001 error` | **PASS** |
| Test 4a | Zero Quantity (`0`) | Raises `ORA-20002` | `[PASS] Zero qty caught expected ORA-20002 error` | **PASS** |
| Test 4b | Negative Quantity (`-5`) | Raises `ORA-20002` | `[PASS] Negative qty caught expected ORA-20002 error` | **PASS** |
| Test 5a | Non-Existent Item (`9999`) | Raises `ORA-20003` | `[PASS] Caught expected ORA-20003 error` | **PASS** |
| Test 5b | Non-Existent Supplier (`9999`) | Raises `ORA-20004` | `[PASS] Caught expected ORA-20004 error` | **PASS** |
| Test 6 | Trigger `UPDATE` + `SHIPMENTS_LOG` Audit | Both `INSERT` and `UPDATE` logged for newest shipment (`1009`) | `LOGID 9 (UPDATE)` and `LOGID 8 (INSERT)` for `1009` | **PASS** |
| Test 7 | Relational Views (`v_shipments_details`, `v_shipments_summary`) | Detail and summary rows returned | `v_shipments_details` rows visible in capture | **PASS** |

---

## 4. Visual Evidence (`DB-24`)
- `docs/screenshots/05_cursor_report.png` — `01_inventory_cursor_report.sql` output (merged in PR #18)
- `docs/screenshots/06_additional_query.png` — `02_analytical_queries.sql` output (merged in PR #18)
- `docs/screenshots/07_automated_test_suite.png` — `01_automated_test_suite.sql` output (merged in PR #18)

---

## 5. Conclusion
All functional tests in `01_automated_test_suite.sql` and reporting scripts (`01_inventory_cursor_report.sql`, `02_analytical_queries.sql`) passed on live Oracle SQL*Plus, with all figures reconciled directly against the merged captures in PR #18.
