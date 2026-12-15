# 🎓 Live Defense Guide & Professor Q&A Cheatsheet — Warehouse Inventory System (Project 14)

> **Purpose:** Prepare all 6 team members to deliver a confident, zero-hesitation live demonstration and answer every technical & individual discussion question from the professor/TA to guarantee **15 / 15 Marks** (**12 Marks** Criteria `A`–`K` + **3 Marks** Individual Question).

---

## 1. Five-Minute Live Demo Script (Copy-Paste Ready)

Run from the repository root (`warehouse-inventory-system/`) in **SQL*Plus** connected to **`FREEPDB1`** as **`SYS AS SYSDBA`**:

### Step 1 — One-Click Automated Deployment & Test Suite (`Parts a, b, d, e, f, g, h, k`)
```sql
CONN sys/<SYS_PASSWORD>@localhost:1521/FREEPDB1 AS SYSDBA
@run_all.sql
```
**What this proves live in ~10 seconds:**
- `01_security_setup.sql`: Creates `MANAGER_ROLE`, `MANAGER_USER`, `USER1` (direct grants + `CREATE SESSION WITH ADMIN OPTION` + `QUOTA UNLIMITED`), `USER2`, and `USER1` grants `CREATE SESSION` to `USER2`.
- `01_create_tables.sql`: Creates `ITEMS`, `SUPPLIERS`, `SHIPMENTS`, sequences (`101`, `201`, `1001`), FK indexes, and proves **6 constraint rejections** (`ORA-02290`, `ORA-02291`, `ORA-00001`).
- `02_create_log_table_and_trigger.sql`: Creates `SHIPMENTS_LOG`, `SEQ_SHIPMENTS_LOG`, and `TRG_SHIPMENTS_LOG`, proves `DELETE` rejection on `CHK_LOG_ACTION`, and demonstrates `INSERT` + `UPDATE` logging.
- `01_seed_reference_data.sql`: Loads 5 suppliers & 6 items (`USER1`), grants object privileges (`SELECT ON items WITH GRANT OPTION`), switches to `USER2` to insert 6 historical shipments, switches back to `USER1` to mark Item `105` discontinued (`IsDiscontinued = 1`).
- `01_analytical_functions.sql` & `01_register_shipment.sql` & `01_relational_views.sql`: Compiles all 3 functions, stored procedure (with `GRANT EXECUTE` to `USER2`), and both views (`V_SHIPMENTS_DETAILS`, `V_SHIPMENTS_SUMMARY`).
- `01_inventory_cursor_report.sql` & `02_analytical_queries.sql`: Prints the formatted cursor report (showing all 3 branches: `IN STOCK`, `LOW STOCK`, `DISCONTINUED ITEM`) and the supplier performance analytics query (Part `g`).
- `01_automated_test_suite.sql`: Verifies functions via `DUAL`, valid `REGISTER_SHIPMENT` (`Stock: 25 -> 40`), exceptions `ORA-20001`..`ORA-20004`, trigger `INSERT` & `UPDATE` rows in `SHIPMENTS_LOG`, views output, and **`USER2` execution of `user1.register_shipment`**.

### Step 2 — Data Dictionary Proof (`Part a`) & `ALTER USER` / `V$SESSION` (`Part c`)
```sql
CONN sys/<SYS_PASSWORD>@localhost:1521/FREEPDB1 AS SYSDBA
@sql/01_security/privilege_verification.sql
@sql/09_admin_audit/alter_user_audit.sql
@sql/09_admin_audit/session_profiling.sql
```
**Key points to highlight to the professor:**
- `ADMIN_OPTION = YES` on `USER1`'s `CREATE SESSION` (`DBA_SYS_PRIVS` / `USER_SYS_PRIVS`).
- `GRANTABLE = YES` on `USER2`'s `SELECT ON USER1.ITEMS` (`USER_TAB_PRIVS_MADE` / `USER_TAB_PRIVS_RECD`).
- `USER2` has **zero privileges on `SHIPMENTS_LOG`** (trigger executes with definer/owner rights — General Rules §4).
- `MANAGER_USER` runs `ALTER USER user2 QUOTA 25M ON USERS` (leaves `USER2` `OPEN`) and queries `V$SESSION WHERE sid = SYS_CONTEXT('USERENV', 'SID')` in the **same session**.
- `session_profiling.sql` confirms **`0` INVALID objects** across all tables, sequences, views, functions, procedure, and trigger.

### Step 3 — Tie-Breaker & Cross-User View Proof (`Parts d & h`)
```sql
CONN user1/<USER1_PASSWORD>@localhost:1521/FREEPDB1
@sql/04_functions/02_verify_functions.sql
@sql/06_views/02_verify_views.sql
```

### Step 4 — Live Row-Level Blocking Demo (`Part i` — 3 Terminals)
1. **Terminal A (`USER1`):** `@sql/08_concurrency/01_row_level_blocking_user1.sql` *(holds lock on `SHIPMENTS 1001`, pauses)*.
2. **Terminal B (`USER2`):** `@sql/08_concurrency/01_row_level_blocking_user2.sql` *(blocks/waits on `SHIPMENTS 1001`)*.
3. **Terminal C (`MANAGER_USER`):** `@sql/08_concurrency/01_row_level_blocking_demo.sql` *(shows `USERNAME, SID, SERIAL#, EVENT = 'enq: TX - row lock contention', BLOCKING_SESSION`, clearly labeling `BLOCKER` vs `WAITING`)*.
4. Press **Enter** in Terminal A (`ROLLBACK`) → Terminal B immediately resumes and completes → press **Enter** in Terminal B (`ROLLBACK`).

### Step 5 — Live Circular Deadlock Demo (`Part j` — 2 Terminals)
1. **Terminal A (`USER1`):** `@sql/08_concurrency/02_deadlock_user1.sql` *(locks `SHIPMENTS 1001`, pauses)*.
2. **Terminal B (`USER2`):** `@sql/08_concurrency/02_deadlock_user2.sql` *(locks `ITEMS 101`, pauses)*.
3. **Terminal A:** Press **Enter** → `USER1` tries to update `ITEMS 101` and **WAITS**.
4. **Terminal B:** Press **Enter** → `USER2` tries to update `SHIPMENTS 1001`, completing the circular wait → within ~3 seconds Oracle detects the deadlock and raises **`ORA-00060: deadlock detected while waiting for resource`** in one of the two sessions (in our recorded run, **Session A `USER1`** receives `ORA-00060` on its waiting `UPDATE items`, and **Session B `USER2`** completes `1 row updated` once Session A rolls back).
5. Both terminals execute **`ROLLBACK;`** to clean up both uncommitted transactions.

---

## 2. Role-by-Role Ownership & Expected Professor Questions (Q&A)

### 👑 Mostafa (`Team Lead & Integration` — Pipeline, Governance, Concurrency `i & j`)
- **Q1: Why did you connect to `FREEPDB1` instead of `CDB$ROOT`?**
  - **A:** Oracle 12c+ uses Multitenant architecture. In `CDB$ROOT`, every common user/role must be prefixed with `C##`. Connecting to the pluggable database (`FREEPDB1`) allows clean local names (`MANAGER_USER`, `USER1`, `USER2`, `MANAGER_ROLE`) as required by General Rules §1. We enforce this with a runtime guard (`SYS_CONTEXT('USERENV', 'CON_NAME') <> 'FREEPDB1'`).
- **Q2: Why must you run `ROLLBACK` in BOTH sessions after `ORA-00060`?**
  - **A:** Oracle only rolls back the **single failing statement** that triggered `ORA-00060`, **not** the entire transaction. Both sessions still hold their earlier row locks (`SHIPMENTS 1001` and `ITEMS 101`), so explicit `ROLLBACK` (or `COMMIT`) in both sessions is mandatory to release locks and leave the database clean.
- **Q3: How does `run_all.sql` guarantee zero silent errors and password safety?**
  - **A:** It starts with `WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK` and `WHENEVER OSERROR EXIT FAILURE`, so any unhandled error halts immediately, and wraps every `CONNECT` command in `SET ECHO OFF` / `SET ECHO ON` so passwords never appear in `logs/run_all_execution.log`.

### 🔐 Yousef (`Security & DBA` — Parts `a & c`)
- **Q4: Why did `USER1` receive its privileges directly, while `MANAGER_USER` received them through `MANAGER_ROLE`?**
  - **A:** PL/SQL objects (procedures, functions, triggers) and views compile and execute under **definer's rights** by default, during which **roles are disabled**. If `USER1` received `CREATE TABLE`/`CREATE PROCEDURE` through a role, compilation would fail with `ORA-01031: insufficient privileges`. `MANAGER_USER` only executes plain SQL DDL/DCL statements, where roles work normally.
- **Q5: What is the difference between `WITH ADMIN OPTION` and `WITH GRANT OPTION`?**
  - **A:** `WITH ADMIN OPTION` applies to **system privileges/roles** (e.g., `CREATE SESSION` granted to `USER1`, visible as `ADMIN_OPTION = 'YES'` in `DBA_SYS_PRIVS`) and does **not** cascade on `REVOKE`. `WITH GRANT OPTION` applies to **object privileges** (e.g., `SELECT ON ITEMS` granted to `USER2`, visible as `GRANTABLE = 'YES'` in `USER_TAB_PRIVS_MADE`) and **cascades** automatically if revoked.
- **Q6: Why didn't you grant `USER2` any privilege on `SHIPMENTS_LOG`?**
  - **A:** Per General Rules §4, `TRG_SHIPMENTS_LOG` runs with its **owner's (`USER1`) rights**. When `USER2` inserts or updates `USER1.SHIPMENTS`, Oracle executes the trigger as `USER1`, so `USER2` needs zero privileges on `SHIPMENTS_LOG` (least privilege!).
- **Q7: Why did `USER1` need `QUOTA UNLIMITED ON USERS`?**
  - **A:** Without a tablespace quota, creating a table or inserting rows fails with `ORA-01950: no privileges on tablespace 'USERS'`.

### 🗄️ Monzer (`Database Design & Schema` — Parts `b & k` + Data)
- **Q8: Why is `IsDiscontinued` stored as `NUMBER(1)` with `CHECK (isdiscontinued IN (0, 1))` instead of `BOOLEAN`?**
  - **A:** General Rules §3 requires compatibility with Oracle versions prior to 23ai, which did not support SQL `BOOLEAN` table columns; `NUMBER(1)` with `CHECK (0, 1)` is the standard Oracle convention (`1 = Discontinued`, `0 = Active`).
- **Q9: Why is `Item 105` marked `IsDiscontinued = 1` AFTER `USER2` inserts historical shipments?**
  - **A:** Project 14 Design Notes explicitly require at least one discontinued item with historical shipment records so that Part (f) prints `'DISCONTINUED ITEM'` on its historical shipment while Part (e) rejects any *new* shipment for Item `105` with `ORA-20001`.
- **Q10: Why doesn't `SHIPMENTS_LOG` have a Foreign Key to `SHIPMENTS`?**
  - **A:** Audit logs must preserve historical traceability even if transaction rows are archived or purged later, and Project 14 Part (k) specifies `LogID (PK), ShipmentID, ActionType, ActionTime` without an enforced FK.
- **Q11: Why is `TRG_SHIPMENTS_LOG` an `AFTER INSERT OR UPDATE FOR EACH ROW` trigger?**
  - **A:** `AFTER` ensures the DML passed all table constraints before writing an audit record, `FOR EACH ROW` captures every affected shipment via `:NEW.shipmentid`, and `INSERTING` / `UPDATING` predicates reliably set `ActionType` to `'INSERT'` or `'UPDATE'`.

### ⚙️ Ebrahim (`PL/SQL Developer` — Part `e`)
- **Q12: Why is there NO `COMMIT` inside `REGISTER_SHIPMENT`?**
  - **A:** General Rules §4 mandates that transaction control belongs strictly to the caller. Omitting internal `COMMIT` makes the procedure composable inside larger atomic transactions and allows callers/tests (such as our `USER2` test block) to `ROLLBACK` cleanly.
- **Q13: Walk through the validation order and custom error codes in `REGISTER_SHIPMENT`.**
  - **A:** (1) Quantity `IS NULL OR <= 0` → **`-20002`**; (2) Item lookup `NO_DATA_FOUND` → **`-20003`**; (3) `IsDiscontinued = 1` (Project 14 mandatory rule) → **`-20001`**; (4) Supplier missing → **`-20004`**. Only if all 4 checks pass does it compute `TotalCost = p_quantity * v_unit_cost`, insert into `SHIPMENTS` (`SYSDATE`), fire `TRG_SHIPMENTS_LOG`, and increment `ITEMS.StockQuantity`.
- **Q14: What happens if a direct `INSERT` by `USER2` adds a shipment vs. calling `REGISTER_SHIPMENT`?**
  - **A:** Per General Rules §3, direct historical `INSERT`s by `USER2` do not update `StockQuantity`; only `REGISTER_SHIPMENT` increments `StockQuantity` atomically. Both trigger `TRG_SHIPMENTS_LOG`.

### 📊 Rovan (`Functions & Views` — Parts `d & h`)
- **Q15: Why did you wrap `AVG` and `SUM` in `NVL(..., 0)`?**
  - **A:** In SQL, `AVG()` and `SUM()` return `NULL` when zero rows match (e.g., `'NonExistentCategory'` or supplier `9999`). General Rules §4 requires returning `0` instead of `NULL`.
- **Q16: How does `fn_most_shipped_item` break ties and handle an empty table?**
  - **A:** It aggregates `SUM(quantity)` per `itemid`, sorts by `ORDER BY s_sum.total_qty DESC, i.itemid ASC FETCH FIRST 1 ROW ONLY` (deterministic tie-break by smallest `ItemID`), and catches `NO_DATA_FOUND` to return `'NO_SHIPMENTS_FOUND'`.
- **Q17: Why can all three functions be called inside `SELECT fn(...) FROM dual`?**
  - **A:** Because they perform pure read-only `SELECT` operations with zero DML (`INSERT/UPDATE/DELETE`), avoiding `ORA-14551: cannot perform a DML operation inside a query`.
- **Q18: Why did you group `V_SHIPMENTS_SUMMARY` by `Category`?**
  - **A:** Project 14 Part (h) explicitly specifies `V_Shipments_SUMMARY` = number of shipments, total `Quantity`, and total `TotalCost` **per Item Category** (and we also granted `SELECT` on both views to `USER2`).

### 🧪 Febronia (`Reporting & QA` — Parts `f & g` + Testing)
- **Q19: Why must `IF r_rec.isdiscontinued = 1` be checked BEFORE `ELSIF r_rec.stockquantity < 20`?**
  - **A:** Item `105` (`Legacy Dot-Matrix Printer`) has `StockQuantity = 5` (which is `< 20`) AND `IsDiscontinued = 1`. Checking `IsDiscontinued = 1` first guarantees it prints `'DISCONTINUED ITEM'` instead of being misclassified as `'LOW STOCK'`, matching Project 14 Part (f) priority rules.
- **Q20: How is the Part (g) additional query different from `V_SHIPMENTS_DETAILS` and `V_SHIPMENTS_SUMMARY`?**
  - **A:** `V_SHIPMENTS_DETAILS` is unaggregated per-shipment detail; `V_SHIPMENTS_SUMMARY` aggregates per **Item Category**; our Part (g) query (`sql/07_reporting/02_analytical_queries.sql`) uses `SUPPLIERS LEFT JOIN SHIPMENTS` to aggregate performance per **Supplier** (total shipments, total quantity supplied, total cost supplied, average cost per shipment), preserving even zero-shipment suppliers via `LEFT JOIN`.

---

## 3. Official 15-Mark Grading Rubric & Quick Code Locator

| Criterion | Official Rubric Requirement | Max | Quick File Locator (Exact Script to Open in Discussion) |
|:---:|---|:---:|---|
| **A** | Users, Roles & Privileges (`ADMIN` & `GRANT OPTION`, Data Dictionary) | **2.0** | `sql/01_security/01_security_setup.sql`, `sql/01_security/privilege_verification.sql` |
| **B** | Tables, Constraints & Data (`PK/FK/CHECK`, sequences, log table, seed data) | **1.0** | `sql/02_schema/01_create_tables.sql`, `sql/03_data/01_seed_reference_data.sql` |
| **C** | `ALTER USER` + Session Info (`MANAGER_USER` modifies `USER2`; `username, SID, SERIAL#`) | **0.5** | `sql/09_admin_audit/alter_user_audit.sql`, `sql/09_admin_audit/session_profiling.sql` |
| **D** | Functions (3) (`SELECT fn(...) FROM dual`) | **1.5** | `sql/04_functions/01_analytical_functions.sql`, `sql/04_functions/02_verify_functions.sql` |
| **E** | Stored Procedure (`RAISE_APPLICATION_ERROR`; valid & failing calls) | **1.5** | `sql/05_procedures/01_register_shipment.sql`, `sql/10_tests/01_automated_test_suite.sql` |
| **F** | Report Block (`Cursor FOR LOOP` over joined query + `IF / ELSIF`) | **1.0** | `sql/07_reporting/01_inventory_cursor_report.sql` |
| **G** | Additional SQL Query (Joins `>= 2` tables, useful output) | **0.5** | `sql/07_reporting/02_analytical_queries.sql` |
| **H** | Views (2) (`V_SHIPMENTS_DETAILS` & `V_SHIPMENTS_SUMMARY`) | **1.0** | `sql/06_views/01_relational_views.sql`, `sql/06_views/02_verify_views.sql` |
| **I** | Blocking Demonstration (`USER1` / `USER2` / `MANAGER_USER` with `SID & SERIAL#`) | **1.0** | `sql/08_concurrency/01_row_level_blocking_*.sql` |
| **J** | Deadlock Demonstration (Transaction table vs Reference table, `ORA-00060`) | **1.0** | `sql/08_concurrency/02_deadlock_*.sql` |
| **K** | Trigger & Log Table (`AFTER INSERT OR UPDATE`, 1 `INSERT` + 1 `UPDATE` logged) | **1.0** | `sql/02_schema/02_create_log_table_and_trigger.sql`, `sql/10_tests/01_automated_test_suite.sql` |
| **+** | **Individual Question** (Answered by each student during discussion) | **3.0** | Section 2 Q&A above + Section 4 Live Challenge Drills below |

---

## 4. `+3 Marks` Individual Question: Live On-The-Spot Challenge Drills

In addition to conceptual questions, instructors often ask each student to **modify a rule or run a quick live check** during the discussion (3 marks out of 15):

- **Mostafa (`run_all.sql` & Concurrency `i`, `j`):**
  - *If asked: "What if we forget `ROLLBACK` before closing a window and hit `ORA-01940`?"* → Query `v$session` as `SYSDBA` and terminate stale sessions (`ALTER SYSTEM KILL SESSION '<sid>,<serial#>' IMMEDIATE;`).
  - *If asked: "Trace why `USER1` vs `USER2` chooses a deadlock victim."* → Explain the circular wait (`SHIPMENTS 1001` ↔ `ITEMS 101`) and why Oracle automatically aborts only the waiting statement (`ORA-00060`), requiring explicit `ROLLBACK` in **both** sessions.
- **Yousef (`01_security_setup.sql`, `privilege_verification.sql`, `alter_user_audit.sql`):**
  - *If asked: "Show from Data Dictionary right now who can still query `USER1.ITEMS` and whether `USER2` can pass it on."* → Query `DBA_TAB_PRIVS` / `USER_TAB_PRIVS_MADE` checking `GRANTABLE = 'YES'` (`SELECT ON USER1.ITEMS`), versus `PRIVILEGE` on `SHIPMENTS_LOG` (`0` rows for `USER2`).
  - *If asked: "Change `USER2`'s quota to `50M` as Manager and show your current SID."* → Connect as `MANAGER_USER`, run `ALTER USER user2 QUOTA 50M ON USERS;`, then `SELECT username, sid, serial# FROM v$session WHERE sid = SYS_CONTEXT('USERENV', 'SID');`.
- **Monzer (`01_create_tables.sql`, `02_create_log_table_and_trigger.sql`, `01_seed_reference_data.sql`):**
  - *If asked: "Prove `TRG_SHIPMENTS_LOG` handles both `INSERT` and `UPDATE` without allowing `'DELETE'`."* → Point to `CHK_LOG_ACTION CHECK (actiontype IN ('INSERT', 'UPDATE'))` and `INSERTING` / `UPDATING` inside `TRG_SHIPMENTS_LOG`, plus `LOGID 7` (`INSERT`) & `LOGID 8` (`UPDATE`).
  - *If asked: "Why didn't you use `ON DELETE CASCADE` on `SHIPMENTS`?"* → Financial/warehouse shipment audit trails must prevent accidental deletion of referenced items/suppliers.
- **Ebrahim (`01_register_shipment.sql`, `01_automated_test_suite.sql`):**
  - *If asked: "Add a max single-shipment limit of `500` units raising `-20005`."* → Add `IF p_quantity > 500 THEN RAISE_APPLICATION_ERROR(-20005, ...); END IF;` right after the `p_quantity <= 0` (`-20002`) guard.
  - *If asked: "Why did you check `v_is_discontinued = 1` with `RAISE_APPLICATION_ERROR(-20001, ...)` after `SELECT ... INTO`?"* → Because `SELECT ... INTO` handles missing items via `NO_DATA_FOUND` (`-20003`) first, cleanly separating missing IDs from discontinued items (`-20001`).
- **Rovan (`01_analytical_functions.sql`, `01_relational_views.sql`):**
  - *If asked: "What happens if `fn_most_shipped_item()` finds two items tied on max quantity?"* → Explain `ORDER BY s_sum.total_qty DESC, i.itemid ASC FETCH FIRST 1 ROW ONLY` returning smallest `ItemID` deterministically, proven in `02_verify_functions.sql`.
  - *If asked: "Query total value supplied to `Electronics` from your view."* → `SELECT total_cost FROM v_shipments_summary WHERE category = 'Electronics';`.
- **Febronia (`01_inventory_cursor_report.sql`, `02_analytical_queries.sql`):**
  - *If asked: "What if we classify `'CRITICAL STOCK'` when `stockquantity < 10`?"* → Keep `IF r_rec.isdiscontinued = 1` first, then insert `ELSIF r_rec.stockquantity < 10 THEN ...` before `ELSIF r_rec.stockquantity < 20`.
  - *If asked: "Why use `LEFT JOIN` instead of `INNER JOIN` in `02_analytical_queries.sql`?"* → So suppliers with `0` shipments still appear with `0` totals (`COUNT(s.shipmentid)` + `NVL(..., 0)`), rather than vanishing silently.
