# Contributing & Workflow Guidelines

Welcome to the **Warehouse Inventory System** project repository!
To maintain high code quality and prevent conflicting changes, all team members must follow this workflow.

---

## 🌳 Branching Strategy (GitFlow)

The repository follows a strict 3-tier branch model:

1. `main` (Production / Defense Ready):
   - **LOCKED & PROTECTED.**
   - No direct commits or pushes allowed.
   - Only the Team Leader / Project Manager (`mostafaelsonny`) can merge into `main` after milestone reviews and final sign-off.
2. `develop` (Integration Branch):
   - The main staging and integration branch where feature branches are merged.
   - Pull Requests (PRs) targeting `develop` must be reviewed and approved before merging.
3. Feature / Task Branches:
   - Every member must create a dedicated branch branching off `develop` for their assigned tasks:
     - `feature/security-setup` (Assigned: Yousef)
     - `feature/schema-tables` (Assigned: Monzer)
     - `feature/seed-data` (Assigned: Monzer & Yousef)
     - `feature/functions` (Assigned: Rovan)
     - `feature/procedures` (Assigned: Ebrahim)
     - `feature/views` (Assigned: Rovan)
     - `feature/reporting` (Assigned: Febronia)
     - `feature/concurrency-tests` (Assigned: Mostafa & Yousef)
     - `feature/integration-pipeline` (Assigned: Mostafa)

---

## 👥 Team Members & Task Assignments

| Member | Role | Assigned Branch | Primary Responsibility |
| :--- | :--- | :--- | :--- |
| **Mostafa** | Team Lead & Project Manager | `main`, `develop`, `feature/pipeline` | Architecture, `run_all.sql`, Concurrency demos, PR Reviews |
| **Yousef** | Security Engineer & DBA | `feature/security-setup` | PDB user management, direct grants, quotas, `V$SESSION` profiling |
| **Monzer** | Database Design & SQL | `feature/schema-tables` | Relational tables, constraints, indexes, `TRG_SHIPMENTS_LOG` |
| **Ebrahim** | PL/SQL Developer | `feature/procedures` | `REGISTER_SHIPMENT` procedure, business validation, error handling |
| **Rovan** | Functions & Views Developer | `feature/functions`, `feature/views` | Analytical functions (`fn_avg_shipment_cost_by_category`, etc.), Views |
| **Febronia** | QA & Reporting Lead | `feature/reporting`, `feature/testing` | Explicit cursor loop report, analytical queries, test matrix |

---

## 🚀 How to Work on Your Task

### Step 1: Clone and switch to `develop`
```bash
git clone https://github.com/mostafaelsonny/warehouse-inventory-system.git
cd warehouse-inventory-system
git checkout develop
git pull origin develop
```

### Step 2: Create your feature branch
```bash
# Example for Ebrahim:
git checkout -b feature/procedures
```

### Step 3: Implement your code and commit with clean messages
```bash
git status
git add sql/05_procedures/
git commit -m "feat(procedures): implement REGISTER_SHIPMENT with validation and inventory update"
```

### Step 4: Push your branch to GitHub
```bash
git push -u origin feature/procedures
```

### Step 5: Open a Pull Request (PR)
- Open a PR on GitHub comparing your branch (`feature/...`) against `develop`.
- Mention the related Trello Task (e.g. `DB-13`).
- Request a review from the Team Lead.

---

## 📝 Commit Convention
Use semantic prefixes for clear commit history:
- `feat:` New SQL script, procedure, function, or view.
- `fix:` Bug fix or constraint adjustment.
- `docs:` Documentation, screenshots, or README updates.
- `test:` Test scripts, exception validations, or concurrency tests.
- `refactor:` Code cleanup without changing logic.
