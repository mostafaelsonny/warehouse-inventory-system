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

The full `run_all.sql` pipeline completed with no unexpected `ORA-` or `SP2-` errors. For a repeat run, first close project sessions connected as `USER1`, `USER2`, or `MANAGER_USER`, then reconnect as SYSDBA to FREEPDB1; the bootstrap intentionally re-raises errors if an account still has an active session. The separate privilege verification and both DB-16 scripts also completed successfully. `alter_user_audit.sql` changes USER2's quota (as allowed by Part (c)) and reconnects with the unchanged `User2_Pass1234` password. `session_profiling.sql` returned the Manager session and reported every counted object as valid.

## SQL*Plus image evidence

The following PNGs are readable renderings of the actual saved SQL*Plus output. They are log excerpts, not desktop screenshots.

### End-to-end pipeline

![SQL*Plus pipeline result rendered from the saved execution log](screenshots/db07_pipeline_log.png)

### DB-07 privilege verification

![DB-07 grants and account states rendered from the saved SQL*Plus verification log](screenshots/db07_privilege_log.png)

### DB-16 account and object audit

![DB-16 USER2 account state, manager session, and valid object totals rendered from the saved SQL*Plus verification log](screenshots/db16_audit_log.png)
