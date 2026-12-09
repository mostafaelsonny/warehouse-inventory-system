# GitHub Branch Protection Setup

## Current state

The repository was checked on 2026-12-09. GitHub reported `protected: false` for `main`, `develop`, and all feature branches, and the repository had no rulesets. The local GitHub CLI authentication is invalid, and the connected GitHub integration cannot read or change branch-protection settings. These settings still need to be enabled by a repository administrator.

## Required rules

Create rules for the exact branch names `develop` and `main` in the repository's GitHub settings. Use rulesets when available; classic branch protection is also acceptable.

### `develop`

- Require a pull request before merging.
- Require at least one approving review.
- Require approval from a code owner; `.github/CODEOWNERS` assigns all files to `@mostafaelsonny`.
- Dismiss stale approvals when new commits are pushed.
- Require all review conversations to be resolved.
- Restrict updates/pushes to `mostafaelsonny` so other contributors cannot merge PRs themselves.
- Block force pushes and branch deletion.
- Do not add bypass actors. Apply the rules to administrators as well.

### `main`

- Require a pull request before merging.
- Require at least one approving review and code-owner approval.
- Dismiss stale approvals when new commits are pushed.
- Require all review conversations to be resolved.
- Restrict updates/pushes to `mostafaelsonny`; this makes him the only person who can merge `develop` into `main`.
- Block force pushes and branch deletion.
- Do not add bypass actors. Apply the rules to administrators as well.

For a release PR, a teammate other than Mostafa should open the PR from `develop` to `main`; Mostafa then records the required approval and performs the merge. GitHub does not allow a PR author to approve their own PR.

## Verify after setup

On the repository's **Settings → Rules → Rulesets** (or **Settings → Branches** for classic protection), verify that both rules are active and target the correct branch. Confirm that `mostafaelsonny` is the only permitted updater/merger, that required code-owner approval is enabled, and that no bypass actor is configured. Recheck the API branch list and confirm `protected: true` for `main` and `develop`.

Do not describe the branches as protected until this verification succeeds.
