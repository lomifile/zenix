"""notch.py — the notch's config section and the waybar layout it implies."""

from __future__ import annotations

import unittest

from tests.support import RepoCase

from zenix import notch
from zenix.config import Config

CANONICAL = {
    "modules-left": ["hyprland/workspaces", "hyprland/window"],
    "modules-center": ["clock"],
    "modules-right": [
        "custom/cpu", "custom/memory", "network", "bluetooth",
        "custom/volume", "custom/battery", "hyprland/language", "custom/agenda",
    ],
}


def on(**over):
    return {**notch.NOTCH_DEFAULTS, "enabled": True, **over}


def off(**over):
    return {**notch.NOTCH_DEFAULTS, "enabled": False, **over}


class Settings(RepoCase):
    def test_settings_fills_defaults(self):
        cfg = Config(self.repo.zenix_json, self.home / "local.json",
                     {"notch": {"enabled": False, "size": {"collapsedWidth": 240}}}, {})
        s = notch.settings(cfg)
        self.assertIs(s["enabled"], False)
        self.assertEqual(s["size"]["collapsedWidth"], 240)
        self.assertEqual(s["size"]["expandedWidth"], 720)
        self.assertEqual(s["hover"]["openDelay"], 150)

    def test_wrong_types_fall_back_like_the_shell(self):
        cfg = Config(self.repo.zenix_json, self.home / "local.json",
                     {"notch": {"enabled": 0, "absorb": 5, "size": "big", "hover": {"openDelay": "x", "closeDelay": 99.5}}}, {})
        s = notch.settings(cfg)
        self.assertIs(s["enabled"], True)
        self.assertEqual(s["absorb"], notch.NOTCH_DEFAULTS["absorb"])
        self.assertEqual(s["size"], notch.NOTCH_DEFAULTS["size"])
        self.assertEqual(s["hover"]["openDelay"], 150)
        self.assertEqual(s["hover"]["closeDelay"], 99.5)

    def test_non_dict_section_uses_defaults(self):
        cfg = Config(self.repo.zenix_json, self.home / "local.json", {"notch": "on"}, {})
        self.assertEqual(notch.settings(cfg), notch.NOTCH_DEFAULTS)

    def test_defaults_match_the_shipped_zenix_json(self):
        from tests.test_theme import HAS_REAL, REAL
        if not HAS_REAL:
            self.skipTest("not run from inside a zenix checkout")
        import json
        shipped = json.loads((REAL / "zenix.json").read_text())["notch"]
        self.assertEqual(shipped, notch.NOTCH_DEFAULTS)


class Layout(unittest.TestCase):
    def test_enabled_removes_absorbed(self):
        out = notch.waybar_layout(CANONICAL, on(absorb=["clock", "custom/volume"]))
        self.assertEqual(out["modules-center"], [])
        self.assertNotIn("custom/volume", out["modules-right"])
        self.assertIn("custom/cpu", out["modules-right"])

    def test_enabled_by_default_leaves_only_the_toggle(self):
        out = notch.waybar_layout(CANONICAL, on())
        self.assertEqual(out, {"modules-left": [], "modules-center": [], "modules-right": ["custom/notch"]})

    def test_defaults_absorb_every_canonical_module(self):
        from tests.test_theme import HAS_REAL, REAL
        if not HAS_REAL:
            self.skipTest("not run from inside a zenix checkout")
        import json
        shipped = json.loads((REAL / "waybar" / "modules.json").read_text())
        every = [m for key in notch.LAYOUT_KEYS for m in shipped[key]]
        self.assertEqual(sorted(notch.NOTCH_DEFAULTS["absorb"]), sorted(every))


class Style(unittest.TestCase):
    def test_enabled_makes_the_bar_transparent(self):
        css = notch.waybar_css(on())
        self.assertIn("window#waybar:not(#zenix-notch-off)", css)
        self.assertIn("background-color: transparent", css)

    def test_enabled_clears_any_theme_border_on_the_empty_bar(self):
        self.assertIn("border: none;", notch.waybar_css(on()))

    def test_disabled_leaves_the_bar_alone(self):
        self.assertNotIn("transparent", notch.waybar_css(off()))

    def test_the_style_imports_the_generated_file_first(self):
        from tests.test_theme import HAS_REAL, REAL
        if not HAS_REAL:
            self.skipTest("not run from inside a zenix checkout")
        first = (REAL / "waybar" / "waybar-style.css").read_text().lstrip().splitlines()[0]
        self.assertEqual(first, '@import url("zenix-notch.css");')

    def test_disabled_keeps_canonical(self):
        out = notch.waybar_layout(CANONICAL, off())
        self.assertEqual(out["modules-left"], CANONICAL["modules-left"])
        self.assertEqual(out["modules-center"], CANONICAL["modules-center"])
        self.assertEqual(out["modules-right"], CANONICAL["modules-right"] + ["custom/notch"])

    def test_notch_icon_appended_once(self):
        canonical = {**CANONICAL, "modules-right": ["custom/notch", "network"]}
        out = notch.waybar_layout(canonical, off())
        self.assertEqual(out["modules-right"].count("custom/notch"), 1)
        self.assertEqual(out["modules-right"][-1], "custom/notch")

    def test_absorb_unknown_module_is_ignored(self):
        out = notch.waybar_layout(CANONICAL, on(absorb=["nope"]))
        self.assertEqual(out["modules-center"], CANONICAL["modules-center"])
        self.assertEqual(out["modules-right"], CANONICAL["modules-right"] + ["custom/notch"])

    def test_canonical_is_not_mutated(self):
        before = {k: list(v) for k, v in CANONICAL.items()}
        notch.waybar_layout(CANONICAL, on())
        self.assertEqual(CANONICAL, before)


class Status(unittest.TestCase):
    def test_status_on(self):
        s = notch.waybar_status(on())
        self.assertEqual((s["class"], s["alt"], s["text"]), ("on", "on", "󰘔"))
        self.assertIn("left", s["tooltip"].lower())
        self.assertIn("right", s["tooltip"].lower())

    def test_status_off(self):
        s = notch.waybar_status(off())
        self.assertEqual((s["class"], s["alt"], s["text"]), ("off", "off", "󰘕"))


class Command(RepoCase):
    def setUp(self):
        super().setUp()
        from unittest import mock
        from zenix import console
        patcher = mock.patch.object(console, "_TTY", False)
        patcher.start()
        self.addCleanup(patcher.stop)
        self.include = self.home / ".config" / "waybar" / "zenix-modules.json"
        self.local = self.home / ".config" / "zenix" / "config.json"

    def zenix(self, *argv):
        from tests.support import capture
        from zenix.cli import main
        return capture(main, ["--repo", str(self.repo.root), "--no-apply", *argv])

    def layout(self) -> dict:
        import json
        return json.loads(self.include.read_text())

    def test_apply_writes_the_bar_style(self):
        self.zenix("notch", "apply")
        css = self.home / ".config" / "waybar" / "zenix-notch.css"
        self.assertIn("transparent", css.read_text())
        self.zenix("notch", "off")
        self.assertNotIn("transparent", css.read_text())

    def test_apply_writes_include_when_missing(self):
        self.assertFalse(self.include.exists())
        code, _ = self.zenix("notch", "apply")
        self.assertEqual(code, 0)
        self.assertEqual(self.layout()["modules-center"], [])
        self.assertEqual(self.layout()["modules-right"][-1], "custom/notch")

    def test_toggle_writes_local_not_repo(self):
        import json
        before = self.repo.zenix_json.read_bytes()
        self.zenix("notch", "toggle")
        self.assertIs(json.loads(self.local.read_text())["notch"]["enabled"], False)
        self.assertEqual(self.repo.zenix_json.read_bytes(), before)
        self.assertEqual(self.layout()["modules-center"], ["clock"])

    def test_toggle_twice_restores_layout(self):
        self.zenix("notch", "apply")
        enabled = self.layout()
        self.zenix("notch", "toggle")
        self.zenix("notch", "toggle")
        self.assertEqual(self.layout(), enabled)

    def test_on_and_off_are_explicit(self):
        self.zenix("notch", "off")
        self.zenix("notch", "off")
        self.assertEqual(self.layout()["modules-center"], ["clock"])
        self.zenix("notch", "on")
        self.assertEqual(self.layout()["modules-center"], [])

    def test_status_waybar_is_json(self):
        import json
        code, out = self.zenix("notch", "status", "--waybar")
        self.assertEqual(code, 0)
        self.assertIn(json.loads(out.out)["class"], {"on", "off"})

    def test_config_set_notch_reapplies(self):
        self.zenix("config", "set", "notch.absorb", '["clock"]', "--local")
        self.assertIn("custom/volume", self.layout()["modules-right"])
        self.assertEqual(self.layout()["modules-center"], [])

    def test_bad_local_json_dies_naming_file(self):
        self.local.parent.mkdir(parents=True, exist_ok=True)
        self.local.write_text("{")
        code, out = self.zenix("notch", "apply")
        self.assertEqual(code, 1)
        self.assertIn("config.json", out.all)

    def test_missing_canonical_layout_dies(self):
        (self.repo.root / "waybar" / "modules.json").unlink()
        code, out = self.zenix("notch", "apply")
        self.assertEqual(code, 1)
        self.assertIn("modules.json", out.all)

    def test_bad_absorb_type_does_not_crash(self):
        self.local.parent.mkdir(parents=True, exist_ok=True)
        self.local.write_text('{"notch": {"absorb": 5}}')
        code, out = self.zenix("notch", "apply")
        self.assertEqual(code, 0, out.all)
        self.assertEqual(self.layout()["modules-center"], [])
