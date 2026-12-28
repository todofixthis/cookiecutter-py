---
status: Archived
date: 2026-12-28
archived-because: A comment in template/.gitignore and in this repository's .gitignore where the `.venv` entry would go, and one above venv_redirect in template/pyproject.toml.jinja, each name this decision and together forbid the other options, met while any of the three files is being edited.
scope: [.gitignore, template/.gitignore, template/pyproject.toml.jinja]
revisit-when: tox renames or removes venv_redirect, or stops honouring false; a generated project needs a .venv redirect file committed on purpose.
summary: Generated projects set venv_redirect = false under [tool.tox] so tox writes no PEP 832 .venv redirect file, and neither their .gitignore nor this repository's has a .venv entry, so a redirect file from any source shows in git status and its writer is found and switched off rather than the file ignored.
---

# 031: Stop tox Writing a .venv Redirect File, and Leave the File Unignored

## Context

After a `tox` run, a generated project can hold an untracked `.venv` file in its root,
containing a path such as `.tox/py314`. tox writes it: it is a [PEP 832][] redirect file,
which a tool writes to tell other tools which virtual environment is the project's default.
tox's [`venv_redirect`][] setting is on by default, and tox labels it provisional. tox
leaves a `.venv` directory alone, so the file appears only in a project without one, such
as a checkout that keeps uv's environment elsewhere through `UV_PROJECT_ENVIRONMENT`.

Other tools act on the file. Measured on 2026-12-28: with a `.venv` file naming another
environment, `uv sync` installs into that environment, silently on uv 0.14.0 and with an
"experimental" warning on uv 0.13.14. `UV_PROJECT_ENVIRONMENT` takes precedence over the
file. So a project that relies on the variable has uv sync its development dependencies
into tox's test environment from any shell that lacks it. Where a host and a container
share the checkout, they share `.tox` too, and the file can name an environment built for
the other platform.

The first fix proposed, in [#109][], was a `.venv` entry in the generated `.gitignore`.
That hides the file from `git status` and leaves every tool still following it.

## Options

### Option 1: Do nothing

tox writes the file, and git reports it as untracked.

**Pros:** No template change. The file is at least visible.
**Cons:** The file returns after every `tox` run, and uv follows it.
**Risks:** Someone commits the file, or ignores it project by project, which is Option 3
without a record.

### Option 2: Switch the redirect off in tox, and leave the file unignored (Accepted)

Set `venv_redirect = false` under `[tool.tox]`, and give `.gitignore` no `.venv` entry.

**Pros:** tox writes no file. A redirect file from any other source shows in `git status`.
**Cons:** A developer who wants an editor to find a tox environment through the file
cannot have that in a generated project. A project that wants to commit a redirect file
it wrote by hand, which PEP 832 allows, gets no help from the comment's advice.
**Risks:** A developer whose global git ignore file ignores `.venv` never sees the file.

### Option 3: Ignore the file, and leave the redirect on

Add `.venv` to `.gitignore` and change nothing in tox.

**Pros:** `git status` is clean, and tox keeps its default.
**Cons:** Every tool that reads the file still acts on it.
**Risks:** uv syncs into a tox environment unnoticed, because nothing shows the file exists.

### Option 4: Switch the redirect off, and ignore the file as a backstop

**Pros:** tox writes no file, and a file from another tool stays out of git.
**Cons:** The backstop hides exactly the case that needs attention: a tool other than tox,
or a tox that no longer honours the setting, writing the file.
**Risks:** As Option 3, for whichever tool writes it.

## Decision

Take Option 2. The harm is other tools following the file, not the file showing in
`git status`, so the fix belongs at the writer. tox's environments are test fixtures, and
no tool should mistake one for the development environment.

Leaving the file unignored is part of the decision, not an omission. An untracked `.venv`
file is the only signal that some tool has started writing one. The response to that
signal is to find the writer and switch it off, never to add the entry.

A `.venv` directory needs no entry either: uv writes a `.gitignore` inside each
environment it creates.

## Consequences

- A comment in each of the two generated files names this ADR. The one in `.gitignore`
  tells the reader to find the tool that wrote the file and switch it off.
- A bake test asserts the setting, and another asserts that git does not ignore a `.venv`
  file. The first checks the configuration, not tox's behaviour.
- If tox renames or removes `venv_redirect`, the file reappears as untracked, and the
  `.gitignore` comment leads to this ADR. The fix is the setting's new name.
- cookiecutter-py's own `.gitignore` drops its `.venv` entry for the same reason, with the
  matching comment in its place, and a test that git does not ignore a `.venv` file
  here. This repository runs no tox, so it needs no setting.
- That entry also kept a `.venv` directory inside `template/` out of a bake of a dirty
  checkout. One that uv creates still stays out, through its own `.gitignore`. One made
  by a tool that writes no `.gitignore` is baked, and shows as untracked first.
- A generated project that already has a `.venv` directory sees no change, because tox
  never wrote the file there.

[#109]: https://github.com/todofixthis/cookiecutter-py/pull/109
[PEP 832]: https://peps.python.org/pep-0832/
[`venv_redirect`]: https://github.com/tox-dev/tox/blob/main/src/tox/config/sets.py
