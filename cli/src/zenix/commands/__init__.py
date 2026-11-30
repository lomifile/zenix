"""One module per top-level command, each wiring its own subparser."""

from zenix.commands import (
    agenda,
    config,
    display,
    keyboard,
    nightlight,
    notch,
    status,
    theme,
    timezone,
    wallpaper,
    webapp,
)

MODULES = (status, config, display, nightlight, theme, wallpaper, keyboard, timezone, webapp, agenda, notch)

__all__ = ["MODULES"]
