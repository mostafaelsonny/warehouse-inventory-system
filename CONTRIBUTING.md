# Team Workflow and Contribution Rules

This document is the repository's single source of truth for branch names, task ownership, and pull request flow. Trello tracks task status; the DB plan gives the technical sequence. Every code change follows the GitHub rules below.

## Branch flow

```text
main  <-  develop  <-  feature/<owner-task>
```

- `main` is the accepted delivery branch. Only Mostafa (`mostafaelsonny`) may merge a release PR from `develop` into `main`.
- `develop` is the integration branch. Every feature PR targets `develop`; contributors never push or merge directly to it.
- Each contributor branches from the latest `develop`, commits only their task work, pushes their feature branch, and opens a PR to `develop`.
- Mostafa reviews and merges every PR to `develop`. PR authors cannot approve their own PR. For a PR containing Mostafa's work, another teammate opens the PR so Mostafa can review it.
- For a release, a teammate other than Mostafa opens a PR from `develop` to `main`; Mostafa reviews and merges it. This lets the required code-owner review be recorded without self-approval.
- Do not push directly to `main` or `develop`, force-push shared branches, or merge your own PR.
- Keep PRs focused on one or a small set of linked Trello cards. Put the Trello card IDs in the PR title or body.

## Team ownership and canonical feature branches

These branch names match the starter branches already present in the repository. A task owner owns the code changes; collaborators contribute through their own branch and PR or coordinate edits with the owner.

| Owner | Feature branch | Trello cards / responsibility |
|---|---|---|
| Mostafa (`mostafaelsonny`) | `feature/integration-pipeline` | DB-01, DB-10, DB-18, DB-19, DB-22, DB-23, DB-25; DRI for team cards DB-21 and DB-26 |
| Yousef (`youssefahmed36`) | `feature/security-setup` | DB-02, DB-07, DB-16; security validation and session monitoring; supports DB-11 and DB-22 |
| Monzer (`montherhassan`) | `feature/schema-tables` | DB-03, DB-08, DB-09, DB-11; schema, audit objects, reference data |
| Ebrahim (`elgeneral`) | `feature/procedures` | DB-04, DB-13, DB-17; procedure logic and its exception tests |
| Rovan (`rovanrafaat`) | `feature/functions-views` | DB-05, DB-12, DB-15; analytical functions and views |
| Febronia (`febroniaadel`) | `feature/reporting-tests` | DB-06, DB-14, DB-20, DB-24; reporting, additional query, verification evidence |

### Shared-task boundaries

- **DB-11:** Monzer owns edits to schema and seed-data files. Yousef owns the security setup and coordinates the required `USER2` shipment-entry session. Agree on the handoff before running data-entry steps.
- **DB-22:** Mostafa owns the demo script and leads the scenario; Yousef owns the monitoring query/evidence. Coordinate the session timing before the demo.
- **DB-21:** Mostafa is the accountable coordinator. Each fix is made by the owner of the affected component on that owner's feature branch; this card does not authorize parallel edits to the same file.
- **DB-26:** All six members participate in acceptance. Mostafa coordinates the sign-off and final merge.
- If a task crosses ownership boundaries, agree on the file owner before editing. Avoid having two branches change the same SQL file at the same time.

## Starting and submitting a task

```bash
git fetch origin
git switch develop
git pull --ff-only origin develop
# First checkout on this computer:
git switch --track origin/feature/<your-branch>
# If you already have a local copy of your feature branch, use this instead:
# git switch feature/<your-branch>
# For a new task branch that does not exist on GitHub yet:
# git switch -c feature/<your-branch> develop
# Bring the latest integration changes into a long-lived owner branch before starting the next card:
git fetch origin
git merge origin/develop
# make the task change, then:
git status
git add <task-files>
git commit -m "feat(scope): describe the change"
git push -u origin feature/<your-branch>
```

Open a PR with **base `develop`** and your feature branch as the compare branch. Use the repository PR template, include Trello card IDs, list the files changed, describe how the work was checked, and note any dependencies or handoffs. Request Mostafa's review. Address review comments with new commits on the same feature branch; do not merge until Mostafa approves and merges.

After the PR is merged, update the Trello card and remove the feature branch only after confirming the merge. Start the next task from the latest `develop`.

## GitHub rules that must be enabled

Repository files cannot activate GitHub branch protection by themselves. Configure the `develop` and `main` rules described in [Branch protection setup](docs/branch-protection.md). Do not treat either branch as protected until the GitHub settings show the rules are active.

## Commit messages

- `feat:` new SQL, PL/SQL, or documentation capability.
- `fix:` correction to existing behavior or constraints.
- `docs:` documentation, screenshots, or evidence.
- `test:` tests or verification scripts.
- `refactor:` cleanup without a behavior change.
