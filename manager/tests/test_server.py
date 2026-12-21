from fastapi.testclient import TestClient

from workstation_manager.server.app import create_app

from .test_core import workspace  # noqa: F401


def test_api(workspace):  # noqa: F811
    client = TestClient(create_app(workspace))
    assert {a["id"] for a in client.get("/api/applications").json()} >= {"claude-code"}
    assert client.get("/api/applications/claude-code").json()["folder"] == "applications/ai/claude"
    assert client.get("/api/applications/nope").status_code == 404
    assert client.get("/api/applications/jq/files/../../profiles/dev.yaml").status_code == 404
    assert client.get("/api/profiles").json() == ["dev"]
    assert client.get("/api/settings").json()["searches"][0]["query"] == "is:fundamental"

    response = client.put("/api/profiles/dev", json={"selected": ["claude-code"]})
    assert response.json()["implied"] == ["jq"]
    assert response.json()["inline"][0]["label"] == "VSCode"
    assert client.put("/api/profiles/dev", json={"selected": ["nope"]}).status_code == 422

    response = client.put("/api/profiles/dev", json={"selected": ["claude-code"], "uninstall": ["fd"]})
    assert response.json()["uninstall"] == ["fd"]
    rejected = client.put("/api/profiles/dev", json={"selected": ["claude-code"], "uninstall": ["jq"]})
    assert (rejected.status_code, rejected.json()["detail"]) == (422, "Still needed: jq by claude-code")
    assert client.put("/api/profiles/dev", json={"selected": ["fd"]}).json()["uninstall"] == []
    client.put("/api/profiles/dev", json={"selected": [], "uninstall": ["fd"]})
    assert client.post("/api/profiles/dev/clear", json={"ids": ["fd"]}).json()["uninstall"] == []

    response = client.patch("/api/applications/jq", json={"deprecated": True})
    assert (response.json()["deprecated"], response.json()["archived"]) == (True, False)
    assert client.patch("/api/applications/jq", json={"deprecated": False}).json()["deprecated"] is False


def test_runs_api(workspace, tmp_path):  # noqa: F811
    from workstation_manager.core.runs import RUNS, RunLog, StepResult

    log = RunLog(tmp_path / "state" / RUNS, "dev", ["jq"])
    output = log.output_path("jq", "10-run.sh")
    output.write_bytes(b"\x1b[1mhello\x1b[0m\n")
    log.add(StepResult("jq", "10-run.sh", "run", "ok", "t0", "t1", 0, output.name))
    log.finish("ok")

    client = TestClient(create_app(workspace, state_dir=tmp_path / "state"))
    assert [r["id"] for r in client.get("/api/runs").json()] == [log.id]
    assert client.get(f"/api/runs/{log.id}").json()["steps"][0]["app"] == "jq"
    assert client.get(f"/api/runs/{log.id}/output/{output.name}").text == "hello\n"
    assert client.get(f"/api/runs/{log.id}/output/..%2Frun.json").status_code == 404
    history = client.get("/api/applications/jq/history").json()
    assert [(h["run"], h["step"]) for h in history] == [(log.id, "10-run.sh")]
    assert client.get("/api/applications/bat/history").json() == []


def test_machine_profile(workspace):  # noqa: F811
    assert TestClient(create_app(workspace, machine_profile="dev")).get("/api/machine").json() == {"profile": "dev"}
    assert TestClient(create_app(workspace)).get("/api/machine").json() == {"profile": None}


def test_index_is_revalidated_and_hashed_assets_are_immutable(workspace, tmp_path):  # noqa: F811
    """A cached index.html would keep loading the previous build's script after a rebuild."""
    ui = tmp_path / "ui"
    (ui / "assets").mkdir(parents=True)
    (ui / "index.html").write_text('<script src="/assets/index-abc123.js"></script>')
    (ui / "assets" / "index-abc123.js").write_text("")
    client = TestClient(create_app(workspace, ui))
    for path in ("/", "/index.html", "/some/route"):
        assert client.get(path).headers["cache-control"] == "no-cache"
    assert "immutable" in client.get("/assets/index-abc123.js").headers["cache-control"]


def test_options_api(workspace):  # noqa: F811
    readme = workspace.root / "applications" / "jq" / "README.md"
    readme.write_text(readme.read_text().replace("---\n\n", "options:\n  server: Start the server\n---\n\n", 1))
    client = TestClient(create_app(workspace))
    assert client.get("/api/applications/jq").json()["options"] == {"server": "Start the server"}
    saved = client.put("/api/profiles/dev", json={"selected": ["jq"], "options": {"jq": ["server"]}})
    assert saved.json()["options"] == {"jq": ["server"]}
    # Left out, they stay
    assert client.put("/api/profiles/dev", json={"selected": ["jq"]}).json()["options"] == {"jq": ["server"]}
    assert client.put("/api/profiles/dev", json={"selected": ["jq"], "options": {"jq": ["x"]}}).status_code == 422
