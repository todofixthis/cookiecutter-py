---
status: Superseded
date: 2026-12-11
scope: [renovate.json, template/renovate.json]
summary: Renovate offers every update only once its release is three days old, through a catch-all package rule with `minimumReleaseAgeBehaviour` set to `timestamp-optional`, exempting the update types Renovate's own presets exempt and releases of todofixthis's cookiecutter-* templates, not a rule listing datasources; and rebases its PRs whenever they fall behind the base branch (`rebaseWhen` set explicitly, not left at `auto`).
revisit-when: Renovate changes how `timestamp-optional` treats an update with no release date; Renovate's github-tags datasource starts dating a tag by when it was pushed; a held update a project needed sooner turns up in a weekly dependency review.
superseded-by: 30
---

# 029: Delay Every Renovate Update Three Days Except Template Releases

## Context

ADR 013 holds back npm and PyPI updates for three days, through Renovate's
`security:minimumReleaseAgeNpm` and `security:minimumReleaseAgePypi` presets and uv's
`exclude-newer`, so a compromised release is usually caught before it reaches a project.
Everything else Renovate updates is offered as soon as it is published: GitHub Actions, tools
pinned to a GitHub release, Docker images, the Terraform provider and module, and the phx-adr
pin. A hijacked action or release binary runs in CI with the repository's token, so these
carry the same risk. The maintainer wants the three-day delay on every update, except releases
of his own cookiecutter-* templates.

Renovate holds an update while its release is younger than `minimumReleaseAge`. Under the
default `minimumReleaseAgeBehaviour`, `timestamp-required`, it holds one whose datasource
reports no release date for good. copier's template updates use `git-tags`, which reports
none, as do `python-version` and Docker images on GHCR.

Separately, the maintainer has been ticking Renovate's rebase box on PRs that fell behind
`develop`. `rebaseWhen` defaults to `auto`, which rebases a branch that falls behind only where
Renovate detects a ruleset or branch protection requiring up-to-date branches. The todofixthis
Terraform module sets that on `develop` and `main`; why `auto` doesn't act on it here is
unconfirmed.

## Options

### Option 1: Do nothing

**Pros:** No change.
**Cons:** A hijacked action or release binary is offered at once, and only the weekly review
stands between it and a merge.
**Risks:** A compromised release lands through an automerging or hastily merged PR.

### Option 2: A catch-all rule with `timestamp-optional` (Accepted)

The first package rule matches every package and sets `minimumReleaseAge` to three days and
`minimumReleaseAgeBehaviour` to `timestamp-optional`. A second sets it back to null for the
update types Renovate's presets exempt (`bump`, `lockFileMaintenance`, `lockfileUpdate`, `pin`,
`replacement`, `rollback`). The template's config adds a third, setting it to null for packages
matching `todofixthis/cookiecutter-`.

**Pros:** A datasource a project adopts later is delayed with no change here. An update with no
release date is still offered, with a Dependency Dashboard warning, so nothing stalls unseen.
**Cons:** An update with no release date passes without the delay.
**Risks:** A rule added later that sets `minimumReleaseAge` overrides the catch-all for its
packages.

### Option 3: One rule listing the datasources that report release dates

A rule matching `github-digest`, `github-releases`, `github-tags` and `terraform-provider` sets
`minimumReleaseAge` to three days.

**Pros:** Touches only datasources that can be delayed.
**Cons:** Leaves Docker Hub images and other dated datasources undelayed unless listed, and a
datasource a project adopts later goes undelayed until someone adds it.
**Risks:** The list drifts from the datasources in use.

## Decision

Option 2: it delays everything that can be delayed, which is what the maintainer asked for.
`timestamp-optional` keeps template updates, which carry every other fix, from stalling if the
exemption ever misses one. The exemption itself is still worth having: template releases are
the maintainer's own, and it keeps their PRs free of the dashboard warning.

Three days, not seven, so one delay holds everywhere: Renovate's own presets and uv's
`exclude-newer` both use three. The weekly dependency review adds up to a week before a
merge, so a release is usually three to ten days old when it lands.

Security updates are unaffected: Renovate raises vulnerability fixes without
`minimumReleaseAge`. A PyPI fix younger than three days still fails to lock under uv's
`exclude-newer` until the package is exempted, as ADR 013 describes.

`rebaseWhen` is `behind-base-branch`, set explicitly, so Renovate rebases a PR that has fallen
behind without relying on detecting the ruleset.

## Consequences

- Every update but a template release appears three days after its release, listed under
  Pending Status Checks on the Dependency Dashboard until then. That includes todofixthis's own
  phx-claude-siat and Terraform module releases.
- An update with no release date, such as a GHCR image or a Python version, is offered at once
  with a Dependency Dashboard warning; the weekly review checks its age by hand.
- `github-tags` dates a release by its commit date, which whoever makes the commit sets, so an
  attacker who moves a tag onto a backdated commit passes the delay. Pinning actions to digests
  (ADR 003) stays the main defence there; `github-releases` dates by GitHub's publish time.
- Each merge into the base branch rebases every open Renovate PR on Renovate's next run, so CI
  runs again on each.
- Renovate doesn't rebase a branch someone else has pushed to, such as a fix commit on a failing
  update; that PR still needs the rebase box ticked, or a manual rebase.
- Repos that don't take this template copy the first two rules and `rebaseWhen`, citing this
  ADR.
