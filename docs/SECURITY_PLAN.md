# Security Plan — Warehouse Inventory System (Project 14)

| | |
|---|---|
| **Owner** | Yousef (youssefahmed36) — Database Security Engineer |
| **Branch** | `feature/security-setup` → PR to `develop` |
| **Status** | Approved & Verified (Implemented and verified on Oracle Free `FREEPDB1`) |
| **Scope** | General Rules Section 2 + Parts (a), (b) prerequisites, (c) |
| **Related files** | `sql/01_security/01_security_setup.sql`, `sql/01_security/privilege_verification.sql`, `sql/09_admin_audit/alter_user_audit.sql`, `sql/09_admin_audit/session_profiling.sql` |

---

## 1. Objective

Apply a strict, hierarchical security model to the project's Oracle database so that:

- **System administration** (DBA / Manager) is fully separated from **object ownership** (User 1) and from **data entry** (User 2).
- Every level receives the **minimum privileges** needed for its job (least privilege).
- No PL/SQL object fails because a privilege was received through a role.

## 2. Environment

| Item | Value |
|---|---|
| Database | **Verified environment:** Oracle AI Database 26ai Free, release 23.26.4.0.0 (local development instance; `FREEPDB1`) |
| Container | **`FREEPDB1`** (a PDB) — never `CDB$ROOT` |
| Tablespace | `USERS` |
| Tools | VS Code SQL Developer extension / SQL Developer / SQL*Plus |

**Why a PDB?** Inside `CDB$ROOT`, every user and role name must start with `C##`. Inside `FREEPDB1` we can use plain names (`USER1`, not `C##USER1`). Always verify the container before running anything:

```sql
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') FROM dual;   -- Expected: FREEPDB1
```

## 3. Three-Level Security Hierarchy

```mermaid
flowchart TD
    DBA["DBA (SYS as SYSDBA @ FREEPDB1)"]
    ROLE["MANAGER_ROLE<br/>CREATE SESSION, CREATE USER, ALTER USER,<br/>GRANT ANY PRIVILEGE, SELECT ON SYS.V_$SESSION and SYS.V_$LOCK"]
    MGR["MANAGER_USER"]
    U1["USER1 — Object Owner<br/>Direct grants: CREATE SESSION (ADMIN OPTION), CREATE TABLE,<br/>SEQUENCE, VIEW, PROCEDURE, TRIGGER + QUOTA UNLIMITED ON USERS"]
    U2["USER2 — Data Entry"]
    OBJ["Project objects owned by USER1<br/>ITEMS, SUPPLIERS, SHIPMENTS, SHIPMENTS_LOG,<br/>REGISTER_SHIPMENT, views, trigger"]

    DBA -- "creates user + role, grants privileges to role" --> ROLE
    DBA -- "GRANT role" --> MGR
    ROLE -. "privileges received via role" .-> MGR
    MGR -- "CREATE USER + direct GRANTs + QUOTA" --> U1
    MGR -- "CREATE USER" --> U2
    MGR -- "ALTER USER (Part c)" --> U2
    U1 -- "GRANT CREATE SESSION (uses ADMIN OPTION)" --> U2
    U1 -- "creates" --> OBJ
    U1 -- "approved object privileges (one WITH GRANT OPTION)" --> U2
    U2 -- "SELECT / INSERT / UPDATE / EXECUTE; no SHIPMENTS_LOG access" --> OBJ
```

No arrow points upward: nobody grants privileges to a level above them, so there is **no circular privilege chain** (see Section 9).

## 4. Execution Order and Responsibilities

| # | Actor | Action | Notes |
|---|---|---|---|
| 1 | DBA (`SYS`) | Create `MANAGER_USER` and `MANAGER_ROLE`, grant the required system and dictionary-view privileges, then grant the role to the Manager | Connect as `SYS AS SYSDBA` to `FREEPDB1` (required to grant `SELECT` on `SYS.V_$SESSION` and `SYS.V_$LOCK`) |
| 2 | Manager | Create `USER1` and `USER2` | Works through a role — enough for plain SQL statements |
| 2 | Manager | Grant USER1 its privileges **directly** + the quota | See Section 5 |
| 3 | User 1 | Grant `CREATE SESSION` to USER2 | Uses the `ADMIN OPTION` received in step 2 |
| 3 | User 1 | Create tables, sequences, log table, procedure, views, trigger | **Design engineer's task (Day 2+)** |
| 4 | User 1 → User 2 | Grant object privileges | Only after the objects exist |
| 5 | User 2 | Insert at least 5 valid rows into `SHIPMENTS` | |
| c | Manager | `ALTER USER` on USER2 + `V$SESSION` query | USER2 must not be left locked |

## 5. Privilege Matrix

### 5.1 System privileges

| Privilege | MANAGER_ROLE | USER1 | USER2 |
|---|:---:|:---:|:---:|
| `CREATE SESSION` | ✔ | ✔ (**WITH ADMIN OPTION**, direct) | ✔ (from USER1) |
| `CREATE USER` | ✔ | — | — |
| `ALTER USER` | ✔ | — | — |
| `GRANT ANY PRIVILEGE` | ✔ | — | — |
| `CREATE TABLE` | — | ✔ direct | — |
| `CREATE SEQUENCE` | — | ✔ direct | — |
| `CREATE VIEW` | — | ✔ direct | — |
| `CREATE PROCEDURE` | — | ✔ direct | — |
| `CREATE TRIGGER` | — | ✔ direct | — |
| `QUOTA UNLIMITED ON USERS` | — | ✔ | — |

### 5.2 Object privileges — granted by USER1 to USER2

| Object | SELECT | INSERT | UPDATE | EXECUTE | Notes |
|---|:---:|:---:|:---:|:---:|---|
| `ITEMS` | ✔ **(WITH GRANT OPTION)** | — | ✔ | — | UPDATE needed for the deadlock demo (Part j) |
| `SUPPLIERS` | ✔ | — | — | — | |
| `SHIPMENTS` (transaction table) | ✔ | ✔ | ✔ | — | INSERT for data entry; UPDATE for blocking (Part i) and deadlock (Part j) |
| `SHIPMENTS_LOG` | — | — | — | — | No direct USER2 access; the trigger writes with its owner's rights, and log review is performed as USER1 |
| `REGISTER_SHIPMENT` | — | — | — | ✔ | |

> The mandatory `GRANT OPTION` (at least one object privilege) is covered by `SELECT ON ITEMS`.

## 6. Why Direct Grants for USER1?

Procedures, triggers and views run with **definer's rights** by default, i.e. with the privileges of their owner. While such objects are compiled and executed, **roles are disabled**, so privileges received through a role are not counted. If `CREATE PROCEDURE` were granted to USER1 through a role, creating the procedure would fail with `ORA-01031: insufficient privileges`.

Therefore:
- **USER1**: every privilege is granted **directly**.
- **Manager**: a role is enough, because the Manager only runs plain SQL statements (it builds no PL/SQL).

## 7. ADMIN OPTION vs. GRANT OPTION

| | `WITH ADMIN OPTION` | `WITH GRANT OPTION` |
|---|---|---|
| Applies to | System privileges and roles | Object privileges |
| Can the receiver pass it on? | Yes | Yes |
| When it is revoked from the receiver | **Not** revoked from those they already granted it to | **Revoked** from everyone who received it through them (**cascading revoke**) |
| Example in this project | `CREATE SESSION`: Manager → USER1 | `SELECT ON ITEMS`: USER1 → USER2 |
| Where it shows in the dictionary | `ADMIN_OPTION = 'YES'` in `DBA_SYS_PRIVS` / `DBA_ROLE_PRIVS` | `GRANTABLE = 'YES'` in `DBA_TAB_PRIVS` / `USER_TAB_PRIVS_MADE` |

### 7.1 Example: ADMIN OPTION (no cascade)

```sql
-- Manager
GRANT CREATE SESSION TO user1 WITH ADMIN OPTION;
-- User1
GRANT CREATE SESSION TO user2;
-- Manager
REVOKE CREATE SESSION FROM user1;
-- Result: USER1 loses the privilege, but USER2 keeps it (no cascade).
```

### 7.2 Example: GRANT OPTION (cascading revoke)

```sql
-- User1
GRANT SELECT ON items TO user2 WITH GRANT OPTION;
-- User2 (assuming a temporary test user user3)
GRANT SELECT ON user1.items TO user3;
-- User1
REVOKE SELECT ON items FROM user2;
-- Result: USER2 loses the privilege AND USER3 loses it automatically (cascade).
```

> These examples are illustrative only and must not be run against the real project accounts. To try them, create a temporary test user and drop it afterwards.

## 8. Quota and ORA-01950

Without a quota, USER1 cannot create tables and gets `ORA-01950: no privileges on tablespace 'USERS'`. The Manager fixes this with:

```sql
ALTER USER user1 QUOTA UNLIMITED ON USERS;
```

## 9. Theoretical Verification

### 9.1 No circular privilege chain
Grants flow in one direction only: `DBA → Manager → USER1 → USER2`. USER2 grants nothing to anyone above it, and it cannot pass on any system privilege, because it received `CREATE SESSION` without `ADMIN OPTION`.

### 9.2 PL/SQL will not fail because of roles
All of USER1's creation privileges (`CREATE PROCEDURE`, `CREATE TRIGGER`, `CREATE VIEW`, `CREATE TABLE`, `CREATE SEQUENCE`) are **direct grants**, and USER1 has no role at all. The only role (`MANAGER_ROLE`) belongs to the Manager, who runs plain SQL only.

### 9.3 Dictionary queries expose the options
`privilege_verification.sql` shows `ADMIN_OPTION` and `GRANTABLE` explicitly. Expected results:

| Query | Expected value |
|---|---|
| `DBA_SYS_PRIVS` for USER1, `CREATE SESSION` | `ADMIN_OPTION = YES` |
| `DBA_SYS_PRIVS` for USER2, `CREATE SESSION` | `ADMIN_OPTION = NO` |
| `USER_TAB_PRIVS_MADE` at USER1, `SELECT` on `ITEMS` | `GRANTABLE = YES` |
| `USER_TAB_PRIVS_RECD` at USER2, `SELECT` on `ITEMS` | `GRANTABLE = YES` |

## 10. Coordination Points with the Team

1. **Execution order:** `01_security_setup.sql` creates the role and users and grants `CREATE SESSION`; table, sequence, and procedure object grants are issued by the data/procedure scripts after those objects exist.
2. **Shipment sequence:** USER2 inserts historical shipments using `USER1.SEQ_SHIPMENTS.NEXTVAL`, so USER1 grants `SELECT ON SEQ_SHIPMENTS` before the USER2 inserts.
3. **Trigger and log table:** the trigger runs with its owner's rights, so USER2 needs no privilege on `SHIPMENTS_LOG`; log review is performed as USER1.
4. **Object names:** final names must be agreed with the design engineer (Munzer): `ITEMS`, `SUPPLIERS`, `SHIPMENTS`, `SHIPMENTS_LOG`, `REGISTER_SHIPMENT`, plus any extra tables.
5. **Passwords:** the values in the script are for testing only. Never push real passwords to GitHub.

## 11. Definition of Done

- [x] General Rules Section 2 requirements understood
- [x] Draft SQL written for DBA, Manager, User 1 and User 2
- [x] ADMIN OPTION vs. GRANT OPTION documented with examples
- [x] Security plan draft approved by the Team Lead (Mostafa)
