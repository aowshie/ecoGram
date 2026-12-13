import re
import shutil
import struct
from pathlib import Path

from .config import branding
from .paths import BRANDING
from .shell import run

ICON_SOURCES = BRANDING / "Icon"
COMPOSER_LAYERS = ("plane.svg", "braces.svg")
ALTERNATE_ICONS = {
    "EcoDark": "dark.svg",
    "EcoLight": "light.svg",
    "EcoBlue": "blue.svg",
    "EcoMidnight": "midnight.svg",
    "EcoGold": "gold.svg",
    "EcoDarkPlain": "dark-plain.svg",
    "EcoLightPlain": "light-plain.svg",
    "EcoBluePlain": "blue-plain.svg",
    "EcoMidnightPlain": "midnight-plain.svg",
    "EcoGoldPlain": "gold-plain.svg",
}
# File name suffixes and pixel sizes, named like upstream .alticon folders: iPhone, iPad, iPad Pro.
ALTERNATE_SIZES = {"@2x": 120, "@3x": 180, "Ipad": 76, "Ipad@2x": 152, "LargeIpad@2x": 167}
LOCATION_ALWAYS_KEY = "    <key>NSLocationAlwaysUsageDescription</key>\n"
LOCATION_BOTH_KEY = "NSLocationAlwaysAndWhenInUseUsageDescription"
INTRO_DIRECTORIES = ("Telegram/Telegram-iOS/Resources/intro", "submodules/RMIntro/Sources/platform/ios/Resources")
INTRO_LOGO = "telegram_sphere@2x.png"
INTRO_OVERLAY = "telegram_plane1@2x.png"
INTRO_CORNER_RATIO = 0.2237
UPSTREAM_NAME = re.compile(r"(?<![\w.])Telegram(?![\w'])(?! iOS)")
APP_BADGE_SOURCE = BRANDING / "AppBadge" / "ecoBadge.png"
APP_BADGE_TARGET = "submodules/TelegramUI/Images.xcassets/Components/AppBadge.imageset/AppBadge@3x.png"
STRING_VALUE = re.compile(r"(<string>)([^<]*)(</string>)")
STRINGS_ENTRY = re.compile(r'^(\s*"[^"]+"\s*=\s*")(.*)(";\s*)$', re.MULTILINE)
# The intro screen before login, which always reads the bundled English strings.
TOUR_ENTRY = re.compile(r'^(\s*"Tour\.[^"]+"\s*=\s*")(.*)(";\s*)$', re.MULTILINE)


def _replace_list(text: str, variable: str, values: list[str]) -> str:
    pattern = re.compile(rf"^{variable} = \[.*?\]", re.MULTILINE | re.DOTALL)
    if not pattern.search(text):
        raise RuntimeError(f"Telegram/BUILD no longer defines {variable}")
    rendered = ", ".join(f'"{value}"' for value in values)
    return pattern.sub(f"{variable} = [{rendered}]", text, count=1)


def _rename(text: str, pattern: re.Pattern, name: str) -> str:
    return pattern.sub(lambda m: m.group(1) + UPSTREAM_NAME.sub(name, m.group(2)) + m.group(3), text)


def _brand_build_file(tree: Path, name: str) -> None:
    build = tree / "Telegram/BUILD"
    text = build.read_text(encoding="utf-8")
    text = _replace_list(text, "alternate_icon_folders", list(ALTERNATE_ICONS))
    text = _replace_list(text, "composer_icon_folders", ["EcoGram"])
    text = _add_location_always_and_when_in_use(text)
    build.write_text(_rename(text, STRING_VALUE, name), encoding="utf-8")


def _add_location_always_and_when_in_use(text: str) -> str:
    """App Store Connect asks for this key (ITMS-90683); it reuses the NSLocationAlwaysUsageDescription text."""
    if LOCATION_BOTH_KEY in text:
        return text
    start = text.find(LOCATION_ALWAYS_KEY)
    end = text.find("</string>\n", start) + len("</string>\n") if start >= 0 else -1
    if start < 0 or end < len("</string>\n"):
        raise RuntimeError("Telegram/BUILD no longer defines NSLocationAlwaysUsageDescription")
    entry = text[start:end]
    return text[:end] + entry.replace("NSLocationAlwaysUsageDescription", LOCATION_BOTH_KEY) + text[end:]


def _brand_strings(tree: Path, name: str) -> None:
    for strings in (tree / "Telegram/Telegram-iOS").glob("*.lproj/InfoPlist.strings"):
        text = strings.read_text(encoding="utf-8")
        if UPSTREAM_NAME.search(text):
            strings.write_text(_rename(text, STRINGS_ENTRY, name), encoding="utf-8")
    for strings in (tree / "Telegram/Telegram-iOS").glob("*.lproj/Localizable.strings"):
        text = strings.read_text(encoding="utf-8")
        branded = _rename(text, TOUR_ENTRY, name)
        if branded != text:
            strings.write_text(branded, encoding="utf-8")


def _install_composer_icon(tree: Path) -> None:
    target = tree / "Telegram/Telegram-iOS/EcoGram.icon"
    if target.exists():
        shutil.rmtree(target)
    (target / "Assets").mkdir(parents=True)
    shutil.copyfile(ICON_SOURCES / "composer.json", target / "icon.json")
    for layer in COMPOSER_LAYERS:
        shutil.copyfile(ICON_SOURCES / layer, target / "Assets" / layer)


def _install_alternate_icons(tree: Path) -> None:
    for name, source in ALTERNATE_ICONS.items():
        target = tree / f"Telegram/Telegram-iOS/{name}.alticon"
        if target.exists():
            shutil.rmtree(target)
        target.mkdir(parents=True)
        for suffix, size in ALTERNATE_SIZES.items():
            run(["rsvg-convert", "--width", size, "--height", size, "--background-color", "black",
                 "--output", target / f"{name}{suffix}.png", ICON_SOURCES / source])


def _png_size(path: Path) -> tuple[int, int]:
    return struct.unpack(">II", path.read_bytes()[16:24])


def _svg_body(svg: str) -> str:
    start = svg.index(">", svg.index("<svg")) + 1
    return svg[start:svg.rindex("</svg>")]


def _render_svg(svg: str, size: tuple[int, int], target: Path) -> None:
    source = target.with_suffix(".svg")
    source.write_text(svg, encoding="utf-8")
    try:
        run(["rsvg-convert", "--width", size[0], "--height", size[1], "--output", target, source])
    finally:
        source.unlink()


def _install_intro(tree: Path) -> None:
    body = _svg_body((ICON_SOURCES / "dark.svg").read_text(encoding="utf-8"))
    radius = 1024 * INTRO_CORNER_RATIO
    logo = (
        '<svg width="1024" height="1024" viewBox="0 0 1024 1024" xmlns="http://www.w3.org/2000/svg">'
        f'<defs><clipPath id="ecogram-corners"><rect width="1024" height="1024" rx="{radius:.1f}"/></clipPath></defs>'
        f'<g clip-path="url(#ecogram-corners)">{body}</g></svg>'
    )
    for directory in INTRO_DIRECTORIES:
        logo_path = tree / directory / INTRO_LOGO
        overlay_path = tree / directory / INTRO_OVERLAY
        if not logo_path.exists() or not overlay_path.exists():
            raise RuntimeError(f"{directory} no longer has the intro logo images")
        _render_svg(logo, _png_size(logo_path), logo_path)
        width, height = _png_size(overlay_path)
        _render_svg(f'<svg width="{width}" height="{height}" xmlns="http://www.w3.org/2000/svg"/>', (width, height), overlay_path)


def _install_app_badge(tree: Path) -> None:
    if APP_BADGE_SOURCE.exists():
        shutil.copyfile(APP_BADGE_SOURCE, tree / APP_BADGE_TARGET)


def install(tree: Path) -> None:
    name = branding().display_name
    _brand_build_file(tree, name)
    _brand_strings(tree, name)
    _install_composer_icon(tree)
    _install_alternate_icons(tree)
    _install_intro(tree)
    _install_app_badge(tree)
