from pathlib import Path

import pytest

from workstation_manager.cli import main
from workstation_manager.core import Workspace

from .test_core import workspace, write_step  # noqa: F401


def ws(workspace: Workspace, *args: str) -> None:  # noqa: F811
    main(["--root", str(workspace.root), *args])


def test_select_and_deselect(workspace: Workspace, capsys):  # noqa: F811
    ws(workspace, "select", "fd", "jq", "vim", "--profile", "dev")
    out = capsys.readouterr().out
    assert "Selected in dev: fd" in out
    assert "Already selected: jq" in out
    assert "Always installed (fundamental): vim" in out
    assert "fd" in workspace.profile("dev").refs

    workspace.update_selection("dev", ["zsh", "claude-code", "fd"])
    ws(workspace, "unselect", "fd", "jq", "--profile", "dev")
    out = capsys.readouterr().out
    assert "Deselected in dev: fd" in out
    assert "Already not selected: jq" in out
    assert "Still installed as a fundamental or dependency: jq" in out
    assert "fd" not in workspace.profile("dev").refs


def test_flag_commands(workspace: Workspace, capsys):  # noqa: F811
    ws(workspace, "deprecate", "jq", "fd")
    ws(workspace, "archive", "jq")
    catalog = workspace.catalog()
    assert catalog.get("fd").deprecated and catalog.get("jq").archived
    capsys.readouterr()
    ws(workspace, "undeprecate", "jq")
    ws(workspace, "unarchive", "jq", "fd")
    out = capsys.readouterr().out
    assert "Cleared deprecated: jq" in out
    assert "Already not archived: fd" in out
    assert not workspace.catalog().get("jq").archived


def test_unknown_id_is_an_error(workspace: Workspace):  # noqa: F811
    with pytest.raises(SystemExit, match="Unknown application id 'nope'"):
        ws(workspace, "archive", "nope")


def test_uninstall_keep_and_clear(workspace: Workspace, capsys, tmp_path, monkeypatch):  # noqa: F811
    monkeypatch.setenv("XDG_STATE_HOME", str(tmp_path / "state"))
    ws(workspace, "uninstall", "bat", "fd", "--profile", "dev")
    out = capsys.readouterr().out
    assert "Marked for uninstall in dev: bat, fd" in out
    assert "Deselected: bat" in out
    assert workspace.state("dev").uninstall == ["bat", "fd"]

    ws(workspace, "keep", "fd", "--profile", "dev")
    assert "No longer marked for uninstall in dev: fd" in capsys.readouterr().out
    assert "fd" not in workspace.profile("dev").refs

    with pytest.raises(SystemExit, match="0"):
        ws(workspace, "update", "--no-brew", "--profile", "dev", "bat")
    assert "bat: no uninstall steps" in capsys.readouterr().out
    ws(workspace, "uninstall", "--clear", "--profile", "dev")
    assert "Still marked, not uninstalled yet: bat" in capsys.readouterr().out

    write_step(workspace.catalog().get("bat").path, "90-uninstall.sh", "true\n")
    with pytest.raises(SystemExit, match="0"):
        ws(workspace, "update", "--no-brew", "--profile", "dev", "bat")
    out = capsys.readouterr().out
    assert "Uninstalled: bat" in out and "ws uninstall --clear" in out
    ws(workspace, "uninstall", "--clear", "--profile", "dev")
    assert "Cleared from the uninstall list: bat" in capsys.readouterr().out
    assert workspace.state("dev").uninstall == []

    ws(workspace, "select", "bat", "--profile", "dev")
    with pytest.raises(SystemExit, match="Fundamental"):
        ws(workspace, "uninstall", "vim", "--profile", "dev")


def test_update_writes_html_report_and_cleans_up(workspace: Workspace, capsys, tmp_path, monkeypatch):  # noqa: F811
    from .test_executor import fake_run

    monkeypatch.setenv("XDG_STATE_HOME", str(tmp_path / "state"))
    runs_dir = tmp_path / "state" / "workstation-setup" / "runs"
    fake_run(runs_dir, "old", 60)

    with pytest.raises(SystemExit, match="0"):
        ws(workspace, "update", "--no-brew", "--profile", "dev", "jq", "--cleanup")
    out = capsys.readouterr().out
    # The template is the committed UI build
    (link,) = [line.removeprefix("Report: ") for line in out.splitlines() if line.startswith("Report: ")]
    assert link.startswith("file://") and link.endswith("/report.html")
    assert "__RUN_DATA__" not in Path(link.removeprefix("file://")).read_text()
    assert "No runs to clean up" in out

    ws(workspace, "cleanup", "--keep", "1", "-n")
    assert "Would delete 1 run: old" in capsys.readouterr().out
    ws(workspace, "cleanup", "--keep", "0", "--older-than", "0")
    assert "Deleted 2 runs" in capsys.readouterr().out
    assert list(runs_dir.iterdir()) == []


def test_option_command(workspace: Workspace, capsys):  # noqa: F811
    readme = workspace.root / "applications" / "jq" / "README.md"
    readme.write_text(readme.read_text().replace("---\n\n", "options:\n  server: Start the server\n---\n\n", 1))
    ws(workspace, "option", "jq", "--profile", "dev")
    assert "[ ] server           Start the server" in capsys.readouterr().out
    ws(workspace, "option", "jq", "server", "--profile", "dev")
    assert "Switched on for jq in dev: server" in capsys.readouterr().out
    ws(workspace, "option", "jq", "server", "--profile", "dev")
    assert "Already on: server" in capsys.readouterr().out
    assert workspace.state("dev").options == {"jq": ["server"]}
    ws(workspace, "option", "jq", "server", "--off", "--profile", "dev")
    assert workspace.state("dev").options == {}
    with pytest.raises(SystemExit, match="'jq' has no option nope"):
        ws(workspace, "option", "jq", "nope", "--profile", "dev")
