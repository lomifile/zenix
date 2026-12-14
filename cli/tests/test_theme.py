"""theme.py — palettes and the per-surface files generated from them."""

from __future__ import annotations

import json
import re
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import mock

from tests.support import FIXTURE_THEME, RepoCase, make_theme

from zenix import theme
from zenix.console import ZenixError
from zenix.repo import Repo

# The real checkout, for the invariant and round-trip tests. Those are the two
# guards with lasting value, and neither can be expressed against a fixture:
# one is about the themes that actually ship, the other about whether the
# generator reproduces the configs that are actually committed.
REAL = Path(__file__).resolve().parent.parent.parent
HAS_REAL = (REAL / "install.sh").is_file() and (REAL / "themes").is_dir()
real_only = unittest.skipUnless(HAS_REAL, "not run from inside a zenix checkout")


class Blend(unittest.TestCase):
    def test_zero_is_the_base_and_one_is_the_overlay(self):
        self.assertEqual(theme.blend("#000000", "#ffffff", 0.0), "#000000")
        self.assertEqual(theme.blend("#000000", "#ffffff", 1.0), "#ffffff")

    def test_half_is_the_midpoint(self):
        self.assertEqual(theme.blend("#000000", "#ffffff", 0.5), "#808080")

    def test_an_eight_digit_base_drops_its_alpha(self):
        # Theme files spell translucent roles #AARRGGBB, and blending is about
        # hue, so the alpha must not be mistaken for a colour channel.
        self.assertEqual(theme.blend("#ff000000", "#ffffff", 0.5), "#808080")

    def test_a_short_colour_is_refused_rather_than_guessed(self):
        with self.assertRaises(ZenixError):
            theme.blend("#fff", "#000000", 0.5)

    def test_a_ramp_ends_on_the_colour_it_was_given(self):
        out = theme.ramp("#000000", "#a6e3a1")
        self.assertEqual(out[-1], "#a6e3a1")
        self.assertEqual(len(out), 3)
        self.assertLess(int(out[0][1:3], 16), int(out[1][1:3], 16))


class ReplaceBlock(unittest.TestCase):
    def text(self, body="old = 1"):
        return f"before\n# >>> zenix theme <<<\n{body}\n# >>> end zenix theme <<<\nafter\n"

    def test_replaces_the_body_and_keeps_the_markers(self):
        out = theme.replace_block(self.text(), "hash", "new = 2", what="x")
        self.assertEqual(
            out,
            "before\n# >>> zenix theme <<<\nnew = 2\n# >>> end zenix theme <<<\nafter\n",
        )

    def test_leaves_the_surrounding_text_alone(self):
        out = theme.replace_block(self.text(), "hash", "new = 2", what="x")
        self.assertTrue(out.startswith("before\n"))
        self.assertTrue(out.endswith("after\n"))

    def test_is_idempotent(self):
        once = theme.replace_block(self.text(), "hash", "new = 2", what="x")
        twice = theme.replace_block(once, "hash", "new = 2", what="x")
        self.assertEqual(once, twice)

    def test_a_multi_line_body_is_written_whole(self):
        out = theme.replace_block(self.text(), "hash", "a = 1\nb = 2", what="x")
        self.assertIn("a = 1\nb = 2", out)

    def test_an_indented_block_keeps_its_indentation(self):
        src = "x\n  # >>> zenix theme <<<\n  old\n  # >>> end zenix theme <<<\n"
        out = theme.replace_block(src, "hash", "a = 1", what="x")
        self.assertIn("\n  a = 1\n", out)

    def test_a_missing_block_is_refused_rather_than_inserted(self):
        # Guessing where the block belongs would put a palette in the middle of
        # someone's layout. The markers are placed by hand, once.
        with self.assertRaises(ZenixError) as caught:
            theme.replace_block("no markers here\n", "hash", "x", what="some/file")
        self.assertIn("some/file", str(caught.exception))
        self.assertIn("out of sync", str(caught.exception))

    def test_an_unclosed_block_is_refused(self):
        with self.assertRaises(ZenixError):
            theme.replace_block("# >>> zenix theme <<<\nbody\n", "hash", "x", what="f")


class SetKey(unittest.TestCase):
    def test_rewrites_only_the_captured_group(self):
        out = theme.set_key('theme = old\nother = old\n', r"^theme = (\S+)", "new",
                            what="f")
        self.assertEqual(out, "theme = new\nother = old\n")

    def test_only_the_first_match_is_touched(self):
        out = theme.set_key("k = a\nk = a\n", r"^k = (\S+)", "b", what="f")
        self.assertEqual(out, "k = b\nk = a\n")

    def test_a_missing_key_is_refused(self):
        with self.assertRaises(ZenixError) as caught:
            theme.set_key("nothing\n", r"^theme = (\S+)", "x", what="some/file")
        self.assertIn("some/file", str(caught.exception))


class RewriteLazygit(unittest.TestCase):
    """lazygit rewrites this file wholesale, so the anchor is YAML structure."""

    def config(self):
        return (
            "gui:\n"
            "  scrollHeight: 2\n"
            "  theme:\n"
            "    activeBorderColor:\n"
            "      - '#oldold'\n"
            "      - bold\n"
            "    defaultFgColor:\n"
            "      - '#oldold'\n"
            "  commitLength:\n"
            "    show: true\n"
            "  showRandomTip: true\n"
            "  showCommandLog: true\n"
            "  showPanelJumps: true\n"
            "  nerdFontsVersion: \"\"\n"
            "  border: rounded\n"
            "  animateExplosion: true\n"
            "git:\n"
            "  autoFetch: true\n"
        )

    def styled(self, style: dict | None) -> str:
        data = json.loads(json.dumps(FIXTURE_THEME))
        if style is not None:
            data["style"] = style
        return theme.rewrite_lazygit(self.config(), theme.Theme("fixture", data))

    def test_layout_keys_follow_style(self):
        out = self.styled({"lazygit": {"gui": {"border": "single", "showRandomTip": False,
                                               "nerdFontsVersion": "3"}}})
        self.assertIn("  border: single\n", out)
        self.assertIn("  showRandomTip: false\n", out)
        self.assertIn('  nerdFontsVersion: "3"\n', out)
        self.assertIn("  showCommandLog: true\n", out)

    def test_layout_defaults_keep_todays_config(self):
        out = self.styled(None)
        for line in ("  border: rounded", "  showRandomTip: true", "  showCommandLog: true",
                     "  showPanelJumps: true", '  nerdFontsVersion: ""', "  animateExplosion: true"):
            self.assertIn(line + "\n", out)

    def test_theme_colours_can_be_overridden(self):
        out = self.styled({"lazygit": {"theme": {"activeBorderColor": "#f2f2f0"}}})
        self.assertIn("    activeBorderColor:\n      - '#f2f2f0'\n      - bold\n", out)

    def rewritten(self):
        t = theme.Theme("fixture", json.loads(json.dumps(FIXTURE_THEME)))
        return theme.rewrite_lazygit(self.config(), t)

    def test_the_surrounding_config_survives(self):
        out = self.rewritten()
        for line in ("gui:", "  scrollHeight: 2", "  commitLength:",
                     "    show: true", "git:", "  autoFetch: true"):
            self.assertIn(line + "\n", out)

    def test_the_old_theme_values_are_gone(self):
        self.assertNotIn("#oldold", self.rewritten())

    def test_every_theme_key_is_written(self):
        out = self.rewritten()
        for key, _role, _attr in theme.LAZYGIT_THEME_KEYS:
            self.assertIn(f"    {key}:\n", out)

    def test_bold_is_kept_only_where_it_belongs(self):
        out = self.rewritten()
        active = out.split("activeBorderColor:\n")[1]
        self.assertIn("      - bold\n", active.split("    search")[0])

    def test_is_idempotent(self):
        t = theme.Theme("fixture", json.loads(json.dumps(FIXTURE_THEME)))
        once = theme.rewrite_lazygit(self.config(), t)
        self.assertEqual(once, theme.rewrite_lazygit(once, t))

    def test_theme_keys_lazygit_owns_survive(self):
        t = theme.Theme("fixture", json.loads(json.dumps(FIXTURE_THEME)))
        config = self.config().replace(
            "  commitLength:\n",
            "    authorColors:\n"
            "      alice: '#ff0000'\n"
            "    branchColorPatterns: {}\n"
            "  commitLength:\n",
        )
        out = theme.rewrite_lazygit(config, t)
        self.assertIn(
            "    authorColors:\n"
            "      alice: '#ff0000'\n"
            "    branchColorPatterns: {}\n"
            "  commitLength:\n",
            out,
        )
        self.assertNotIn("#oldold", out)
        self.assertEqual(out, theme.rewrite_lazygit(out, t))

    def test_a_config_without_a_theme_block_is_refused(self):
        t = theme.Theme("fixture", json.loads(json.dumps(FIXTURE_THEME)))
        with self.assertRaises(ZenixError):
            theme.rewrite_lazygit("gui:\n  scrollHeight: 2\n", t)


class RewriteHyprlock(unittest.TestCase):
    """`color` means different things per block, and there are two labels."""

    def config(self):
        return (
            "background {\n"
            "    monitor =\n"
            "    path = /home/x/Pictures/wallpaper/a.jpg\n"
            "    color = rgba(0, 0, 0, 1.0)\n"
            "    brightness = 0.55\n"
            "    vibrancy = 0.17\n"
            "    blur_passes = 0\n"
            "}\n"
            "\n"
            "input-field {\n"
            "    size = 300, 50\n"
            "    outline_thickness = 2\n"
            "    rounding = -1\n"
            "    dots_rounding = -1\n"
            "    font_family = Sans\n"
            "    check_color = rgba(cc8822ff)\n"
            "    fail_color = rgba(cc2222ff)\n"
            "    position = 0, -40\n"
            "    outer_color = rgba(000000ff)\n"
            "    inner_color = rgba(000000ff)\n"
            "    font_color = rgba(000000ff)\n"
            '    placeholder_text = <span foreground="##000000">Password</span>\n'
            "}\n"
            "\n"
            "label {\n"
            "    color = rgba(000000ff)\n"
            "    font_size = 90\n"
            "    font_family = SF Pro Display, Inter\n"
            "}\n"
            "\n"
            "label {\n"
            "    color = rgba(000000ff)\n"
            "    font_size = 20\n"
            "    font_family = SF Pro Display, Inter\n"
            "}\n"
        )

    def rewritten(self):
        t = theme.Theme("fixture", json.loads(json.dumps(FIXTURE_THEME)))
        return theme.rewrite_hyprlock(self.config(), t)

    def test_the_wallpaper_path_is_never_touched(self):
        # `zenix wallpaper` and install.sh own that line.
        self.assertIn("path = /home/x/Pictures/wallpaper/a.jpg", self.rewritten())

    def test_the_two_label_blocks_get_different_colours(self):
        out = self.rewritten()
        clock, date = FIXTURE_THEME["hyprlock"]["clock"], FIXTURE_THEME["hyprlock"]["date"]
        blocks = out.split("label {")
        self.assertIn(clock, blocks[1])
        self.assertIn(date, blocks[2])

    def test_the_background_colour_keeps_the_decimal_spelling(self):
        self.assertIn(f"color = {FIXTURE_THEME['hyprlock']['bg']}", self.rewritten())

    def test_the_pango_placeholder_keeps_its_doubled_hash(self):
        # ## is hyprlang's escape for a literal #, and the value is written
        # as a literal rather than through a variable precisely so that the
        # escaping cannot be got wrong.
        out = self.rewritten()
        self.assertIn('foreground="##010203"', out)
        self.assertIn(">Password</span>", out)

    def test_non_colour_keys_survive(self):
        out = self.rewritten()
        self.assertIn("font_size = 90", out)
        self.assertIn("font_size = 20", out)

    def styled(self, style: dict | None) -> str:
        data = json.loads(json.dumps(FIXTURE_THEME))
        if style is not None:
            data["style"] = style
        return theme.rewrite_hyprlock(self.config(), theme.Theme("fixture", data))

    def test_hyprlock_fonts_and_rounding_follow_style(self):
        out = self.styled({
            "fonts": {"ui": "Instrument Sans", "ui_fallback": "Inter"},
            "hyprlock": {"rounding": 0, "outline": 1, "field_size": "420, 56",
                         "field_position": "0, -180"},
        })
        self.assertIn("    rounding = 0\n", out)
        self.assertIn("    outline_thickness = 1\n", out)
        self.assertIn("    size = 420, 56\n", out)
        self.assertIn("    position = 0, -180\n", out)
        self.assertEqual(out.count("    font_family = Instrument Sans, Inter\n"), 2)

    def test_hyprlock_background_and_field_follow_style(self):
        out = self.styled({"hyprlock": {"brightness": 0.4, "vibrancy": 0, "blur_passes": 2,
                                        "dots_rounding": 0, "field_font": "Mono",
                                        "check_color": "rgba(f2f2f0ff)",
                                        "fail_color": "rgba(ffffffff)"}})
        for line in ("brightness = 0.4", "vibrancy = 0", "blur_passes = 2", "dots_rounding = 0",
                     "font_family = Mono", "check_color = rgba(f2f2f0ff)",
                     "fail_color = rgba(ffffffff)"):
            self.assertIn(f"    {line}\n", out)

    def test_hyprlock_defaults_keep_todays_lock_screen(self):
        self.assertEqual(self.styled(None).count("SF Pro Display, Inter"), 2)
        self.assertIn("    rounding = -1\n", self.styled(None))
        self.assertIn("    size = 300, 50\n", self.styled(None))
        for line in ("brightness = 0.55", "vibrancy = 0.17", "blur_passes = 0", "dots_rounding = -1",
                     "font_family = Sans", "check_color = rgba(cc8822ff)",
                     "fail_color = rgba(cc2222ff)"):
            self.assertIn(f"    {line}\n", self.styled(None))

    def test_is_idempotent(self):
        t = theme.Theme("fixture", json.loads(json.dumps(FIXTURE_THEME)))
        once = theme.rewrite_hyprlock(self.config(), t)
        self.assertEqual(once, theme.rewrite_hyprlock(once, t))

    def test_a_config_missing_a_colour_key_is_refused(self):
        t = theme.Theme("fixture", json.loads(json.dumps(FIXTURE_THEME)))
        with self.assertRaises(ZenixError) as caught:
            theme.rewrite_hyprlock("background {\n    color = rgba(0,0,0,1.0)\n}\n", t)
        self.assertIn("out of sync", str(caught.exception))


class LoadTheme(RepoCase):
    def test_loads_every_section(self):
        t = theme.load(self.repo, "fixture")
        for section in theme.Theme.SECTIONS:
            self.assertTrue(hasattr(t, section), section)

    def test_names_lists_the_directory(self):
        make_theme(self.root, "other")
        self.assertEqual(theme.names(self.repo), ["fixture", "other"])

    def test_an_unknown_theme_names_what_is_available(self):
        with self.assertRaises(ZenixError) as caught:
            theme.load(self.repo, "nope")
        self.assertIn("fixture", str(caught.exception))

    def test_a_truncated_section_is_refused(self):
        data = json.loads(json.dumps(FIXTURE_THEME))
        del data["desktop"]
        (self.root / "themes" / "broken.json").write_text(json.dumps(data))
        with self.assertRaises(ZenixError) as caught:
            theme.load(self.repo, "broken")
        self.assertIn("desktop", str(caught.exception))

    def test_invalid_json_says_so(self):
        (self.root / "themes" / "bad.json").write_text("{not json")
        with self.assertRaises(ZenixError) as caught:
            theme.load(self.repo, "bad")
        self.assertIn("not valid JSON", str(caught.exception))

    def test_a_missing_role_names_the_theme_and_the_path(self):
        t = theme.load(self.repo, "fixture")
        with self.assertRaises(ZenixError) as caught:
            t["editor.nonexistent"]
        self.assertIn("fixture", str(caught.exception))
        self.assertIn("editor.nonexistent", str(caught.exception))


class Renderers(RepoCase):
    def theme(self):
        return theme.load(self.repo, "fixture")

    def test_every_generated_file_ends_in_exactly_one_newline(self):
        for path, text in theme.plan(self.theme(), self.repo).items():
            with self.subTest(path=path.name):
                self.assertTrue(text.endswith("\n"))
                self.assertFalse(text.endswith("\n\n"))

    def test_ghostty_writes_all_sixteen_slots(self):
        out = theme.render_ghostty_theme(self.theme())
        for i, colour in enumerate(FIXTURE_THEME["terminal"]["palette"]):
            self.assertIn(f"palette = {i}={colour}", out)

    def test_btop_paints_its_own_background(self):
        # It used to leave main_bg empty so the meters sat on ghostty's
        # translucency; the terminal is opaque now, so btop fills it itself.
        out = theme.render_btop_theme(self.theme())
        self.assertIn(f'theme[main_bg]="{FIXTURE_THEME["editor"]["bg"]}"', out)
        self.assertNotIn('theme[main_bg]=""', out)

    def test_fzf_does_not_inherit_the_terminal_background(self):
        out = theme.rewrite_fzf(
            "# >>> zenix theme <<<\nold\n# >>> end zenix theme <<<\n", self.theme()
        )
        self.assertNotIn("bg:-1", out)
        self.assertNotIn("gutter:-1", out)
        self.assertNotIn("preview-bg:-1", out)
        self.assertIn(f"bg:{FIXTURE_THEME['editor']['bg']}", out)

    def test_btop_shares_its_meter_colours_with_the_bar(self):
        # The README's rule: the meter you click and the box it opens are the
        # same colour.
        out = theme.render_btop_theme(self.theme())
        self.assertIn(f'theme[cpu_start]="{FIXTURE_THEME["desktop"]["status_good"]}"', out)
        self.assertIn(f'theme[cpu_end]="{FIXTURE_THEME["desktop"]["status_bad"]}"', out)

    def test_btop_reuses_one_ramp_for_free_and_download(self):
        out = theme.render_btop_theme(self.theme())
        ramp = FIXTURE_THEME["btop_ramps"]["green"]
        self.assertIn(f'theme[free_end]="{ramp[2]}"', out)
        self.assertIn(f'theme[download_end]="{ramp[2]}"', out)

    def test_the_nvim_palette_carries_the_light_or_dark_flag(self):
        out = theme.render_nvim_palette(self.theme())
        self.assertIn('background = "dark",', out)

    def test_the_nvim_palette_includes_the_roles_init_lua_needs(self):
        out = theme.render_nvim_palette(self.theme())
        for role in ("indent_marker", "backdrop", "comment", "diff_add"):
            self.assertIn(f"  {role} = ", out)

    def test_color_qml_spells_translucent_roles_with_their_alpha(self):
        out = theme.render_shell_theme(self.theme())
        self.assertIn(f'background: "{FIXTURE_THEME["desktop"]["card"]}"', out)

    def test_color_qml_exposes_the_whole_wash_ladder(self):
        out = theme.render_shell_theme(self.theme())
        for name in ("washFaint", "washDim", "washSoft", "wash", "washBorder",
                     "washHover", "washStrong", "washBold"):
            self.assertIn(f"property color {name}:", out)

    def test_no_color_qml_property_reads_as_a_signal_handler(self):
        out = theme.render_shell_theme(self.theme())
        names = re.findall(r"property color (\w+):", out)
        self.assertTrue(names)
        for name in names:
            self.assertIsNone(re.match(r"on[A-Z]", name), name)

    def test_the_qt_scheme_has_twenty_one_roles_in_three_groups(self):
        out = theme.render_qt6ct_colors(self.theme())
        for group in ("active_colors", "disabled_colors", "inactive_colors"):
            line = next(ln for ln in out.splitlines() if ln.startswith(group))
            self.assertEqual(len(line.split("=", 1)[1].split(",")), 21, group)

    def test_a_stock_qt_scheme_is_used_verbatim_and_generates_no_file(self):
        make_theme(self.root, "stock")
        path = self.root / "themes" / "stock.json"
        data = json.loads(path.read_text())
        data["apps"]["qt_scheme"] = "/usr/share/qt6ct/colors/darker.conf"
        path.write_text(json.dumps(data))
        t = theme.load(self.repo, "stock")
        self.assertFalse(theme.generates_qt_colors(t))
        self.assertEqual(theme.qt_scheme_path(t), "/usr/share/qt6ct/colors/darker.conf")

    def test_a_generated_qt_scheme_is_named_with_a_home_placeholder(self):
        # qt6ct resolves the path absolutely and expands nothing, so a real
        # path here would bake one machine's username into the repo.
        t = self.theme()
        self.assertTrue(theme.qt_scheme_path(t).startswith(theme.HOME_PLACEHOLDER))
        self.assertNotIn(str(Path.home()), theme.qt_scheme_path(t))

    def test_a_missing_optional_surface_is_skipped_not_fatal(self):
        # grub/ and sddm/ are optional parts of the setup.
        files = theme.plan(self.theme(), self.repo)
        self.assertFalse(any("grub" in str(p) for p in files))


WAYBAR_CSS = (
    "/* >>> zenix theme <<< */\nold\n/* >>> end zenix theme <<< */\n"
    "/* >>> zenix style <<< */\n/* >>> end zenix style <<< */\n"
)
WAYBAR_JSONC = """{
  "height": 36,
  "clock": {
    "format": "{:%a %d %b   %H:%M}",
    "calendar": {
      "format": {
        "months": "<span color='#000000'><b>{}</b></span>",
        "days": "<span color='#000000'>{}</span>",
        "weeks": "<span color='#000000'>W{}</span>",
        "weekdays": "<span color='#000000'><b>{}</b></span>",
        "today": "<span color='#000000'><b>{}</b></span>"
      }
    }
  }
}
"""


class WaybarBar(RepoCase):
    def theme(self):
        return theme.load(self.repo, "fixture")

    def test_bar_background_is_the_surface_at_the_configured_opacity(self):
        out = theme.rewrite_waybar_css(WAYBAR_CSS, self.theme(), {"opacity": 1.0})
        self.assertIn("@define-color bar-bg rgba(72, 56, 56, 1.0);", out)

    def test_bar_opacity_defaults_to_seventy_percent(self):
        out = theme.rewrite_waybar_css(WAYBAR_CSS, self.theme())
        self.assertIn("@define-color bar-bg rgba(72, 56, 56, 0.7);", out)

    def test_bar_opacity_is_clamped(self):
        out = theme.rewrite_waybar_css(WAYBAR_CSS, self.theme(), {"opacity": 3})
        self.assertIn("rgba(72, 56, 56, 1.0);", out)

    def test_bar_height_comes_from_config(self):
        out = theme.rewrite_waybar_config(WAYBAR_JSONC, self.theme(), {"height": 28})
        self.assertIn('"height": 28,', out)

    def test_theme_plan_keeps_the_configured_opacity(self):
        (self.root / "waybar").mkdir(exist_ok=True)
        (self.root / "waybar" / "waybar-style.css").write_text(WAYBAR_CSS)
        cfg = json.loads(self.repo.zenix_json.read_text())
        cfg["waybar"]["opacity"] = 0.85
        self.repo.zenix_json.write_text(json.dumps(cfg))
        files = theme.plan(self.theme(), self.repo)
        css = files[self.root / "waybar" / "waybar-style.css"]
        self.assertIn("@define-color bar-bg rgba(72, 56, 56, 0.85);", css)

    def test_local_override_of_opacity_wins(self):
        (self.root / "waybar").mkdir(exist_ok=True)
        (self.root / "waybar" / "waybar-style.css").write_text(WAYBAR_CSS)
        local = self.home / ".config" / "zenix" / "config.json"
        local.parent.mkdir(parents=True)
        local.write_text('{"waybar": {"opacity": 1}}')
        css = theme.plan(self.theme(), self.repo)[self.root / "waybar" / "waybar-style.css"]
        self.assertIn("rgba(72, 56, 56, 1.0);", css)


@real_only
class ShippedThemes(unittest.TestCase):
    """Invariants every theme in themes/ has to satisfy."""

    @classmethod
    def setUpClass(cls):
        cls._home = TemporaryDirectory()
        cls._home_patch = mock.patch.object(Path, "home", return_value=Path(cls._home.name))
        cls._home_patch.start()
        cls.repo = Repo(REAL)
        cls.names = theme.names(cls.repo)
        cls.themes = {n: theme.load(cls.repo, n) for n in cls.names}
        cls.reference = cls.themes["xcode-zenix"]

    @classmethod
    def tearDownClass(cls):
        cls._home_patch.stop()
        cls._home.cleanup()

    def test_every_shipped_theme_is_present(self):
        self.assertEqual(
            set(self.names),
            {"xcode-zenix", "catppuccin-mocha", "catppuccin-macchiato",
             "catppuccin-frappe", "catppuccin-latte", "tokyonight-night",
             "tokyonight-storm", "nord", "zenix-bw"},
        )

    def test_generated_theme_files_match_their_generator(self):
        import subprocess
        import sys
        proc = subprocess.run(
            [sys.executable, str(REAL / "themes" / "make-themes.py"), "--check"],
            capture_output=True, text=True,
        )
        self.assertEqual(proc.returncode, 0, proc.stdout + proc.stderr)

    def test_every_theme_declares_exactly_the_same_roles(self):
        # Set equality both ways: a missing role leaves a surface on the old
        # palette, and a typo'd extra one is silently never read.
        for name, t in self.themes.items():
            for section in theme.Theme.SECTIONS:
                want, got = getattr(self.reference, section), getattr(t, section)
                if not isinstance(want, dict):
                    continue
                with self.subTest(theme=name, section=section):
                    self.assertEqual(set(want), set(got))

    def test_every_colour_is_a_hex_or_a_spelling_the_target_understands(self):
        import re
        ok = re.compile(r"^(#[0-9a-f]{6}|#[0-9a-f]{8}|##[0-9a-f]{6}|"
                        r"rgba\([0-9a-f]{8}\)|rgba\(\d+, \d+, \d+, [\d.]+\)|"
                        r"0x[0-9a-f]{8})$")
        for name, t in self.themes.items():
            for section in theme.Theme.SECTIONS:
                values = getattr(t, section)
                if section in ("meta", "apps") or not isinstance(values, dict):
                    continue
                for key, value in values.items():
                    if key.startswith("_"):
                        continue
                    for v in (value if isinstance(value, list) else [value]):
                        with self.subTest(theme=name, key=f"{section}.{key}"):
                            self.assertRegex(v, ok)

    def test_the_bar_and_btop_agree_on_the_meter_colours(self):
        for name, t in self.themes.items():
            if t.style["btop"]["cpu"] is not None:
                continue
            with self.subTest(theme=name):
                self.assertEqual(t.btop_ramps["accent"][2], t.desktop["accent"])
                self.assertEqual(t.btop_ramps["green"][2], t.desktop["status_good"])

    def test_the_editor_colour_aliases_hold(self):
        for name, t in self.themes.items():
            with self.subTest(theme=name):
                self.assertEqual(t.editor["red"], t.editor["salmon"])
                self.assertEqual(t.editor["yellow"], t.editor["sand"])
                self.assertEqual(t.editor["blue"], t.editor["cyan"])

    def test_the_accent_is_legible_under_whatever_sits_on_it(self):
        """The trap: Sonoma's accent is dark and carries white, blue cannot.

        3:1 rather than 4.5:1 because everything that sits on an accent fill
        here is a bold glyph at bar size -- waybar's workspace number, the
        greeter's highlighted row -- which is WCAG's large-text case. The
        threshold still separates cleanly: the shipped themes measure 3.65
        (xcode-zenix), 4.34 (latte) and 8.9 (the dark flavours), while leaving
        `on_accent` white over a Catppuccin blue -- the mistake this guards
        against -- measures 2.1 to 2.3.
        """
        for name, t in self.themes.items():
            with self.subTest(theme=name):
                self.assertGreaterEqual(
                    contrast(t.desktop["accent"], t.desktop["on_accent"]), 3.0
                )

    def test_body_text_is_legible_on_its_own_background(self):
        for name, t in self.themes.items():
            with self.subTest(theme=name):
                self.assertGreaterEqual(contrast(t.editor["bg"], t.editor["fg"]), 7.0)
                self.assertGreaterEqual(
                    contrast(t.desktop["surface"], t.desktop["foreground"]), 4.5
                )

    def test_light_and_dark_are_declared_consistently(self):
        for name, t in self.themes.items():
            with self.subTest(theme=name):
                self.assertIn(t.meta["background"], ("dark", "light"))
                # A theme that calls itself dark but has a light base would
                # send nvim's `background` and the gsettings colour scheme the
                # wrong way round.
                lum = luminance(t.editor["bg"])
                self.assertEqual(t.is_dark, lum < 0.5)

    def test_every_theme_renders_every_surface(self):
        for name, t in self.themes.items():
            with self.subTest(theme=name):
                files = theme.plan(t, self.repo)
                self.assertGreater(len(files), 15)

    def test_the_committed_configs_match_what_the_generator_writes(self):
        """The headline guard: selecting a theme is a no-op when it is current.

        If this fails, either someone hand-edited a generated file or a
        renderer drifted -- and `zenix theme set` would quietly revert them.
        """
        name = json.loads(self.repo.zenix_json.read_text())["theme"]
        self.assertIn(name, self.names)
        for path, text in theme.plan(self.themes[name], self.repo).items():
            with self.subTest(path=str(path.relative_to(REAL))):
                self.assertTrue(path.is_file())
                self.assertEqual(path.read_text(), text)


WOFI_WITH_BLOCKS = (
    "/* >>> zenix theme <<< */\n"
    "/* >>> end zenix theme <<< */\n"
    "window { border-radius: 12px; }\n"
    "/* >>> zenix style <<< */\n"
    "/* >>> end zenix style <<< */\n"
)

GHOSTTY_WITH_BLOCK = (
    "theme = fixture\n"
    "font-family = ZedMono Nerd Font\n"
    "# >>> zenix style <<<\n"
    "# >>> end zenix style <<<\n"
)


def style_block(text: str, opener: str, closer: str) -> str:
    start = text.index(opener) + len(opener)
    return text[start:text.index(closer)]


class ThemeStyle(RepoCase):
    def styled(self, style: dict, name: str = "styled") -> None:
        path = make_theme(self.root, name)
        data = json.loads(path.read_text())
        data["style"] = style
        path.write_text(json.dumps(data))

    def test_a_theme_without_style_gets_the_defaults(self):
        t = theme.load(self.repo, "fixture")
        self.assertEqual(t.style["radius"]["window"], 12)
        self.assertEqual(t.style["fonts"]["mono"], "ZedMono Nerd Font")

    def test_style_overrides_merge_key_by_key(self):
        self.styled({"radius": {"window": 0}})
        t = theme.load(self.repo, "styled")
        self.assertEqual(t.style["radius"]["window"], 0)
        self.assertEqual(t.style["radius"]["row"], 8)

    def test_the_defaults_are_not_shared_between_themes(self):
        self.styled({"radius": {"window": 0}})
        theme.load(self.repo, "styled")
        self.assertEqual(theme.load(self.repo, "fixture").style["radius"]["window"], 12)

    def test_switching_back_empties_every_style_block(self):
        self.styled({"radius": {"window": 0}})
        frag = self.root / "themes" / "styled"
        frag.mkdir()
        (frag / "wofi.css").write_text("window { border-radius: 0; }\n")
        (frag / "ghostty.conf").write_text('font-family = ""\n')
        (self.root / "wofi").mkdir()
        (self.root / "wofi" / "style.css").write_text(WOFI_WITH_BLOCKS)
        (self.root / "ghostty").mkdir()
        (self.root / "ghostty" / "config.ghostty").write_text(GHOSTTY_WITH_BLOCK)

        styled = theme.rewritten_files(theme.load(self.repo, "styled"), self.repo)
        for path, text in styled.items():
            path.write_text(text)
        back = theme.rewritten_files(theme.load(self.repo, "fixture"), self.repo)

        wofi = back[self.root / "wofi" / "style.css"]
        ghostty = back[self.root / "ghostty" / "config.ghostty"]
        self.assertEqual(
            style_block(wofi, "/* >>> zenix style <<< */", "/* >>> end zenix style <<< */"), "\n"
        )
        self.assertEqual(
            style_block(ghostty, "# >>> zenix style <<<", "# >>> end zenix style <<<"), "\n"
        )


class OverlayFragments(RepoCase):
    def setUp(self) -> None:
        super().setUp()
        (self.root / "wofi").mkdir()
        (self.root / "wofi" / "style.css").write_text(WOFI_WITH_BLOCKS)

    def wofi(self) -> str:
        t = theme.load(self.repo, "fixture")
        return theme.rewritten_files(t, self.repo)[self.root / "wofi" / "style.css"]

    def test_a_missing_fragment_renders_an_empty_block(self):
        self.assertIn(
            "/* >>> zenix style <<< */\n/* >>> end zenix style <<< */\n", self.wofi()
        )

    def test_a_fragment_lands_between_the_markers(self):
        frag = self.root / "themes" / "fixture"
        frag.mkdir()
        (frag / "wofi.css").write_text("window { border-radius: 0; }\n")
        out = self.wofi()
        self.assertIn(
            "/* >>> zenix style <<< */\nwindow { border-radius: 0; }\n"
            "/* >>> end zenix style <<< */",
            out,
        )
        self.assertIn("@define-color wofi-bg", out)
        self.assertIn("window { border-radius: 12px; }", out)

    def test_overlay_reads_the_fragment_without_its_trailing_newline(self):
        frag = self.root / "themes" / "fixture"
        frag.mkdir()
        (frag / "x.conf").write_text("a = 1\n")
        t = theme.load(self.repo, "fixture")
        self.assertEqual(theme.overlay(t, self.repo, "x.conf"), "a = 1")
        self.assertEqual(theme.overlay(t, self.repo, "missing.conf"), "")

    def test_fzf_and_tmux_are_style_targets(self):
        self.assertIn((("fzf", "fzfrc"), "hash", "fzfrc"), theme.STYLE_OVERLAYS)
        self.assertIn((("tmux", "tmux.conf"), "hash", "tmux.conf"), theme.STYLE_OVERLAYS)

    def test_gtk_overrides_are_a_style_target(self):
        self.assertIn((("gtk", "zenix.css"), "css", "gtk.css"), theme.STYLE_OVERLAYS)

    def test_a_file_without_style_markers_is_refused(self):
        (self.root / "wofi" / "style.css").write_text(
            "/* >>> zenix theme <<< */\n/* >>> end zenix theme <<< */\n"
        )
        with self.assertRaises(ZenixError) as caught:
            self.wofi()
        self.assertIn("zenix style", str(caught.exception))


class HyprlockStyleBlock(unittest.TestCase):
    def test_hyprlock_colour_rewrite_ignores_labels_inside_the_style_block(self):
        base = RewriteHyprlock().config()
        text = (
            base
            + "# >>> zenix style <<<\n"
            + "label {\n    color = rgba(ffffffff)\n}\n"
            + "# >>> end zenix style <<<\n"
        )
        t = theme.Theme("fixture", json.loads(json.dumps(FIXTURE_THEME)))
        out = theme.rewrite_hyprlock(text, t)
        self.assertIn("label {\n    color = rgba(ffffffff)\n}\n# >>> end zenix style <<<", out)


class WaybarClockStyle(unittest.TestCase):
    def rewrite(self, style: dict | None) -> str:
        data = json.loads(json.dumps(FIXTURE_THEME))
        if style is not None:
            data["style"] = style
        return theme.rewrite_waybar_config(WAYBAR_JSONC, theme.Theme("fixture", data))

    def test_the_default_clock_format_is_kept(self):
        self.assertIn('"format": "{:%a %d %b   %H:%M}",', self.rewrite(None))

    def test_a_theme_can_set_the_clock_format(self):
        fmt = "<span font_family='Instrument Serif'>{:%B %d}</span> {:%H:%M}"
        out = self.rewrite({"waybar": {"clock_format": fmt}})
        self.assertIn(f'"format": "{fmt}",', out)
        self.assertIn('"months": "<span color=', out)


WOFI_CONFIG = (
    "show=drun\n"
    "prompt=Search\n"
    "\n"
    "width=680\n"
    "height=410\n"
    "location=center\n"
    "columns=1\n"
    "line_wrap=off\n"
    "\n"
    "allow_images=true\n"
    "image_size=32\n"
)


class WofiLayout(unittest.TestCase):
    def rewrite(self, style: dict | None) -> str:
        data = json.loads(json.dumps(FIXTURE_THEME))
        if style is not None:
            data["style"] = style
        return theme.rewrite_wofi_config(WOFI_CONFIG, theme.Theme("fixture", data))

    def test_the_defaults_keep_todays_launcher(self):
        self.assertEqual(self.rewrite(None), WOFI_CONFIG)

    def test_no_offset_is_written_because_it_breaks_centring(self):
        self.assertNotIn("yoffset", json.dumps(theme.DEFAULT_STYLE["wofi"]))

    def test_a_theme_can_move_and_grid_the_launcher(self):
        out = self.rewrite({"wofi": {"location": "top", "width": 720, "height": 300,
                                     "columns": 3, "image_size": 40}})
        for line in ("location=top", "width=720", "height=300", "columns=3",
                     "image_size=40"):
            self.assertIn(line + "\n", out)
        self.assertIn("show=drun\n", out)


class BtopStyle(unittest.TestCase):
    def render(self, style: dict | None) -> str:
        data = json.loads(json.dumps(FIXTURE_THEME))
        if style is not None:
            data["style"] = style
        return theme.render_btop_theme(theme.Theme("fixture", data))

    def test_cpu_and_temp_follow_the_status_colours_by_default(self):
        d = FIXTURE_THEME["desktop"]
        out = self.render(None)
        self.assertIn(f'theme[cpu_start]="{d["status_good"]}"', out)
        self.assertIn(f'theme[temp_start]="{d["accent"]}"', out)

    def test_a_theme_can_give_btop_its_own_cpu_and_temp_ramps(self):
        out = self.render({"btop": {"cpu": ["#000001", "#000002", "#000003"],
                                    "temp": ["#000004", "#000005", "#000006"]}})
        self.assertIn('theme[cpu_start]="#000001"', out)
        self.assertIn('theme[cpu_end]="#000003"', out)
        self.assertIn('theme[temp_mid]="#000005"', out)


class HyprlandStyle(RepoCase):
    def rewrite(self, style: dict | None) -> str:
        data = json.loads(json.dumps(FIXTURE_THEME))
        if style is not None:
            data["style"] = style
        return theme.rewrite_hyprland_lua(self.lua(), theme.Theme("fixture", data))

    def test_hyprland_takes_rounding_border_and_blur_from_style(self):
        out = self.rewrite({"radius": {"window": 0}, "border": {"window": 1},
                            "blur": {"size": 10, "vibrancy": 0}})
        self.assertIn("\t\trounding = 0,\n", out)
        self.assertIn("\t\tborder_size = 1,\n", out)
        self.assertIn("\t\t\tsize = 10,\n", out)
        self.assertIn("\t\t\tvibrancy = 0,\n", out)
        self.assertIn("\t\t\tpasses = 3,\n", out)
        self.assertIn("\t\trounding_power = 2,\n", out)

    def test_no_style_leaves_the_shape_lines_as_they_are(self):
        out = self.rewrite(None)
        for line in ("\t\trounding = 12,", "\t\tborder_size = 2,", "\t\t\tsize = 8,",
                     "\t\t\tpasses = 3,", "\t\t\tvibrancy = 0.22,"):
            self.assertIn(line + "\n", out)


@real_only
class ZenixBwFragments(unittest.TestCase):
    def test_ghostty_style_block_resets_the_font_list(self):
        repo = Repo(REAL)
        t = theme.load(repo, "zenix-bw")
        body = theme.overlay(t, repo, "ghostty.conf").splitlines()
        self.assertEqual(body[0], 'font-family = ""')
        self.assertIn(f'font-family = "{t.style["fonts"]["mono"]}"', body)


GRUB_TXT = (
    'desktop-color: "#000000"\n'
    'message-color: "#000000"\n'
    'message-bg-color: "#000000"\n'
    '+ boot_menu {\n'
    '    item_color          = "#000000"\n'
    '    selected_item_color = "#000000"\n'
    '}\n'
    '+ progress_bar {\n'
    '    bg_color     = "#000000"\n'
    '    fg_color     = "#000000"\n'
    '    border_color = "#000000"\n'
    '}\n'
)


class GrubLayout(RepoCase):
    def setUp(self) -> None:
        super().setUp()
        for name in ("theme", "theme-bw"):
            (self.root / "grub" / name).mkdir(parents=True)
            (self.root / "grub" / name / "theme.txt").write_text(GRUB_TXT)

    def files(self, style: dict | None) -> dict:
        path = make_theme(self.root, "probe")
        if style is not None:
            data = json.loads(path.read_text())
            data["style"] = style
            path.write_text(json.dumps(data))
        return theme.rewritten_files(theme.load(self.repo, "probe"), self.repo)

    def test_grub_rewrite_targets_the_layout_dir(self):
        files = self.files({"grub": {"layout": "framed"}})
        self.assertIn(self.root / "grub" / "theme-bw" / "theme.txt", files)
        self.assertNotIn(self.root / "grub" / "theme" / "theme.txt", files)

    def test_the_default_layout_keeps_the_original_dir(self):
        files = self.files(None)
        self.assertIn(self.root / "grub" / "theme" / "theme.txt", files)
        self.assertNotIn(self.root / "grub" / "theme-bw" / "theme.txt", files)

    def test_grub_theme_dir_names_the_layout(self):
        make_theme(self.root, "probe")
        t = theme.load(self.repo, "probe")
        self.assertEqual(theme.grub_theme_dir(t, self.repo), self.root / "grub" / "theme")


def luminance(colour: str) -> float:
    def channel(v: int) -> float:
        s = v / 255
        return s / 12.92 if s <= 0.03928 else ((s + 0.055) / 1.055) ** 2.4

    h = colour.lstrip("#")
    if len(h) == 8:
        h = h[2:]
    r, g, b = (channel(int(h[i:i + 2], 16)) for i in (0, 2, 4))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a: str, b: str) -> float:
    la, lb = luminance(a), luminance(b)
    lo, hi = sorted((la, lb))
    return (hi + 0.05) / (lo + 0.05)


if __name__ == "__main__":
    unittest.main()


class ShellTheme(unittest.TestCase):
    def render(self, style: dict | None) -> str:
        data = json.loads(json.dumps(FIXTURE_THEME))
        if style is not None:
            data["style"] = style
        return theme.render_shell_theme(theme.Theme("fixture", data))

    def test_shell_theme_exports_radius_and_fonts(self):
        out = self.render({
            "radius": {"panel": 0, "row": 0},
            "fonts": {"ui": "Instrument Sans", "display": "Instrument Sans",
                      "display_stretch": 75, "accent_italic": True,
                      "accent": "Instrument Serif", "mono": "MartianMono Nerd Font Mono"},
        })
        self.assertIn("readonly property int displayStretch: 75\n", out)
        self.assertIn("readonly property bool accentItalic: true\n", out)
        self.assertIn("readonly property int radius: 0\n", out)
        self.assertIn("readonly property int rowRadius: 0\n", out)
        self.assertIn('readonly property string fontFamily: "Instrument Sans"\n', out)
        self.assertIn('readonly property string fontDisplay: "Instrument Sans"\n', out)
        self.assertIn('readonly property string fontAccent: "Instrument Serif"\n', out)
        self.assertIn('readonly property string fontMono: "MartianMono Nerd Font Mono"\n', out)

    def test_shell_theme_exports_the_hud_flag(self):
        self.assertIn("readonly property bool hud: false\n", self.render(None))
        self.assertIn("readonly property bool hud: true\n", self.render({"shell": {"hud": True}}))

    def test_display_and_accent_fonts_keep_a_fallback_chain(self):
        out = self.render(None)
        self.assertIn('readonly property string fontDisplay: "SF Pro Display, Inter, Noto Sans, sans-serif"\n', out)
        self.assertIn('readonly property string fontAccent: "SF Pro Display, Inter, Noto Sans, sans-serif"\n', out)

    def test_shell_theme_defaults_reproduce_the_old_style(self):
        out = self.render(None)
        self.assertIn("readonly property int displayStretch: 100\n", out)
        self.assertIn("readonly property bool accentItalic: false\n", out)
        self.assertIn("readonly property int radius: 14\n", out)
        self.assertIn("readonly property int rowRadius: 8\n", out)
        self.assertIn('readonly property string fontFamily: "SF Pro Display, Inter, Noto Sans, sans-serif"\n', out)
        self.assertIn(
            'readonly property string fontMono: "ZedMono Nerd Font, JetBrainsMono Nerd Font, monospace"\n',
            out,
        )

    def test_shell_theme_has_an_opaque_surface(self):
        t = theme.Theme("fixture", json.loads(json.dumps(FIXTURE_THEME)))
        self.assertIn('readonly property color surface: "#ff483838"', theme.render_shell_theme(t))
