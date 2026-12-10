# DB-07 Runtime Verification

**Run date:** 2026-12-10  
**Database:** Oracle AI Database 26ai Free, release 23.26.4.0.0  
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
| Manager changed USER2's password, locked/unlocked the account, and left it `OPEN` | PASS |
| Manager session query returned username, SID, and SERIAL# | PASS |
| `run_all.sql` completed and its automated suite emitted no failing checks | PASS |

## How the local run was performed

The database was a newly installed local development instance. To avoid putting the SYS password in the repository or SQL*Plus logs, the local run used a temporary copy of the setup and verification scripts with the SYS connection switched to Windows OS authentication. The committed scripts were not changed for that local workaround; they retain the `sys_pwd` placeholder for the operator to set locally.

The SQL*Plus run exposed six item-seed statements whose trailing inline comments prevented SQL*Plus from executing them. Those comments were moved above their statements in `sql/03_data/01_seed_reference_data.sql`; the full pipeline then passed, including USER2 shipment inserts.

## Screenshot evidence

The Trello card requests screenshots of the execution and connection checks. This report records the SQL*Plus results, but screenshot files have not been attached to the PR.
