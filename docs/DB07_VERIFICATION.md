# DB-07 Runtime Verification

**Run date:** 2026-12-10
**Database:** Oracle AI Database 26ai Free, release 23.26.4.0.0 (local development instance)
**Container:** `FREEPDB1`
**Client:** SQL*Plus 23.26.4.0.0

## Results

| Acceptance check | Result |
|---|---|
| SYSDBA setup completed in `FREEPDB1` and left the session as `USER1` | PASS |
| `MANAGER_USER` has `MANAGER_ROLE` as its default role | PASS |
| USER1 has direct creation privileges and `CREATE SESSION` with `ADMIN_OPTION=YES` | PASS |
| USER1 created and dropped `DB07_USER1_DDL_TEST` | PASS |
| USER1 granted `SELECT ON ITEMS` to USER2 with `GRANTABLE=YES` | PASS |
| USER2 received the expected table privileges and could reconnect | PASS |
| Manager altered USER2's quota without changing the shared password; USER2 remained `OPEN` and reconnected | PASS |
| Manager session query returned username, SID, and SERIAL# | PASS |
| `run_all.sql` completed and its automated suite emitted no failing checks | PASS |
| DB-16 dictionary audit found every project object `VALID` | PASS |

## How the local run was performed

The database is a local development instance. The pipeline was run from a SQL*Plus session connected locally as SYSDBA and switched to `FREEPDB1`; the setup script uses that existing session, so no SYS password is stored in or echoed by the script.

The full `run_all.sql` pipeline completed with no unexpected `ORA-` or `SP2-` errors. For a repeat run, first close project sessions connected as `USER1`, `USER2`, or `MANAGER_USER`, then reconnect as SYSDBA to FREEPDB1; the bootstrap intentionally re-raises errors if an account still has an active session. The separate privilege verification and both DB-16 scripts also completed successfully. `alter_user_audit.sql` changes USER2's quota (as allowed by Part (c)) and reconnects with the unchanged shared test password configured in `01_security_setup.sql`. `session_profiling.sql` returned the Manager session and reported every counted object as valid.

## SQL*Plus image evidence

The following PNGs are readable renderings of the actual saved SQL*Plus output. They are log excerpts, not desktop screenshots. The relevant output is also transcribed below so reviewers can verify the result without access to the ignored local log files.

### Privilege query output

Captured from `logs/local_audit_check.log` during the run above. A4 returned 12 rows (two `MANAGER_ROLE` dictionary grants and ten `USER2` grants); B2 returned 11 rows including Oracle's `PUBLIC` `INHERIT PRIVILEGES` row; C2 returned ten received grants. No query returned a `SHIPMENTS_LOG` grant for USER2.

```text
=== A3. System privileges of the role and of the users ===
GRANTEE      PRIVILEGE               ADM
MANAGER_ROLE ALTER USER              NO
MANAGER_ROLE CREATE SESSION          NO
MANAGER_ROLE CREATE USER             NO
MANAGER_ROLE GRANT ANY PRIVILEGE     NO
USER1        CREATE PROCEDURE        NO
USER1        CREATE SEQUENCE         NO
USER1        CREATE SESSION           YES
USER1        CREATE TABLE             NO
USER1        CREATE TRIGGER           NO
USER1        CREATE VIEW              NO
USER2        CREATE SESSION           NO
11 rows selected.

=== A4. Object privileges ===
GRANTEE      OWNER  TABLE_NAME           PRIVILEGE  GRANTABLE GRANTOR
MANAGER_ROLE SYS    V_$LOCK              SELECT     NO        SYS
MANAGER_ROLE SYS    V_$SESSION           SELECT     NO        SYS
USER2        USER1  ITEMS                SELECT     YES       USER1
USER2        USER1  ITEMS                UPDATE     NO        USER1
USER2        USER1  REGISTER_SHIPMENT    EXECUTE    NO        USER1
USER2        USER1  SEQ_SHIPMENTS        SELECT     NO        USER1
USER2        USER1  SHIPMENTS            INSERT     NO        USER1
USER2        USER1  SHIPMENTS            SELECT     NO        USER1
USER2        USER1  SHIPMENTS            UPDATE     NO        USER1
USER2        USER1  SUPPLIERS            SELECT     NO        USER1
USER2        USER1  V_SHIPMENTS_DETAILS  SELECT     NO        USER1
USER2        USER1  V_SHIPMENTS_SUMMARY  SELECT     NO        USER1
12 rows selected.

=== B0. Verify USER1 can create and drop a table ===
Table created.
Table dropped.

=== B1. System privileges held by USER1 ===
USERNAME  PRIVILEGE          ADMIN_OPTION
USER1     CREATE PROCEDURE   NO
USER1     CREATE SEQUENCE    NO
USER1     CREATE SESSION     YES
USER1     CREATE TABLE       NO
USER1     CREATE TRIGGER     NO
USER1     CREATE VIEW        NO
6 rows selected.

=== B2. Object privileges USER1 has granted ===
GRANTEE  TABLE_NAME           PRIVILEGE             GRANTABLE
PUBLIC   USER1                INHERIT PRIVILEGES     NO
USER2    ITEMS                SELECT                YES
USER2    ITEMS                UPDATE                NO
USER2    REGISTER_SHIPMENT    EXECUTE               NO
USER2    SEQ_SHIPMENTS        SELECT                NO
USER2    SHIPMENTS            INSERT                NO
USER2    SHIPMENTS            SELECT                NO
USER2    SHIPMENTS            UPDATE                NO
USER2    SUPPLIERS            SELECT                NO
USER2    V_SHIPMENTS_DETAILS  SELECT                NO
USER2    V_SHIPMENTS_SUMMARY  SELECT                NO
11 rows selected.

=== C1. System privileges held by USER2 ===
USERNAME  PRIVILEGE       ADMIN_OPTION
USER2     CREATE SESSION  NO

=== C2. Object privileges USER2 received ===
OWNER  TABLE_NAME           PRIVILEGE  GRANTABLE GRANTOR
USER1  ITEMS                SELECT     YES       USER1
USER1  ITEMS                UPDATE     NO        USER1
USER1  REGISTER_SHIPMENT    EXECUTE    NO        USER1
USER1  SEQ_SHIPMENTS        SELECT     NO        USER1
USER1  SHIPMENTS            INSERT     NO        USER1
USER1  SHIPMENTS            SELECT     NO        USER1
USER1  SHIPMENTS            UPDATE     NO        USER1
USER1  SUPPLIERS            SELECT     NO        USER1
USER1  V_SHIPMENTS_DETAILS  SELECT     NO        USER1
USER1  V_SHIPMENTS_SUMMARY  SELECT     NO        USER1
10 rows selected.
```

### End-to-end pipeline output

This excerpt preserves each deployment milestone and the final automated checks from `logs/local_pipeline_check.log`, including steps 4 through 8 that were omitted from the earlier image.

```text
[01_SECURITY] USER1 and USER2 created; USER1 has granted CREATE SESSION to USER2.
[02_SCHEMA] Tables, sequences, and indexes created successfully!
[02_SCHEMA] Audit table and trigger compiled successfully!
[03_DATA] Seed and historical data successfully ingested!
[04_FUNCTIONS] Analytical functions compiled successfully!
[05_PROCEDURES] REGISTER_SHIPMENT compiled and granted to USER2 successfully!
[06_VIEWS] Relational views created and granted successfully!
[07_REPORTING] Generating Shipments and Inventory Status Report...
WAREHOUSE SHIPMENTS and STOCK STATUS REPORT
Generated: 2026-12-10 05:25:46
- Total Shipments Reported  : 6
- In Stock Records (>= 20)  : 3
- Low Stock Records (< 20)  : 2
- Discontinued Item Records : 1
[PASS] Valid Shipment Registered. Stock updated: 25 -> 40
[PASS] Caught expected ORA-20001 error: Cannot register shipment for discontinued item ID: 105
[PASS] Zero qty caught expected ORA-20002 error.
[PASS] Negative qty caught expected ORA-20002 error.
[PASS] Caught expected ORA-20003 error: Specified Item ID (9999) does not exist.
[PASS] Caught expected ORA-20004 error: Specified Supplier ID (9999) does not exist.
[PASS] USER2 executed user1.register_shipment (Stock: 40 -> 42).
[10_TESTS] Test Suite Completed Successfully!
>>> PIPELINE EXECUTION COMPLETED SUCCESSFULLY (ZERO UNHANDLED ERRORS) <<<
```

### End-to-end pipeline

![SQL*Plus pipeline result rendered from the saved execution log](screenshots/db07_pipeline_log.png)

### DB-07 privilege verification

![DB-07 grants and account states rendered from the saved SQL*Plus verification log](screenshots/db07_privilege_log.png)

### USER1 and USER2 privilege details

![Complete USER1 and USER2 privilege query output, including C1 and C2, rendered from the saved SQL*Plus verification log](screenshots/db07_user_grants.png)

### DB-16 account and object audit

![DB-16 USER2 account state, manager session, and valid object totals rendered from the saved SQL*Plus verification log](screenshots/db16_audit_log.png)
