# GitHub Branch Protection Setup

## Current verified state (2026-12-09)

Verified against `https://api.github.com/repos/mostafaelsonny/warehouse-inventory-system/branches` and `/rules/branches/{branch}`:

- **Default branch:** `develop` (new PRs target `develop` by default, not `main`).
- **`develop`:** `protected: True` via active repository ruleset `protect-develop` (ID `29123403`).
- **`main`:** `protected: True` via active repository ruleset `protect-main` (ID `29123568`).
- **Feature branches (`feature/*`):** `protected: False` (team members work only on their assigned branch per [CONTRIBUTING.md](../CONTRIBUTING.md)).

## Active controls on `develop` and `main`

Both active rulesets enforce the following rules:

- **Restrict deletions** (`deletion`): Prevents deleting `develop` or `main`.
- **Block force pushes** (`non_fast_forward`): Prevents history rewrites / force pushes.
- **Require a pull request before merging** (`pull_request`): Direct pushes without a PR are blocked for collaborators.
  - `required_approving_review_count`: `1`
  - `require_code_owner_review`: `true` (`.github/CODEOWNERS` assigns `* @mostafaelsonny`)
  - `dismiss_stale_reviews_on_push`: `true`
  - `required_review_thread_resolution`: `true`
  - `require_extra_approval_for_unattributed_changes`: `true`
  - `allowed_merge_methods`: `merge`, `squash`, `rebase`

## Important notes for personal repository enforcement

1. **Guaranteed Lead Review before any merge:** Because `.github/CODEOWNERS` sets `* @mostafaelsonny` and `require_code_owner_review` is `true`, **no Pull Request into `develop` or `main` can be merged without Mostafa's explicit approval**, even if another collaborator approves it.
2. **Who clicks Merge:** On personal GitHub accounts (outside a GitHub Organization), per-user `Restrict who can push/merge` lists are organization-only, and enabling ruleset `Restrict updates` without a bypass list blocks PR merges altogether (while adding an admin bypass list would let admins bypass PR review). Therefore, as the operational rule:
   - Mostafa approves and immediately merges PRs to `develop` (and release PRs to `main`), or removes Write access once a teammate's tasks are complete.
   - Collaborators open PRs to `develop` and wait for Mostafa to review, approve, and merge.
3. **Self-approval constraint (for Mostafa's own branch / release PRs):** GitHub does not allow a PR author to approve their own PR. For PRs containing Mostafa's work (`feature/integration-pipeline -> develop`, or release `develop -> main`), another teammate opens the PR so Mostafa can record the required Code Owner review and merge it.
4. **Feature branch isolation:** Each contributor must commit only to their assigned `feature/*` branch listed in [CONTRIBUTING.md](../CONTRIBUTING.md). Mostafa verifies branch and file ownership before approving any PR into `develop`.
