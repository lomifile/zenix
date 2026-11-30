from __future__ import annotations

import json
from pathlib import Path

from zenix import notch
from zenix.config import Config, dump_json, read_json
from zenix.console import die, header, ok
from zenix.context import which

INCLUDE_RELPATH = Path(".config") / "waybar" / "zenix-modules.json"
STYLE_RELPATH = Path(".config") / "waybar" / "zenix-notch.css"
CANONICAL_RELPATH = Path("waybar") / "modules.json"


def add_parser(sub) -> None:
    p = sub.add_parser("notch", help="the macOS-style notch over waybar's center")
    actions = p.add_subparsers(dest="action", required=True)
    for name, text in (
        ("on", "turn the notch on and hand it the absorbed waybar modules"),
        ("off", "turn the notch off and give the modules back to waybar"),
        ("toggle", "flip between on and off"),
        ("apply", "rewrite waybar's module layout from the current config"),
    ):
        a = actions.add_parser(name, help=text)
        a.add_argument("--quiet", action="store_true", help="print nothing on success")
        a.set_defaults(fn=cmd_action)
    s = actions.add_parser("status", help="show whether the notch is on")
    s.add_argument("--waybar", action="store_true", help="print the waybar module JSON")
    s.set_defaults(fn=cmd_status)


def include_path() -> Path:
    return Path.home() / INCLUDE_RELPATH


def apply(ctx, repo, *, quiet: bool = False) -> Path:
    canonical_path = repo.root / CANONICAL_RELPATH
    if not canonical_path.is_file():
        die(f"{canonical_path}: missing; it holds waybar's module layout")
    settings = notch.settings(Config.load(repo))
    target = include_path()
    ctx.write(target, dump_json(notch.waybar_layout(read_json(canonical_path), settings)))
    ctx.write(Path.home() / STYLE_RELPATH, notch.waybar_css(settings))
    if not quiet:
        ok(f"{target}: notch {'on' if settings['enabled'] else 'off'}")
    if ctx.apply and which("pkill"):
        ctx.run(["pkill", "-SIGUSR2", "waybar"])
    return target


def cmd_action(ctx, repo, args) -> None:
    if args.action != "apply":
        cfg = Config.load(repo)
        current = notch.settings(cfg)["enabled"]
        wanted = {"on": True, "off": False, "toggle": not current}[args.action]
        cfg.set(ctx, "notch.enabled", wanted, local=True)
    apply(ctx, repo, quiet=args.quiet)


def cmd_status(ctx, repo, args) -> None:
    settings = notch.settings(Config.load(repo))
    if args.waybar:
        print(json.dumps(notch.waybar_status(settings), ensure_ascii=False))
        return
    header("zenix notch")
    print(f"    enabled   {settings['enabled']}")
    print(f"    absorbed  {', '.join(settings['absorb']) or '-'}")
    print(f"    include   {include_path()}")
