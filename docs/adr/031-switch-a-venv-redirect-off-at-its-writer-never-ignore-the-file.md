---
status: Archived
date: 2026-12-28
archived-because: A comment in template/.gitignore and in this repository's .gitignore where the `.venv` entry would go, and one above venv_redirect in template/pyproject.toml.jinja, each name this decision and together forbid the other options, met while any of the three files is being edited.
scope: [.gitignore, template/.gitignore, template/pyproject.toml.jinja]
revisit-when: A generated project or this repository needs a .venv redirect file on purpose, written by a tool or committed by hand; a tool that writes one offers no way to switch it off.
summary: Neither this repository's .gitignore nor a generated project's has a .venv entry, so a PEP 832 .venv redirect file written by any tool shows in git status; the response is to find the tool that wrote it and switch the redirect off in that tool's configuration, never to ignore the file, as venv_redirect = false under [tool.tox] does for tox in generated projects.
---

# 031: Switch a .venv Redirect Off at Its Writer, Never Ignore the File

## Context

[PEP 832][] lets a tool write a `.venv` file in a project's root, holding the path of a
virtual environment, to tell other tools which environment is the project's default. The
PEP calls this a redirect file. Any tool that manages environments may write one, and any
tool that looks for an environment may follow one.

A redirect file is machine-specific state that changes how other tools behave. Measured on
2026-12-28: with a `.venv` file naming another environment, `uv sync` installs into that
environment, silently on uv 0.14.0 and with an "experimental" warning on uv 0.13.14.
`UV_PROJECT_ENVIRONMENT` takes precedence over the file. So a checkout that relies on the
variable has uv sync into whatever the file names from any shell that lacks it. Where a
host and a container share the checkout, the file can name an environment built for the
other platform.

tox was the first writer met. Its [`venv_redirect`][] setting is on by default, and tox
labels it provisional. After a `tox` run, a generated project with no `.venv` directory
held an untracked `.venv` file naming a test environment, such as `.tox/py314`. tox leaves
a `.venv` directory alone, so the file appeared only in a checkout that keeps uv's
environment elsewhere.

The first fix proposed, in [#109][], was a `.venv` entry in the generated `.gitignore`.
That hides the file from `git status` and leaves every tool still following it. The same
question returns with each tool that starts writing the file, so it needs one answer.

## Options

### Option 1: Do nothing

Set no rule. Each redirect file is dealt with as it appears, by whoever meets it.

**Pros:** No change. Where `.gitignore` has no `.venv` entry, the file is at least visible.
**Cons:** Until someone acts, the file returns with each run of its writer, and other
tools follow it.
**Risks:** The quickest way to clear `git status` is an ignore entry, which is Option 3
without a record. cookiecutter-py's own `.gitignore` already had one.

### Option 2: Leave `.venv` unignored, and switch each writer off at its source (Accepted)

Give `.gitignore` no `.venv` entry, in a generated project and in this repository. When a
redirect file appears, find the tool that wrote it and switch the redirect off in that
tool's configuration. Where the template configures the tool, the template carries the
setting.

**Pros:** No tool is redirected. A new writer shows in `git status` the first time it runs.
**Cons:** A developer who wants an editor to find an environment through a redirect file
cannot have that. Each new writer costs an investigation and a configuration change.
**Risks:** A developer whose global git ignore file ignores `.venv` never sees the file. A
tool may offer no setting to switch its redirect off.

### Option 3: Ignore the file, and leave writers on

Add `.venv` to `.gitignore` and change no tool's configuration.

**Pros:** `git status` is clean, and every tool keeps its default.
**Cons:** Every tool that reads the file still acts on it.
**Risks:** A tool installs into the wrong environment unnoticed, because nothing shows
that the file exists.

### Option 4: Switch known writers off, and ignore the file as a backstop

Switch the redirect off in each tool known to write the file, and add `.venv` to
`.gitignore` as well.

**Pros:** Known writers write no file, and a file from an unknown one stays out of git.
**Cons:** The backstop hides exactly the case that needs attention: a tool not yet known to
write the file, or a known one that no longer honours its setting.
**Risks:** As Option 3, for whichever tool writes it.

## Decision

Take Option 2. The harm is other tools following the file, not the file showing in
`git status`, so the fix belongs at the writer.

Leaving the file unignored is part of the decision, not an omission. An untracked `.venv`
file is the only signal that some tool has started writing one. The response to that
signal is to find the writer and switch it off, never to add the entry.

The rule covers this repository as well as generated projects. Neither should carry an
ignore entry that hides a machine-specific pointer other tools act on.

A `.venv` directory needs no entry either: uv writes a `.gitignore` inside each
environment it creates.

## Consequences

- tox is the first writer switched off: generated projects set `venv_redirect = false`
  under `[tool.tox]`. tox's environments are test fixtures, and no tool should mistake one
  for the development environment. This repository runs no tox, so it needs no setting.
- A comment in each `.gitignore`, where the entry would go, names this ADR and tells the
  reader to find the tool that wrote the file and switch its redirect off, or to reopen
  this ADR where the tool has no such setting. A comment above `venv_redirect` names it
  too.
- A bake test asserts the tox setting, and checks the configuration, not tox's behaviour.
  Two more tests assert that git does not ignore a `.venv` file, in a generated project
  and in this repository.
- If tox renames or removes `venv_redirect`, the file reappears as untracked, and the
  `.gitignore` comment leads to this ADR. The fix is the setting's new name.
- The next tool found writing the file is handled the same way, with its setting added
  where that tool is configured, and needs no new ADR.
- This repository's `.venv` entry also kept a `.venv` directory inside `template/` out of
  a bake of a dirty checkout. One that uv creates still stays out, through its own
  `.gitignore`. One made by a tool that writes no `.gitignore` is baked, and shows as
  untracked first.
- A generated project that already has a `.venv` directory sees no change, because tox
  never wrote the file there.

[#109]: https://github.com/todofixthis/cookiecutter-py/pull/109
[PEP 832]: https://peps.python.org/pep-0832/
[`venv_redirect`]: https://github.com/tox-dev/tox/blob/main/src/tox/config/sets.py
