import heapq
import re
from collections.abc import Iterable, Iterator
from dataclasses import dataclass
from pathlib import Path
from typing import Literal

from ruamel.yaml import YAML, YAMLError

from .platforms import PLATFORMS, SHARED, current_platform

README = "README.md"
FRONTMATTER_DELIMITER = "---"
APPLICATION_STEREOTYPE = "application"
# Flags the UI can switch; false is the default, so it's written by removing the line
EDITABLE_FLAGS = ("deprecated", "archived")
DEFAULT_ORDER = 100
# Space-separated in APP_OPTIONS, so no spaces
OPTION_RE = re.compile(r"^[a-z0-9][a-z0-9-]*$")

StepKind = Literal["brewfile", "aptfile", "run", "once", "uninstall", "generate"]
STEP_KINDS: tuple[tuple[StepKind, re.Pattern[str]], ...] = (
    ("brewfile", re.compile(r"Brewfile$")),
    ("aptfile", re.compile(r"Aptfile$")),
    ("once", re.compile(r"once\.(sh|py)$")),
    ("run", re.compile(r"run\.(sh|py)$")),
    ("uninstall", re.compile(r"uninstall\.(sh|py)$")),
    # Python only: writing goes through workstation_manager.helpers, which handles -n and --overwrite
    ("generate", re.compile(r"generate\.py$")),
)


class CatalogError(Exception):
    pass


@dataclass(frozen=True)
class Step:
    """An instruction file in an application's shared or platform folder, run in name order."""

    # Relative to the application's folder, such as macos/00-Brewfile
    file: str
    kind: StepKind

    @property
    def name(self) -> str:
        """The file name alone: once steps are recorded by it, so moving one between folders doesn't rerun it."""
        return Path(self.file).name


@dataclass(frozen=True)
class Application:
    id: str
    name: str
    # Free-text title such as "CLI Tool"; the set of kinds is whatever applications declare
    kind: str
    description: str
    tags: tuple[str, ...]
    dependencies: tuple[str, ...]
    homepage: str | None
    # Installed on every profile and can't be deselected
    fundamental: bool
    # No longer maintained upstream or superseded
    deprecated: bool
    # Kept for reference only; hidden from searches unless asked for
    archived: bool
    # Not installed regularly; just a badge
    trial: bool
    # Tie-breaker for install order once dependencies are met; lower goes first
    order: int
    # Choices a profile can switch on, by id, with a label; steps get the chosen ones as APP_OPTIONS
    options: dict[str, str]
    # Platforms it can be installed on: those it has a folder for, or all without any
    platforms: tuple[str, ...]
    # This platform's and the shared ones; none when it isn't for this platform
    steps: tuple[Step, ...]
    path: Path
    body: str


class Catalog:
    def __init__(self, root: Path, applications: Iterable[Application]):
        self.root = root
        self._applications: dict[str, Application] = {}
        for application in applications:
            if application.id in self._applications:
                other = self._applications[application.id].path
                raise CatalogError(
                    f"Duplicate id '{application.id}': {other} and {application.path}"
                )
            self._applications[application.id] = application
        for application in self._applications.values():
            for dependency in application.dependencies:
                if dependency not in self._applications:
                    raise CatalogError(
                        f"'{application.id}' depends on unknown id '{dependency}'"
                    )

    def __iter__(self) -> Iterator[Application]:
        return iter(sorted(self._applications.values(), key=lambda a: a.id))

    def __len__(self) -> int:
        return len(self._applications)

    def __contains__(self, id: object) -> bool:
        return id in self._applications

    @property
    def fundamentals(self) -> list[str]:
        return [a.id for a in self if a.fundamental]

    @property
    def kinds(self) -> list[str]:
        return sorted({a.kind for a in self})

    def get(self, id: str) -> Application:
        try:
            return self._applications[id]
        except KeyError:
            raise CatalogError(f"Unknown application id '{id}'") from None

    def resolve(self, ids: Iterable[str]) -> list[str]:
        """Return ids with their transitive dependencies in install order.

        Dependencies always come first; among the applications whose
        dependencies are met, the lowest order (then id) goes next.
        """
        needed: set[str] = set()
        pending = list(ids)
        while pending:
            id = pending.pop()
            if id not in needed:
                needed.add(id)
                pending.extend(self.get(id).dependencies)

        waiting = {id: set(self.get(id).dependencies) for id in needed}
        dependents: dict[str, list[str]] = {id: [] for id in needed}
        for id, dependencies in waiting.items():
            for dependency in dependencies:
                dependents[dependency].append(id)

        def key(id: str) -> tuple[int, str]:
            return self.get(id).order, id

        ready = [key(id) for id, dependencies in waiting.items() if not dependencies]
        heapq.heapify(ready)
        ordered: list[str] = []
        while ready:
            _, id = heapq.heappop(ready)
            ordered.append(id)
            for dependent in dependents[id]:
                waiting[dependent].discard(id)
                if not waiting[dependent]:
                    heapq.heappush(ready, key(dependent))

        if len(ordered) < len(needed):
            stuck = ", ".join(sorted(needed - set(ordered)))
            raise CatalogError(f"Dependency cycle among: {stuck}")
        return ordered


def load_catalog(root: Path, *more: Path, platform: str | None = None) -> Catalog:
    """Load every application under root and the other roots; folders can be nested freely.
    Steps are those for the platform, this machine's by default."""
    platform = platform or current_platform()
    return Catalog(root, (a for folder in (root, *more) for a in find_applications(folder, platform)))


def find_applications(folder: Path, platform: str) -> Iterator[Application]:
    """A folder whose README declares the application stereotype is an application;
    any other folder is a container that's searched for more applications."""
    readme = folder / README
    if readme.is_file():
        meta, body = split_frontmatter(readme)
        if meta.get("stereotype") == APPLICATION_STEREOTYPE:
            yield load_application(readme, meta, body, platform)
            return
    for child in sorted(folder.iterdir()):
        if child.is_dir() and not child.name.startswith((".", "__")):
            yield from find_applications(child, platform)


def load_application(readme: Path, meta: dict, body: str, platform: str) -> Application:
    try:
        id = meta["id"]
        name = meta["name"]
        kind = meta["kind"]
    except KeyError as e:
        raise CatalogError(f"{readme}: missing '{e.args[0]}' in frontmatter") from None
    if not isinstance(kind, str) or not kind.strip():
        raise CatalogError(f"{readme}: 'kind' must be a non-empty string")
    flags = {}
    for flag in ("fundamental", "deprecated", "archived", "trial"):
        flags[flag] = meta.get(flag, False)
        if not isinstance(flags[flag], bool):
            raise CatalogError(f"{readme}: '{flag}' must be true or false")
    order = meta.get("order", DEFAULT_ORDER)
    if not isinstance(order, int) or isinstance(order, bool):
        raise CatalogError(f"{readme}: 'order' must be an integer")
    options = meta.get("options") or {}
    if not isinstance(options, dict) or not all(
        isinstance(k, str) and OPTION_RE.match(k) and isinstance(v, str) for k, v in options.items()
    ):
        raise CatalogError(f"{readme}: 'options' must map option ids (lowercase, digits, -) to labels")
    platforms = tuple(p for p in PLATFORMS if (readme.parent / p).is_dir()) or PLATFORMS
    return Application(
        id=str(id),
        name=str(name),
        kind=kind.strip(),
        description=str(meta.get("description", "")),
        tags=tuple(str(t) for t in meta.get("tags") or ()),
        dependencies=tuple(str(d) for d in meta.get("dependencies") or ()),
        homepage=meta.get("homepage"),
        **flags,
        order=order,
        options=dict(options),
        platforms=platforms,
        steps=find_steps(readme.parent, platform) if platform in platforms else (),
        path=readme.parent,
        body=body,
    )


def step_kind(file: Path) -> StepKind | None:
    return next((kind for kind, pattern in STEP_KINDS if pattern.search(file.name)), None)


def find_steps(folder: Path, platform: str) -> tuple[Step, ...]:
    if misplaced := [p.name for p in sorted(folder.iterdir()) if p.is_file() and step_kind(p)]:
        raise CatalogError(
            f"{folder}: steps belong in {', '.join(PLATFORMS)} or {SHARED}, not next to the README: "
            f"{', '.join(misplaced)}"
        )
    steps: dict[str, Step] = {}
    for part in (SHARED, platform):
        for file in (folder / part).iterdir() if (folder / part).is_dir() else ():
            if not file.is_file() or not (kind := step_kind(file)):
                continue
            if file.name in steps:
                raise CatalogError(f"{folder}: '{file.name}' is in both {SHARED} and {part}")
            steps[file.name] = Step(f"{part}/{file.name}", kind)
    return tuple(steps[name] for name in sorted(steps))


def set_flag(readme: Path, flag: str, value: bool) -> None:
    """Edits only the flag's line in the frontmatter, keeping everything else as written."""
    if flag not in EDITABLE_FLAGS:
        raise CatalogError(f"'{flag}' can't be changed, expected one of {', '.join(EDITABLE_FLAGS)}")
    lines = readme.read_text().splitlines(keepends=True)
    end = frontmatter_end(readme, lines)
    pattern = re.compile(rf"^{flag}\s*:")
    existing = next((i for i in range(1, end) if pattern.match(lines[i])), None)
    if existing is not None:
        del lines[existing]
        end -= 1
    if value:
        lines.insert(end, f"{flag}: true\n")
    readme.write_text("".join(lines))


def frontmatter_end(readme: Path, lines: list[str]) -> int:
    """Index of the closing delimiter line."""
    for end, line in enumerate(lines[1:], start=1):
        if line.strip() == FRONTMATTER_DELIMITER:
            return end
    raise CatalogError(f"{readme}: unterminated frontmatter")


def split_frontmatter(readme: Path) -> tuple[dict, str]:
    """Returns an empty mapping when the README has no frontmatter."""
    text = readme.read_text()
    lines = text.splitlines(keepends=True)
    if not lines or lines[0].strip() != FRONTMATTER_DELIMITER:
        return {}, text
    end = frontmatter_end(readme, lines)
    try:
        meta = YAML(typ="safe").load("".join(lines[1:end])) or {}
    except YAMLError as e:
        raise CatalogError(f"{readme}: invalid frontmatter: {e}") from None
    if not isinstance(meta, dict):
        raise CatalogError(f"{readme}: frontmatter must be a mapping")
    return meta, "".join(lines[end + 1 :]).lstrip("\n")
