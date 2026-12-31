"""Selection logic shared by the server and future CLI; no web dependencies."""

from .catalog import (
    EDITABLE_FLAGS,
    Application,
    Catalog,
    CatalogError,
    Step,
    StepKind,
    load_catalog,
    set_flag,
)
from .platforms import PlatformError, current_platform
from .profiles import InlineEntry, Profile, ProfileError, list_profiles, load_profile
from .settings import SavedSearch, Settings, load_settings
from .workspace import ProfileState, UninstallError, Workspace, WorkspaceError

__all__ = [
    "EDITABLE_FLAGS",
    "Application",
    "Catalog",
    "CatalogError",
    "InlineEntry",
    "PlatformError",
    "Profile",
    "ProfileError",
    "ProfileState",
    "SavedSearch",
    "Settings",
    "Step",
    "StepKind",
    "UninstallError",
    "Workspace",
    "WorkspaceError",
    "current_platform",
    "list_profiles",
    "load_catalog",
    "load_profile",
    "load_settings",
    "set_flag",
]
