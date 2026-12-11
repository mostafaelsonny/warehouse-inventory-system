# DB-20: Functional Testing & Cross-Component Verification Report

- **Trello Card:** `DB-20` (Functional Testing & Cross-Component Verification)
- **Assigned Member:** Febronia Adel (`febroniaadel`)
- **Baseline Commit:** `2cc47fb` (`develop`)
- **Execution Date:** 2026-12-11
- **Environment:** Oracle SQL*Plus (live execution)

---

## 1. End-to-End `@run_all.sql` Pipeline (Steps 1–9)

| Step | Script / Component | Status | Notes / Evidence |
|---|---|---|---|
| 1 | `sql/01_security/01_security_setup.sql` | Pending post-`2cc47fb` re-run | Verified earlier in `DB-07` (`docs/DB07_VERIFICATION.md`) |
| 2 | `sql/02_schema/01_create_tables.sql` | Pending post-`2cc47fb` re-run | Updated in PR #12 (`DB-08`) |
| 3 | `sql/02_schema/02_create_log_table_and_trigger.sql` | Pending post-`2cc47fb` re-run | Updated in PR #12 (`DB-09`) |
| 4 | `sql/03_data/01_seed_reference_data.sql` | Pending post-`2cc47fb` re-run | Seeded 6 shipments & 6 items |
| 5 | `sql/04_functions/01_analytical_functions.sql` | Pending post-`2cc47fb` re-run | Updated in PR #10 (`DB-12`); scalar outputs verified in Test 1 |
| 6 | `sql/05_procedures/01_register_shipment.sql` | Pending post-`2cc47fb` re-run | Verified in Tests 2–5 & 8 |
| 7 | `sql/06_views/01_relational_views.sql` | **PASS** | Verified in Test 7 (`v_shipments_details`, `v_shipments_summary`) |
| 8 | `sql/07_reporting/01_inventory_cursor_report.sql` | **PASS** | 6 shipments (`IN STOCK: 3`, `LOW STOCK: 2`, `DISCONTINUED ITEM: 1`) |
| 9 | `sql/10_tests/01_automated_test_suite.sql` | **PASS** | All 8 test groups `[PASS]` in live SQL*Plus |

---

## 2. Reporting Verification (`sql/07_reporting/`)

### 1.1 `01_inventory_cursor_report.sql` (Part f)
- **Status:** PASS (`PL/SQL procedure successfully completed`)
- **Summary Metrics Observed:**
  - Total Shipments Reported: `6`
  - In Stock Records (`>= 20`): `3`
  - Low Stock Records (`< 20`): `2`
  - Discontinued Item Records: `1`

### 1.2 `02_analytical_queries.sql` (Part g)
- **Status:** PASS (`5 rows selected`)
- **Columns Verified:** `SUPPLIER_ID`, `SUPPLIER_NAME`, `SUPPLIER_PHONE`, `TOTAL_SHIPMENTS`, `TOTAL_QUANTITY_SUPPLIED`, `TOTAL_COST_SUPPLIED`, `AVG_COST_PER_SHIPMENT`
- **Top Supplier:** `201 Global Logistics Corp` (`2` shipments, `25` qty, `30000` total cost, `15000` avg cost).

---

## 2. Automated Test Suite (`sql/10_tests/01_automated_test_suite.sql`)

| Test # | Component / Scenario | Expected Outcome | Observed Result | Status |
|---|---|---|---|---|
| Test 1 | Analytical Functions via `DUAL` (`fn_avg_shipment_cost_by_category`, `fn_total_shipment_cost_by_supplier`, `fn_most_shipped_item`) | Deterministic scalar values (`5250`, `0`, `12000`, `Wireless Ergonomic Mouse`) | Exact match | **PASS** |
| Test 2 | Valid `REGISTER_SHIPMENT` (`101`, `201`, qty `15`) | Stock increments `25 -> 40` | `[PASS] Valid Shipment Registered. Stock updated: 25 -> 40` | **PASS** |
| Test 3 | Discontinued Item (`105`) | Raises `ORA-20001` | `[PASS] Caught expected ORA-20001 error` | **PASS** |
| Test 4a | Zero Quantity (`0`) | Raises `ORA-20002` | `[PASS] Zero qty caught expected ORA-20002 error` | **PASS** |
| Test 4b | Negative Quantity (`-5`) | Raises `ORA-20002` | `[PASS] Negative qty caught expected ORA-20002 error` | **PASS** |
| Test 5a | Non-Existent Item (`9999`) | Raises `ORA-20003` | `[PASS] Caught expected ORA-20003 error` | **PASS** |
| Test 5b | Non-Existent Supplier (`9999`) | Raises `ORA-20004` | `[PASS] Caught expected ORA-20004 error` | **PASS** |
| Test 6 | Trigger `UPDATE` + `SHIPMENTS_LOG` Audit | Both `INSERT` and `UPDATE` logged for shipment `1007` | `LOGID 8 (UPDATE)` and `LOGID 7 (INSERT)` for `1007` | **PASS** |
| Test 7 | Relational Views (`v_shipments_details`, `v_shipments_summary`) | `7` detail rows, `3` category summary rows | Exact match (`Electronics: 4/80/33750`, `Furniture: 2/20/4440`, `Storage: 1/20/6400`) | **PASS** |
| Test 8 | `USER2` `EXECUTE` on `user1.register_shipment` + `ROLLBACK` | Stock increments `40 -> 42` then rolls back cleanly | `[PASS] USER2 executed user1.register_shipment (Stock: 40 -> 42).` | **PASS** |

---

## 4. Visual Evidence (`DB-24`)
- `docs/screenshots/05_cursor_report.png` — `01_inventory_cursor_report.sql` output (PR #18)
- `docs/screenshots/06_additional_query.png` — `02_analytical_queries.sql` output (PR #18)
- `docs/screenshots/07_automated_test_suite.png` — `01_automated_test_suite.sql` output (PR #18)

## 5. Conclusion
All functional tests in `01_automated_test_suite.sql` and reporting scripts passed on live Oracle SQL*Plus. Full `@run_all.sql` (Steps 1–9) post-`2cc47fb` re-run table is ready for final sign-off.
