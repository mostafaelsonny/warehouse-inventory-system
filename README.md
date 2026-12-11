# 📦 Warehouse Inventory System (Oracle Database 2 Project)

[![Database](https://img.shields.io/badge/Oracle-26ai%20Free%20verified-F80000?logo=oracle&logoColor=white)](https://www.oracle.com/database/)
[![Trello Board](https://img.shields.io/badge/Trello-Sprint%20Board-0052CC?logo=trello&logoColor=white)](https://trello.com/b/gDM77eYl/db-warehouse-inventory-system-7-day-sprint)
[![Git Flow](https://img.shields.io/badge/GitFlow-main%20%7C%20develop-black?logo=git)](CONTRIBUTING.md)
[![License](https://img.shields.io/badge/Academic-Project%2014-success)](#)

---

## 🎯 Project Overview
The **Warehouse Inventory System** is an end-to-end enterprise relational database engineering project developed for the **Database 2** academic course (**Project 14**). It addresses supply-chain inventory intake, automated auditing, strict transactional consistency, analytical aggregations, and multi-user concurrency control on **Oracle Database Multitenant Architecture (PDB)**.

### Core Objectives
1. **Multi-User Security & Quotas:** Role-based access control, direct grants, and session monitoring across DBA, Manager, Schema Owner (`User 1`), and Operator (`User 2`).
2. **Relational Integrity:** Normalized relational schema (`ITEMS`, `SUPPLIERS`, `SHIPMENTS`) enforcing domain constraints, sequences, and B-Tree indexes.
3. **Automated Auditing:** Row-level audit logging (`SHIPMENTS_LOG`) via triggers (`TRG_SHIPMENTS_LOG`).
4. **Transactional Business Logic:** Stored procedure (`REGISTER_SHIPMENT`) validating stock conditions, preventing discontinued item intake, and maintaining caller-managed transaction boundaries (NO internal COMMIT).
5. **Analytical Capabilities:** Analytical functions (`NVL`, tie-breaking), relational views (`V_SHIPMENTS_DETAILS`, `V_SHIPMENTS_SUMMARY`), and an explicit cursor reporting block.
6. **Concurrency & Isolation:** Live verification of row-level lock blocking and circular deadlock detection (`ORA-00060`).

---

## 👥 Engineering Team & Roles

| Member | Role | Assigned Focus Area |
| :--- | :--- | :--- |
| **Mostafa** | **Team Leader & Project Manager** | Architecture, Pipeline Integration (`run_all.sql`), Concurrency Demos, Code Review |
| **Yousef** | **Security Engineer & DBA** | PDB Security Architecture, Multi-User Privileges, Tablespace Quotas, `V$SESSION` Profiling |
| **Monzer** | **Database Design & SQL Engineer** | Relational DDL, Constraints, Performance Indexes, Audit Trigger `TRG_SHIPMENTS_LOG`, Seed Data |
| **Ebrahim** | **PL/SQL Developer** | Stored Procedure `REGISTER_SHIPMENT`, Discontinued Item Validation, Exception Handling Suite |
| **Rovan** | **Functions & Views Developer** | Analytical Functions (Avg Cost, Supplier Spend, Top Item with Tie-breaker), Relational Views |
| **Febronia** | **QA & Reporting Lead** | Explicit Cursor Inventory Report (`DBMS_OUTPUT`), Analytical Joins, Automated Test Matrix |

---

## 🏗️ Repository Architecture

```text
warehouse-inventory-system/
├── .gitignore
├── .github/                        # PR template and repository code owners
├── CONTRIBUTING.md                 # Branching rules, PR review process, and team workflow
├── README.md                       # Comprehensive project documentation
├── run_all.sql                     # Master deployment script (Automated Pipeline)
├── docs/                           # Documentation & Specifications
│   ├── specs/                      # Academic specifications and Section lab manuals
│   ├── ERD.png                     # Entity Relationship Diagram (DB-03)
│   ├── DATABASE_DESIGN.md          # Canonical data dictionary & table contracts
│   ├── Final_Project_Report.md     # Complete academic report covering Parts (a)-(k)
│   ├── DEFENSE_GUIDE.md            # Live 5-minute demo script & professor Q&A prep
│   ├── reports/                    # Sprint logs, testing matrices, and bug-fix audit
│   └── screenshots/                # Visual verification evidence (Parts a-k)
├── sql/                            # Modular SQL & PL/SQL Source Scripts
│   ├── 01_security/                # User creation, direct grants, and quota configuration
│   ├── 02_schema/                  # Tables, sequences, indexes, and audit trigger
│   ├── 03_data/                    # Seed reference items, suppliers, and historical shipments
│   ├── 04_functions/               # Analytical functions (Part d)
│   ├── 05_procedures/              # Stored procedure REGISTER_SHIPMENT (Part e)
│   ├── 06_views/                   # Detailed and summary relational views (Part h)
│   ├── 07_reporting/               # Explicit cursor FOR LOOP reporting block (Part f)
│   ├── 08_concurrency/             # Row-level blocking and ORA-00060 deadlock simulation (Parts i, j)
│   ├── 09_admin_audit/             # ALTER USER, session profiling, and dictionary queries (Part c)
│   └── 10_tests/                   # Automated functional and exception verification test suite
├── scripts/                        # Utility shell and automation scripts
└── logs/                           # Spooled deployment execution logs
```

---

## 🚀 Quick Start & Deployment Guide

### Prerequisites
- **Verified Oracle environment:** Oracle AI Database 26ai Free, release 23.26.4.0.0, with SQL*Plus 23.26.4.0.0 on `FREEPDB1`.
- **Other intended targets:** 23ai Free, 21c XE, or 19c Enterprise Edition; these were not used for the recorded verification run.
- **Pluggable Database:** Connected to `FREEPDB1` (or `XEPDB1`).
- **Client Tools:** SQL*Plus, SQL Developer, DBeaver, or VS Code Oracle Developer Tools.

### One-Click Automated Deployment
1. Open your terminal or SQL*Plus connected to your Pluggable Database as `SYSDBA` (the pipeline automatically switches sessions across `SYSDBA` ➔ `MANAGER_USER` ➔ `USER1` ➔ `USER2` ➔ `USER1` per General Rules §2):
   ```sql
   CONN sys/<password>@localhost:1521/FREEPDB1 AS SYSDBA
   ```
2. Run the master pipeline script:
   ```sql
   @run_all.sql
   ```
3. Check the execution log:
   - Output log is automatically generated at `logs/run_all_execution.log`.

---

## 🔒 Branch Protection & Workflow Rules

- **`main`:** Release branch. A release PR comes from `develop`; only Mostafa (`mostafaelsonny`) may merge it.
- **`develop`:** Integration branch. Each task owner works on their assigned feature branch and opens a PR to `develop`. Mostafa reviews and merges every PR.
- **Feature branches:** Use the canonical owner-to-branch map in [CONTRIBUTING.md](CONTRIBUTING.md).
- **GitHub settings:** The branch rules must be enabled in repository settings. See [Branch protection setup](docs/branch-protection.md) for the required controls and current verification status.

Do not assume that `main` or `develop` is protected until GitHub reports the rules as active. For Git commands and the PR checklist, see [CONTRIBUTING.md](CONTRIBUTING.md).

---

## 📊 Sprint Board
Track sprint progress, tasks, checklists, and daily deadlines on Trello:
👉 **[Warehouse Inventory System — Trello Sprint Board](https://trello.com/b/gDM77eYl/db-warehouse-inventory-system-7-day-sprint)**
