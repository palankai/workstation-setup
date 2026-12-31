import pytest


@pytest.fixture(autouse=True)
def on_macos(monkeypatch):
    """The same steps wherever the tests run; tests for Ubuntu set it themselves."""
    monkeypatch.setenv("WORKSTATION_PLATFORM", "macos")
