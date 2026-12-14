---
status: Accepted
date: 2026-12-12
scope: [copier.yml, renovate.json, template/pyproject.toml.jinja, template/renovate.json]
summary: Renovate offers every update only once its release is three days old, through a catch-all package rule with `minimumReleaseAgeBehaviour` set to `timestamp-optional`, exempting the update types Renovate's own presets exempt and releases from todofixthis repos; the exemption matches on both package name (`https://github.com/todofixthis/**`, `phx-*` or `todofixthis/**`) and source URL (`https://github.com/todofixthis/**`), never on source URL alone, and only on the datasources it lists; uv's `exclude-newer` still holds a phx-* release for three days unless a project exempts it; the exemption must stay after every rule that sets `minimumReleaseAge`; and Renovate rebases its PRs whenever they fall behind the base branch (`rebaseWhen` set explicitly, not left at `auto`).
revisit-when: Renovate changes how `timestamp-optional` treats an update with no release date; Renovate's github-tags datasource starts dating a tag by when it was pushed; a held update a project needed sooner turns up in a weekly dependency review; a third-party phx-* package enters a project's dependencies; a project depends on a todofixthis release from a datasource the exemption doesn't list; phx-* packages move to PyPI Trusted Publishing, or Renovate can match on a release's provenance; uv changes how `exclude-newer` treats a package Renovate updates; Renovate changes where a datasource takes a package's source URL from.
---

# 030: Delay Every Renovate Update Three Days Except todofixthis Releases

## Context

[ADR 029][] delays every Renovate update for three days, so that a hijacked release is
usually caught before it reaches a project. It exempts only releases of the maintainer's
cookiecutter-* templates. The maintainer's other releases wait like anyone else's: the
phx-claude-siat pin, the todofixthis Terraform module, and the phx-* packages on PyPI. A
project that depends on another todofixthis project, such as paddock on phx-filters and
phx-class-registry, waits three days for each of its releases. The maintainer wants every
release from a todofixthis repo exempt, whatever the ecosystem.

Renovate can match a package rule on the package's name (`matchPackageNames`) or on its source
URL (`matchSourceUrls`). Where the source URL comes from depends on the datasource.
`git-refs`, `git-tags`, `github-digest`, `github-releases` and `github-tags` derive it from the package
name, such as `todofixthis/phx-claude-siat` or the template's git URL. A registry takes it from
metadata the publisher uploads with each release: `project_urls` on PyPI, the `repository`
field on npm, and image labels for Docker. phx-* packages are uploaded to PyPI with an API
token ([ADR 005][]), not from GitHub, so their source URL is whatever the uploader wrote.

## Options

### Option 1: Do nothing

**Pros:** No change.
**Cons:** Every todofixthis release but a template's waits three days in every project that
depends on it.
**Risks:** A fix in one todofixthis project reaches the projects built on it a week or more
late, once the weekly review is counted.

### Option 2: Match both the package name and the source URL (Accepted)

The first package rule matches every package and sets `minimumReleaseAge` to three days and
`minimumReleaseAgeBehaviour` to `timestamp-optional`. A second sets it back to null for the
update types Renovate's presets exempt (`bump`, `lockFileMaintenance`, `lockfileUpdate`, `pin`,
`replacement`, `rollback`). A third sets it to null where the package name matches
`https://github.com/todofixthis/**`, `phx-*` or `todofixthis/**`, the source URL matches
`https://github.com/todofixthis/**`, and the datasource is `git-refs`, `git-tags`,
`github-digest`, `github-releases`, `github-tags` or `pypi`.

**Pros:** A new phx-* package or todofixthis repo is exempt in Renovate's config with no edit.
**Cons:** A todofixthis release under any other name or on any other datasource, such as a
scoped npm package or a Docker Hub image, is still delayed.
**Risks:** A third-party package named phx-*, whose release names a todofixthis repo as its
source, skips the delay.

### Option 3: Match the source URL alone

One rule sets `minimumReleaseAge` to null where the source URL matches
`https://github.com/todofixthis/**`.

**Pros:** Exempts a todofixthis release on any datasource, whatever its name.
**Risks:** Whoever hijacks any registry package can name a todofixthis repo in the hijacked
release's metadata, and so skip the delay that exists to stop them.

### Option 4: List each todofixthis package by name

One rule sets `minimumReleaseAge` to null for a list naming each todofixthis package.

**Cons:** Every new todofixthis package means an edit to every project's config, and a
template release.
**Risks:** The list drifts from the packages published, and a missed one is delayed without
anyone noticing.

## Decision

Option 2. Only a todofixthis account can publish under the names that `git-refs`,
`git-tags`, `github-digest`, `github-releases` and `github-tags` match, so for those datasources the source
URL check costs nothing. On a registry, the name patterns stop the spoof Option 3 allows: a
hijacked release of a package outside the patterns is delayed whatever its metadata says.
Every todofixthis package on PyPI that a project depends on is named phx-*, as this template's
`pypi_project_name` default in `copier.yml` is, so the patterns also cover the next project it
generates. The rule lists the datasources it trusts rather than excluding the risky ones, so it
fails closed: `todofixthis/**` would also match a Docker Hub or Packagist name, whose source URL
the publisher sets and whose namespace todofixthis may not own. The rule must come after
every rule that sets `minimumReleaseAge`, or a later one puts the delay back.

The catch-all rule stays, rather than a rule listing datasources, for ADR 029's reason: it
delays a datasource a project adopts later with no edit. `timestamp-optional` keeps template
updates, which carry every other fix, from stalling if the exemption ever misses one:
`git-tags` reports no release date. Three days, not seven, so one delay holds everywhere:
Renovate's own presets and uv's `exclude-newer` both use three. The weekly dependency review
adds up to a week before a merge, so a release is usually three to ten days old when it lands.

Security updates are unaffected: Renovate raises vulnerability fixes without
`minimumReleaseAge`. A PyPI fix younger than three days still fails to lock under uv's
`exclude-newer` until the package is exempted, as [ADR 013][] describes.

`rebaseWhen` is `behind-base-branch`, set explicitly, so that Renovate rebases a PR that has
fallen behind without relying on detecting the ruleset. `auto` rebases only where Renovate
detects a ruleset or branch protection requiring up-to-date branches. The todofixthis
Terraform module sets that on `develop` and `main`, but why `auto` doesn't act on it is
unconfirmed.

## Consequences

- A template release, the phx-claude-siat pin or a Terraform module release is offered as soon
  as Renovate sees it.
- A phx-* release gains little in a generated project until the project exempts that package
  with `exclude-newer-package`, since uv's `exclude-newer` still holds it for three days.
  Renovate raises no PR for a release inside the project's existing range, and lock file
  maintenance, which picks it up, is held by uv. A release outside the range gets a PR at once,
  whose lock file update fails until the release is three days old and the PR is rebased.
- A hijacked todofixthis release reaches every project that depends on it without the delay.
  The defence there is the maintainer's GitHub account and, for phx-* packages, the PyPI API
  token, plus the weekly review.
- Every other update appears three days after its release, listed under Pending Status Checks
  on the Dependency Dashboard until then.
- An update with no release date, such as a GHCR image, is offered at once
  with a Dependency Dashboard warning; the weekly review checks its age by hand.
- `github-tags` dates a release by its commit date, which whoever makes the commit sets, so an
  attacker who moves a tag onto a backdated commit passes the delay. Pinning actions to digests
  ([ADR 003][]) stays the main defence there; `github-releases` dates by GitHub's publish time.
- Each merge into the base branch rebases every open Renovate PR on Renovate's next run, so CI
  runs again on each.
- Renovate doesn't rebase a branch someone else has pushed to, such as a fix commit on a failing
  update; that PR still needs the rebase box ticked, or a manual rebase.
- Repos that don't take this template copy the first three rules and `rebaseWhen`, citing this
  ADR.

[ADR 003]: 003-manage-updates-with-renovate.md
[ADR 005]: 005-dynamic-versioning-and-keyring-publish-auth.md
[ADR 013]: 013-refresh-lock-files-with-renovate-not-direct-pins.md
[ADR 029]: 029-delay-every-renovate-update-three-days-except-template-releases.md
