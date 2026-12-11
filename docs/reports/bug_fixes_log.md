# DB-21: Bug Fixing, Edge Cases & Consistency Alignment Log

- **Trello Card:** `DB-21` (Bug Fixing, Edge Cases & Consistency Alignment)
- **Coordinator (DRI):** Mostafa (`mostafaelsonny`)
- **Project:** Warehouse Inventory System (Oracle Database 2 — Project 14)
- **Target Branch:** `develop` (from `feature/integration-pipeline`)
- **Audit Baseline:** `b9bf212` (`origin/develop`)

---

## Summary of Pre-Release Audit Findings & Resolutions

| # | Area | Finding Detected During Full `develop` Audit | Resolution Applied | Affected File(s) | Status |
|---|---|---|---|---|---|
| 1 | **Automated Pipeline (`Part g`)** | `sql/07_reporting/02_analytical_queries.sql` was tested standalone but not invoked by `run_all.sql`, leaving Part (g) outside the one-click pipeline. | Added `@@sql/07_reporting/02_analytical_queries.sql` in `run_all.sql` Step 8 right after `01_inventory_cursor_report.sql`. | `run_all.sql` | **Fixed** |
| 2 | **Security / Log Hygiene** | `CONNECT` commands in `sql/08_concurrency/01_row_level_blocking_*.sql` ran with `SET ECHO ON`, echoing passwords if spooled or captured. | Wrapped `CONNECT` lines with `SET ECHO OFF` / `SET ECHO ON` across all blocking and deadlock scripts. | `sql/08_concurrency/01_row_level_blocking_demo.sql`, `01_row_level_blocking_user1.sql`, `01_row_level_blocking_user2.sql`, `02_deadlock_*.sql` | **Fixed** |
| 3 | **Deadlock Runnable Scripts (`Part j`)** | `sql/08_concurrency/02_deadlock_simulation.sql` existed only as a commented guide without runnable companion scripts or live `ORA-00060` evidence. | Created runnable `02_deadlock_user1.sql` and `02_deadlock_user2.sql`, upgraded `02_deadlock_simulation.sql`, and verified `ORA-00060` + `ROLLBACK` live on Oracle `FREEPDB1`. | `sql/08_concurrency/02_deadlock_simulation.sql`, `02_deadlock_user1.sql`, `02_deadlock_user2.sql`, `docs/screenshots/09_deadlock_ora00060.png` | **Fixed** |
| 4 | **Repository Packaging Hygiene** | All 7 course PDF manuals (`Database-2_Projects_Ideas.pdf`, `DB2_Section1.pdf`–`6.pdf`) were duplicated in both the repository root and `docs/specs/`. | Removed the 7 duplicate root PDFs while preserving the canonical copies in `docs/specs/`. | Root directory (`docs/specs/` retained) | **Fixed** |
| 5 | **Documentation & Test Matrix Alignment** | `docs/TEST_CASES.md` referenced 9 planned screenshot filenames that differed from committed filenames and cited outdated line numbers (`54–58` vs `60–64`; `23–25` vs `53–74`). Day-1 design docs still contained stale draft/pending-approval checkboxes. | Aligned all evidence paths and line numbers in `docs/TEST_CASES.md` and marked approved status in `SECURITY_PLAN.md`, `DATABASE_DESIGN.md`, `FUNCTIONS_DESIGN.md`, and `REPORT_DESIGN.md`. | `docs/TEST_CASES.md`, `docs/SECURITY_PLAN.md`, `docs/DATABASE_DESIGN.md`, `docs/FUNCTIONS_DESIGN.md`, `docs/REPORT_DESIGN.md` | **Fixed** |
| 6 | **Unified Clean Evidence & Image Format** | Three PR #18 captures (`05_cursor_report.png`, `06_additional_query.png`, `07_automated_test_suite.png`) were JPEG-encoded with `.png` extensions, and `07_automated_test_suite.png` reflected a repeat run (`40 -> 55`) instead of a fresh pipeline run (`25 -> 40`). Dedicated Part (d) and Part (h) captures were missing. | Executed a clean fresh-start run of `@run_all.sql` (twice for idempotency) and all standalone verification scripts on live Oracle Free `FREEPDB1`, generating true-PNG evidence across all Parts `(a)`–`(k)`. | `docs/screenshots/*.png`, `docs/reports/functional_test_matrix.md` | **Verified in Phase 3** |

---

## Verification Checklist
- [x] Zero invalid Oracle objects (`SELECT COUNT(*) FROM user_objects WHERE status <> 'VALID'` = `0`).
- [x] Zero `COMMIT` statements inside `REGISTER_SHIPMENT` or `TRG_SHIPMENTS_LOG`.
- [x] Zero Oracle-invalid `AS` table aliases across all `.sql` scripts.
- [x] Zero plaintext passwords echoed in `logs/run_all_execution.log`.
- [x] Zero broken file or screenshot references across `docs/*.md`.
