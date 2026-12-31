# Workstation Manager

Selects applications for a profile (`profiles/<name>.yaml`) from the catalog in `applications/`.

- `src/workstation_manager/core` – catalog, profiles and dependency logic; no web dependencies, reusable from a CLI
- `src/workstation_manager/server` – FastAPI JSON API, also serves the built UI
- `ui` – React + TypeScript + Tailwind single-page app

## Run

```sh
ws serve             # opens the browser; --no-open to not, --report [RUN] to open on a run report
```

The built UI is committed in `ui/dist`, so serving needs no Node. Serves on <http://127.0.0.1:8765>. The repository root is discovered from the current directory; override with `--root`.

## Develop

```sh
uv run workstation-manager serve   # API on :8765 (dev group includes the server extra)
pnpm --dir ui dev                  # UI with hot reload, proxies /api to :8765
uv run pytest
```

After UI changes, run `pnpm --dir ui build` and commit `ui/dist` with the source; builds are deterministic,
so `dist` only changes when the source does.

## Catalog

A folder under `applications/` is an application when its `README.md` frontmatter has `stereotype: application`;
its subfolders aren't searched further. Any other folder (with or without a plain `README.md`) is just for
organising and is searched for more applications. Folders never affect what the UI shows; ids must be unique.
Applications that mustn't be public go in `sensitive/applications/` (the private submodule), searched the same way
when it exists; profiles refer to them by id like any other.

Each application needs `id`, `name` and `kind`. `kind` is a free-text title (`CLI Tool`, `Desktop App`, …);
the list of kinds is whatever the applications declare.

Optional flags (default `false`): `fundamental` (always installed), `deprecated` (badge), `trial` (badge) and
`archived`: kept for reference, hidden from searches unless the query has `is:archived` or the profile would install it.
`deprecated` and `archived` can be switched in the UI's application panel, which edits just that frontmatter line.

`applications/settings.yaml` holds catalog-wide settings. `searches` are saved searches shown in the sidebar,
after the built-in `Fundamentals`, `Deprecated`, `Trial` and `Archived`:

```yaml
searches:
  - name: Rust
    query: "#rust"
```

## Search

Each word must match: exact/prefix matches on id and name rank first, then tags and description words,
then fzf-style subsequences (`slvsrch` → `ag-silver-searcher`) and typos (`pyhton`).
`#rust` or `tag:rust` filters by tag, `kind:cli` by kind, `is:fundamental`, `is:deprecated`, `is:archived`, `is:trial` by flag,
and `is:uninstall` by the profile's uninstall list.

## Profiles

Only explicit selections are written, as `$ref` entries pointing at an application `id`.
Applications with `fundamental: true` in their frontmatter are always installed and never written to profiles.
Dependencies declared in an application's frontmatter are resolved at runtime and shown as "required by" in the UI.
Saving keeps comments, blank lines, inline (non-`$ref`) entries and refs to unknown ids untouched.

### Uninstall

A profile's `uninstall:` list (`$ref` entries, like `applications:`) holds applications every update uninstalls.
It's in the repository, so every machine on the profile uninstalls them, and entries stay until cleared:

- Marking (`ws uninstall ID`, or the app panel's Uninstall button) deselects the application. Fundamentals, and
  anything a still installed application depends on, can't be marked; their dependencies are left alone.
- Selecting takes it, and every dependency it pulls in, off the list. `ws keep ID` (or the button again) takes it
  off without selecting it.
- In the UI, marking and unmarking are unsaved changes like ticking cards: Save writes both lists, Discard undoes.
- Once uninstalled, clear it: from the run report (per application or all), `ws uninstall --clear` (those whose
  last uninstall succeeded), or the prompt after `ws update`.

### Options

An application can offer options, declared in its frontmatter with a label each (ids are lowercase letters,
digits and `-`):

```yaml
options:
  server: "Start the server (brew services)"
```

They're off unless the profile switches them on, under `options:` by application id:

```yaml
options:
  postgresql-18: [server]
```

Its steps (install and uninstall) get them as `APP_OPTIONS`, space-separated and empty when none are on, and act
on them themselves: `case " $APP_OPTIONS " in *" server "*) ... ;; esac`. Nothing happens when one is switched
off unless a step does it. An option the application doesn't declare is an error. Deselecting or marking for
uninstall keeps the options (uninstall steps get them too); clearing the application from the uninstall list
forgets them, `ws keep` doesn't. `ws option ID` lists them, `ws option ID OPT...` (`--off`) switches them,
and the app panel has a checkbox each, saved like the selection. Plans, the run report and `run.json` show
the options each application ran with.

## Update (executor)

`bin/ws` runs the manager from anywhere (symlink it into `~/.local/bin`). The profile comes from `--profile`,
`$WORKSTATION` or `~/.workstation-setup-config`.

```sh
ws plan                      # what update would run
ws update                    # brew update, uninstalls, brew upgrade, every application's steps, brew autoremove + cleanup
ws update git '#rust'        # only these (ids, #tag, kind:<kind>, is:<flag>) and their dependencies;
                             # matching ones marked for uninstall are uninstalled
ws update --no-brew          # skip brew (apt on Ubuntu), including Brewfile and Aptfile steps
ws update --brew-only        # only brew update, upgrade and cleanup
ws update fd --force         # also applications the profile doesn't install
ws update jq --no-deps       # without dependencies
ws update --open             # afterwards, open the report in the web UI (serves it if not running)
ws update --cleanup          # afterwards, delete old runs (as ws cleanup with its defaults)
ws runs; ws report [RUN]     # past runs; results and failed output
ws report --html [RUN]       # (re)write a run's static HTML report, print its file:// link
ws cleanup [--keep N] [--older-than DAYS] [-n]  # delete runs older than DAYS (30), except the latest N (5)
ws search chat '#ai'         # one line per application; ✓ marks what the profile installs
ws select ID...; ws deselect ID...      # change the profile, like ticking a card (unselect works too)
ws uninstall ID...; ws keep ID...       # mark for uninstall (deselects), or take off the list
ws uninstall --clear                    # take off the list what uninstalled successfully
ws option ID [OPT...] [--off]           # list an application's options, or switch them on (off)
ws deprecate|undeprecate ID...          # set or clear the flag, like the app panel's buttons
ws archive|unarchive ID...
ws once list; ws once reset ID [STEP]
ws generate [QUERY] [-n] [--overwrite]  # only the *generate.py steps: files built from the repository
ws scaffold-uninstall [-n]   # uninstall steps for Brewfile-only applications
ws migrate [-n]              # from the old setup: record its once steps, relink components/ → applications/
```

A failing application stops its own remaining steps and skips everything depending on it; the rest still runs
(`--fail-fast` stops instead). A failing uninstall affects nothing else, and the application stays on the list.
A successful one forgets its once steps, so a reinstall runs them again. Brewfile steps run `brew bundle` only when `brew bundle check` fails.
`*.sh` steps are sourced by bash like the old generated scripts did: `set -e`, with
`~/.workstation-setup-config`, `_config.sh` and `_setup_functions.sh` sourced first. `*.py` steps run with the
manager's interpreter and the repository on `PYTHONPATH`, so they can import `workstation_manager.helpers` and `lib`.
Ctrl-C stops the whole run: the current step gets SIGINT, then SIGTERM and SIGKILL if it doesn't exit. Steps run in their application folder with `APP_ID`, `APP_DIR`, `APP_OPTIONS` (see Options),
`WORKSTATION_PROFILE` and `WORKSTATION_ROOT` set.

Machine state lives in `~/.local/state/workstation-setup/` (or `$XDG_STATE_HOME`), never in the repository:
`state.yaml` records once steps (time and sha256 of the script that ran; a changed script is flagged by `plan`,
not rerun), and `runs/<id>/` keeps `run.json` plus every step's full terminal output. The UI's run report (sidebar
"Last run report", or `/?run=<id>` / `/?run=latest`) lists one collapsible line per application and run-wide
step, filterable by status.

Every update also writes `runs/<id>/report.html` and prints its `file://` link: the same report, with the
filters but without actions or the run picker, readable without the server. It's `ui/dist/report.html` (built from
`ui/report.html` and the UI's `RunReport`, everything inlined) with the run, its step output and application names
filled in, so it changes with the web UI's report.

`ws cleanup` deletes a run once it's older than `--older-than` days and isn't among the latest `--keep` runs, so
old runs survive when there are few, and recent ones whatever their number. `--keep 0` cleans by age alone,
`--older-than 0` keeps only the latest N. Deleted runs no longer count for `ws uninstall --clear`.

## Platforms

An application's steps are in a folder per platform, and one for those that are the same everywhere:

```
applications/tmux/
  README.md
  macos/00-Brewfile
  ubuntu/00-Aptfile
  shared/00-run.sh
```

It can be installed on the platforms it has a folder for; with only `shared/`, on all of them. (An application
with nothing of its own on a platform that's not the only one has an empty folder there, kept by a `.gitkeep`:
`claude-code/macos`.) A platform runs its own and the shared steps together in file name order, so a name can't be
in both. Everything else (config files, `zshrc`, payloads) stays next to the README, where steps find it: they all
run in the application's folder. A step next to the README is an error.

A profile can select applications that aren't for the platform; `plan` and `update` leave them out and say so.
The platform is detected; `WORKSTATION_PLATFORM=ubuntu ws plan --profile personal-ubuntu` shows another one's plan.

An `*Aptfile` is Ubuntu's Brewfile: package names, one per line, `#` for comments. A whole-profile update starts
with a single `sudo` that updates, upgrades and autoremoves, and installs every application's missing packages, so
the password is asked once. An application's own Aptfile step then only needs `sudo` if something is still missing.
Nothing writes uninstall steps for Aptfiles: add `ubuntu/90-uninstall.sh` by hand.

## Install order

`dependencies` are hard requirements and always install first. Among applications whose dependencies are met,
the lowest `order` (default `100`, then `id`) goes next. Keep numbers sparse: below 50 for bootstrap,
100 by default, above 200 for late installs.

In an application's platform and `shared/` folders, `*Brewfile`, `*Aptfile`, `*run.sh`/`*run.py` (every upgrade) and
`*once.sh`/`*once.py` (first install only) files are the install steps, run in file name order.
`*generate.py` steps (every upgrade, and `ws generate`) write files built from the repository, see below.
`*uninstall.sh`/`*uninstall.py` are the uninstall steps; an application without them can't be uninstalled
(`no uninstall steps`), nothing is derived from its Brewfile. Uninstall steps should be idempotent: they run on
every update until the application is cleared from the list.
`ws scaffold-uninstall [-n] [ID...]` writes `macos/90-uninstall.sh` for applications whose only steps are Brewfiles of
`brew`, `cask` and `tap` lines: it uninstalls their formulae and casks if installed (taps stay). A file it wrote
starts with a `# Generated by` line and is regenerated; remove that line to keep hand edits. Packages another
application's Brewfile also installs are left out.

An application that needs lines in the interactive shell (aliases, completions, shell hooks) keeps them in a
`zshrc` file in its folder, calls `link_zshrc_snippet` from a run step and `unlink_zshrc_snippet` from its
uninstall step. The file is linked as `~/.config/zsh/zshrc.d/<id>.zsh`, which `dotfiles/zshrc` sources, so only
installed applications' lines load. `corepack` is the example.

## Generated files

A `*generate.py` step declares files to build with `workstation_manager.generator`, which does the writing:

```python
from workstation_manager.generator import app_file, combine, profile_file

combine("~/.claude/CLAUDE.md", app_file("instructions/user.md"),
        profile_file("instructions/user.md", optional=True))  # sensitive/targets/<profile>/...
```

`combine` joins the sources with a blank line between them. A missing source fails the file, unless it's
`optional`; with every source optional and missing, nothing is written. The output starts with a header naming the sources and the sha256 of the rest. It's rewritten only
while that hash still matches: a file edited since, one without the header (hand-written) and a symlink are
refused, and `ws generate --overwrite` replaces them, keeping the old one as `<name>.bak`. `ws generate -n` only
says what it would write. `link(output, source)` makes the output a symlink to one source instead, so an edit
in place goes to the repository; it replaces a generated file on the same terms. A refusal doesn't stop the step's other files; the step fails at the end, so it shows
in the run report. Generated files stay when an application is uninstalled; an uninstall step can remove them.
