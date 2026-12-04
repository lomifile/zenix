"""Desktop and greeter wallpapers."""

from __future__ import annotations

import re
import shutil
import subprocess
from pathlib import Path

from zenix.config import Config
from zenix.console import die, dim, header, info, ok, paint, warn
from zenix.context import live_hypr_instance, which
from zenix.repo import GREETER_SUFFIXES, IMAGE_SUFFIXES

SDDM_THEME_DIR = Path("/usr/share/sddm/themes/zenix")
COVER_BOX = (5120, 2880)

DESKTOP_KEY = "wallpaper.desktop"
GREETER_KEY = "wallpaper.greeter"


def add_parser(sub) -> None:
    p = sub.add_parser("wallpaper", help="desktop and greeter wallpapers")
    actions = p.add_subparsers(dest="action", required=True)

    actions.add_parser("list", help="list assets/wallpaper/").set_defaults(fn=cmd_list)
    actions.add_parser("current", help="show the current choices").set_defaults(fn=cmd_current)

    s = actions.add_parser("set", help="set the wallpaper (name in assets/wallpaper/, or a path)")
    s.add_argument("name")
    s.add_argument("--greeter", action="store_true",
                   help="set the SDDM background instead of the desktop")
    s.set_defaults(fn=cmd_set)


def cmd_list(ctx, repo, args) -> None:
    header("Wallpapers in assets/wallpaper/")
    entries = repo.wallpapers()
    if not entries:
        warn("none found")
        return

    cfg = Config.load(repo)
    desktop = cfg.get(DESKTOP_KEY)
    greeter = cfg.get(GREETER_KEY)
    width = max(len(p.name) for p in entries)

    for p in entries:
        tags = []
        if p.name == desktop:
            tags.append(paint("32", "desktop"))
        if p.name == greeter:
            tags.append(paint("34", "greeter"))
        if p.suffix.lower() not in GREETER_SUFFIXES:
            tags.append(paint("2", "webp: desktop only"))
        size = p.stat().st_size / 1048576
        print(f"    {p.name:<{width}}  {size:6.1f} MB" + ("  " + " ".join(tags) if tags else ""))


def cmd_current(ctx, repo, args) -> None:
    header("Current wallpapers")
    cfg = Config.load(repo)
    info(f"desktop: {cfg.get(DESKTOP_KEY)}")
    info(f"greeter: {cfg.get(GREETER_KEY)}")


def resolve(repo, name: str, *, greeter: bool) -> Path:
    """Accept a name inside assets/wallpaper/, or a path to import."""
    inside = repo.wallpaper_dir / name
    if inside.is_file():
        chosen = inside
    else:
        outside = Path(name).expanduser()
        if not outside.is_file():
            die(f"no such wallpaper: {name} (try `zenix wallpaper list`)")
        chosen = outside

    suffix = chosen.suffix.lower()
    if suffix not in IMAGE_SUFFIXES:
        die(f"{chosen.name}: not an image this setup handles")
    if greeter and suffix not in GREETER_SUFFIXES:
        die(
            f"{chosen.name}: the greeter cannot show webp — Qt needs "
            "qt6-imageformats, which packages/pacman.txt omits"
        )
    return chosen


def import_into_repo(ctx, repo, src: Path) -> str:
    """Copy an outside image in, so a rebuild still has it."""
    if src.parent == repo.wallpaper_dir:
        return src.name

    dest = repo.wallpaper_dir / src.name
    if dest.exists():
        die(f"assets/wallpaper/{src.name} already exists; rename it or use it by name")
    if ctx.dry_run:
        dim(f"$ cp {src} {dest}")
    else:
        repo.wallpaper_dir.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dest)
    ok(f"imported {src.name} into assets/wallpaper/")
    return src.name


def cover_size(width: int, height: int, box: tuple[int, int] = COVER_BOX) -> tuple[int, int] | None:
    scale = max(box[0] / width, box[1] / height)
    if scale >= 1:
        return None
    return round(width * scale), round(height * scale)


def image_size(path: Path) -> tuple[int, int] | None:
    try:
        out = subprocess.run(["magick", "identify", "-format", "%w %h", f"{path}[0]"],
                             capture_output=True, text=True, timeout=30)
        width, height = out.stdout.split()
        return int(width), int(height)
    except (OSError, ValueError, subprocess.SubprocessError):
        return None


def write_live_copy(src: Path, dest: Path) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    size = image_size(src) if which("magick") else None
    target = cover_size(*size) if size else None
    if target:
        result = subprocess.run(["magick", str(src), "-resize", f"{target[0]}x{target[1]}!", str(dest)],
                                capture_output=True, text=True)
        if result.returncode == 0:
            ok(f"scaled {src.name} from {size[0]}x{size[1]} to {target[0]}x{target[1]} for the desktop")
            return
        warn(f"could not scale {src.name}; using it full size")
    shutil.copy2(src, dest)


def apply_desktop(ctx, repo, name: str) -> None:
    live = Path.home() / "Pictures" / "wallpaper" / name

    if not ctx.dry_run:
        source = repo.wallpaper_dir / name
        if source.is_file() and not live.exists():
            write_live_copy(source, live)

    conf = Path.home() / ".config" / "hypr" / "hyprpaper.conf"
    ctx.write(
        conf,
        "splash = false\nipc = on\n\n"
        f"wallpaper {{\n    monitor =\n    path = {live}\n    fit_mode = cover\n}}\n",
    )
    ok(f"{conf} updated")

    if not which("hyprctl"):
        info("hyprctl unavailable; the change lands at next login")
        return

    signature = live_hypr_instance()
    if signature is None and not ctx.dry_run:
        info("hyprland is not running; the change lands at next login")
        return

    env = {"HYPRLAND_INSTANCE_SIGNATURE": signature} if signature else None
    ctx.run(["pkill", "-x", "hyprpaper"])
    failed = ctx.run(["hyprctl", "dispatch", 'hl.dsp.exec_cmd("hyprpaper")'], env=env) != 0

    if failed:
        info("hyprpaper did not take the change; it lands at next login")
    else:
        ok("hyprpaper restarted")


def apply_greeter(ctx, src: Path) -> None:
    if SDDM_THEME_DIR.is_dir() or ctx.dry_run:
        # Always landed as background.png: theme.conf names that, and Qt
        # decodes by content rather than extension.
        ctx.run(["sudo", "install", "-m", "644", str(src),
                 str(SDDM_THEME_DIR / "background.png")])
        ok("greeter background installed")
    else:
        info(f"{SDDM_THEME_DIR} not present; run install.sh to deploy the theme")

    update_hyprlock(ctx, src.name)


def update_hyprlock(ctx, name: str) -> None:
    """hyprlock shows the greeter's image, so it has to follow the same choice.
    Without this the two drift apart the first time the greeter is changed."""
    conf = Path.home() / ".config" / "hypr" / "hyprlock.conf"
    if not conf.is_file():
        info("no ~/.config/hypr/hyprlock.conf yet; install.sh will generate it")
        return

    target = Path.home() / "Pictures" / "wallpaper" / name
    text = conf.read_text()
    new_text, count = re.subn(r"(?m)^(\s*)path\s*=.*$", rf"\1path = {target}", text, count=1)
    if not count:
        warn("hyprlock.conf has no path= line in its background block; not changed")
        return

    ctx.write(conf, new_text)
    ok(f"{conf} background -> {name}")


def cmd_set(ctx, repo, args) -> None:
    target = "greeter" if args.greeter else "desktop"
    header(f"Setting the {target} wallpaper")

    src = resolve(repo, args.name, greeter=args.greeter)
    name = import_into_repo(ctx, repo, src)
    if (repo.wallpaper_dir / name).is_file():
        src = repo.wallpaper_dir / name

    key = GREETER_KEY if args.greeter else DESKTOP_KEY
    Config.load(repo).set(ctx, key, name)
    ok(f"zenix.json: {key}={name}")

    if not ctx.apply:
        info("repo updated; the running system was left alone")
        return

    if args.greeter:
        apply_greeter(ctx, src)
    else:
        apply_desktop(ctx, repo, name)
