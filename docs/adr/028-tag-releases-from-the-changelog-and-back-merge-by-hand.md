---
status: Accepted
date: 2026-12-01
scope: [.github/workflows/, AGENTS.md, CHANGELOG.md, pyproject.toml, scripts/release_notes.py, test/test_release_notes.py]
summary: Never tag by hand; every push to `main` is a release, which a workflow with no `concurrency` group tags with the top CHANGELOG.md entry's bare-semver version as an unsigned annotated tag made with its own token, failing if that version already tags another commit, and publishes a matching GitHub Release; after each release `main` is back-merged into `develop` by a push through the Admin bypass, which an agent makes only where the result's tree equals `origin/develop`'s, never through the workflow, a stored token, a pull request, or updating the release PR's branch; the `release-check` job on PRs into `main` stays outside `gate` and is required on `main` alone (ADR 018); `## ` headings in CHANGELOG.md are release entries only, and the version is not read from the release PR or a manual dispatch.
revisit-when: Something that consumes this template starts verifying tag signatures; protecting tags needs a ruleset the workflow's token can't satisfy; a change needs to reach `main` other than by merging `develop`; a release needs to commit to `main` a file change `develop` lacks; a workflow needs to run when a release tag or GitHub Release is created; the todofixthis module can give a GitHub App a bypass on `develop`; the module's `trunk-main` stops requiring branches to be up to date; this repository gains a second maintainer; a release PR is found blocked by a missed back-merge more than once.
---

# 028: Tag Releases from the Changelog and Back-Merge by Hand

## Context

[ADR 017][] tags each release in CI from the top `CHANGELOG.md` entry, and
its reasoning for that stands. It chose the workflow's own `GITHUB_TOKEN`
over a GitHub App on one premise: this repository has no back-merge, so
nothing needs to bypass `develop`'s ruleset.

[ADR 027][] puts this repository's rulesets under the todofixthis module,
whose `trunk-main` is strict. A PR into `main` then can't merge while `main`
holds commits its head lacks. Every release adds a merge commit to `main`
that `develop` never receives, so after the first release under that
ruleset, the next release PR is blocked. On 2026-12-01, `main` held 14 such
commits, and `develop` was 12 commits ahead of `main`.

The module's `trunk-develop` lets Admin bypass it and nobody else. Any merge
into `develop` between a release and its back-merge stops `develop` from
fast-forwarding to `main`, so the back-merge is then a merge commit. While
`main` only ever receives merges of `develop`, that merge commit's tree
equals `develop`'s: it records history and changes no file.

## Options

### Option 1: Do nothing

Keep ADR 017 as it stands, with no back-merge.

**Pros:** No release step added.
**Cons:** None until the next release.
**Risks:** That release PR is blocked as out of date, and the only way to
update its head is a push to `develop` that needs the bypass anyway.

### Option 2: Back-merge by hand through the Admin bypass (Accepted)

Once the Release workflow has tagged, `origin/main` is merged into
`origin/develop` locally and pushed to `develop` through the Admin bypass: a
fast-forward where `develop` hasn't moved, otherwise a merge commit. An agent
pushes it only after `git diff --quiet origin/develop HEAD` confirms the tree
is unchanged, and hands it to the maintainer otherwise.

**Pros:** No new credential, and the workflow is unchanged.
**Cons:** A manual step for each release, which only an Admin can push.
**Risks:** A forgotten back-merge surfaces only when the next release PR is
blocked, when it can still be done.

### Option 3: The Release workflow back-merges as a GitHub App

As phx-claude-siat does, a release App makes the back-merge in the workflow.

**Pros:** No manual step.
**Cons:** An App key to store and rotate.
**Risks:** The module can't put an App in `trunk-develop`'s bypass list, so
today the push would be refused.

### Option 4: The Release workflow back-merges with the maintainer's token

A personal access token with Admin rights, stored as an Actions secret,
satisfies the bypass.

**Pros:** No manual step, and no module change.
**Cons:** A long-lived credential that can change any setting of the
repository, readable by any workflow change that reaches `main`.
**Risks:** A leaked token gives full control of the repository.

### Option 5: Back-merge through a pull request from `main` into `develop`

**Pros:** No bypass at all.
**Cons:** `trunk-develop` is strict too, so the PR is blocked whenever
`develop` has moved. Updating its head means pushing to `main`, which is a
release.
**Risks:** None beyond not working in the usual case.

## Decision

Option 2. It costs one push per release and adds no credential. Option 3 is
the better end state, and its trigger is in `revisit-when`. Option 4 trades
that push for an admin credential in CI. Option 5 fails in exactly the case
that needs it.

The tree check is what lets an agent push through the bypass: it proves the
push brings nothing into `develop` that hasn't merged through a PR. Where
the tree differs, something reached `main` without passing through
`develop`, and the maintainer needs to see it. Updating the release PR's
branch from GitHub makes the same merge commit without that check, so it's
ruled out.

Everything else in ADR 017 carries over unchanged, and ADR 017 keeps the
reasoning.

## Consequences

- AGENTS.md's Releases section gains the back-merge as its last step.
- The releases so far need one back-merge, a merge commit covering all 14
  commits, before the first release PR under ADR 027 can merge. Its tree
  equals `develop`'s (checked 2026-12-01).
- `gate` doesn't check a back-merge before it lands, but `ci.yml` runs on
  every push, so it checks the commit afterwards.
- Only an Admin can complete a release cycle. Today that's the sole
  maintainer.
- The module's `tags-release` ruleset also blocks a fast-forward move of a
  tag. Like the ruleset ADR 017 described, it doesn't restrict creating
  tags, so the workflow's token still tags.
- The rest of ADR 017's consequences stand, including that no backport
  release is possible.

[ADR 017]: 017-tag-releases-from-the-changelog-in-ci.md
[ADR 027]: 027-manage-this-repository-s-github-settings-with-the-module.md
