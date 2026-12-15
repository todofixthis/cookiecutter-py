---
status: Accepted
date: 2026-12-01
scope: [AGENTS.md, infra/]
summary: Provision this template repository's own GitHub settings through the todofixthis Terraform module from a hand-written infra/github/ root, planned by hand and applied by the maintainer, with the hand-made `main` ruleset requiring `release-check` kept outside Terraform beside the module's trunk-main and never imported over it or deleted as an adoption leftover.
revisit-when: The module gains a way to require extra checks on a trunk branch; this repository's main stops requiring release-check; a change to infra/github/, a Renovate module or provider bump included, merges without a plan, other than Renovate's lock-file maintenance; this repository's state is lost, or a second maintainer or machine needs to plan.
---

# 027: Manage This Repository's GitHub Settings with the Module

## Context

[ADR 025][] puts every generated project's GitHub settings under the
[todofixthis Terraform module][module]. This repository's own settings are
still hand-made, and differ from the module's standard. On 2026-12-01 they
were:

- a `default` ruleset on `~DEFAULT_BRANCH` (`develop`): pull requests merged
  by merge commit only, `gate` required but not strict, no thread resolution,
  and no bypass;
- a `main` ruleset requiring `gate` and `release-check`, also not strict,
  which [ADR 018][] needs so that every release is checked, along with
  merge-only pull requests and no deletion or force-push;
- a `tags-release` ruleset blocking tag deletion and force-pushes, but not a
  fast-forward move;
- Dependabot security updates on, and no description.

Nothing detects drift in these, and a change made in the UI leaves no record.
The template's `template/infra/github/` can't serve here, because this
repository isn't generated from itself. The module requires `gate` on both
trunks and nothing else, and has no input for an extra check.

## Options

### Option 1: Do nothing

Keep configuring this repository by hand.

**Pros:** No change to the release process.
**Cons:** The repository that ships the standard doesn't follow it, and its
settings drift unseen.
**Risks:** A setting changed in the UI, or lost, is noticed only when
something breaks.

### Option 2: A hand-written root, keeping the `main` ruleset outside Terraform (Accepted)

`infra/github/` calls the module by tag, as a generated project's does, with
this repository's values inline. The adoption imports the repository,
`default` (as `trunk["develop"]`) and `tags-release`, and the module creates
`trunk-main`. The hand-made `main` ruleset stays as it is. GitHub applies
every ruleset that targets a branch, so `main` requires `gate` from both and
`release-check` from the hand-made one.

**Pros:** `release-check` stays required with no module change.
**Cons:** Two rulesets cover `main`, and only one of them is in Terraform, so
drift in the other goes undetected.
**Risks:** Someone tidying up deletes the hand-made `main` ruleset as a
leftover the adoption missed, and releases stop being checked.

### Option 3: Import the `main` ruleset as the module's `trunk["main"]`

**Pros:** One ruleset on `main`, all of it in Terraform.
**Cons:** The module rewrites it to require `gate` alone.
**Risks:** `release-check` stops being required with no error, which breaks
ADR 018.

### Option 4: Add an extra-checks input to the module

**Pros:** Every rule on `main` is in Terraform.
**Cons:** A module release and a second ruleset shape to test, used by one
repository.
**Risks:** None beyond the cost.

## Decision

Option 2. It brings everything but one ruleset under the standard now, and
it keeps `release-check` without changing the module. Option 3 would drop
that check quietly. Option 4 pays for a module feature with one user.

The ruleset left out is the risk worth managing. It departs from the last
step of the module README's adoption procedure, "delete any ruleset left
over", which is where someone tidying up would look. A comment in `main.tf`
and AGENTS.md's GitHub Settings section both name the ruleset and say it
stays, where anyone editing this repository's settings will read them.

## Consequences

- The adoption's apply changes these settings, as its plan shows. It sets
  the description, turns Dependabot security updates off so that Renovate
  alone opens update PRs, and renames `default` to `trunk-develop`. That
  ruleset then targets `refs/heads/develop`, is strict, requires thread
  resolution, and lets Admin bypass it. The apply also blocks fast-forward
  moves of tags and creates a strict
  `trunk-main`.
- A strict `trunk-main` blocks a release PR while `main` has commits that
  `develop` lacks. That reverses ADR 017's premise that this repository needs
  no back-merge, so [ADR 028][] adds one.
- A strict `trunk-develop` puts every other open PR into `develop` out of
  date each time one merges. Renovate rebases its automerging PRs itself,
  but every other PR, module bumps included, needs updating before it can
  merge.
- After the first apply, check that
  `gh api repos/todofixthis/cookiecutter-py/rules/branches/main` lists both
  rulesets' required checks. Also check that `trunk-develop` keeps
  `require_extra_approval_for_unattributed_changes`, which the provider
  can't manage and the plan didn't show.
- State lives on the maintainer's machine (`infra/github/terraform.tfstate`,
  which is gitignored), as ADR 025 sets for generated projects. CI neither
  plans nor validates this root. The maintainer plans by hand before an
  infra PR merges, and applies from `develop` after it merges.
- Renovate's Terraform manager already matches `infra/github/main.tf`, so
  module bumps open PRs here as they do in the template. Each one needs a
  plan before it merges. Renovate's weekly lock-file maintenance, which
  automerges, needs none, as ADR 025 sets out. The existing rule that
  disables provider majors covers this root too, and its description says
  so.
- `infra/github/imports.tf` exists only for the adoption, and a follow-up PR
  removes it.

[ADR 018]: 018-require-gate-everywhere-and-the-release-check-on-main.md
[ADR 025]: 025-ship-github-settings-as-terraform-planned-by-hand.md
[ADR 028]: 028-tag-releases-from-the-changelog-and-back-merge-by-hand.md
[module]: https://github.com/todofixthis/terraform-github-repository
