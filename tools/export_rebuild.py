"""Export the rebuild as a separate Web build with its referenced resources."""

import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

from cachebust import cachebust


ROOT = Path(__file__).resolve().parents[1]
SCENE = "scenes/rebuild.tscn"
URLS = re.compile(r'"res://([^"\r\n]+)"')


def stage_sources(stage: Path) -> None:
    project = (ROOT / "project.godot").read_text(encoding="utf-8")
    project = re.sub(r'^run/main_scene="[^"]+"', f'run/main_scene="res://{SCENE}"', project, flags=re.M)
    (stage / "project.godot").write_text(project, encoding="utf-8")
    pending = URLS.findall(project)
    staged: set[str] = set()
    while pending:
        name = pending.pop()
        if name in staged:
            continue
        source = (ROOT / name).resolve(strict=True)
        if not source.is_relative_to(ROOT):
            raise ValueError(f"Project resource must stay in the workspace: {name}")
        destination = stage / name
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, destination)
        staged.add(name)
        if source.suffix in {".gd", ".tscn", ".tres"}:
            pending.extend(URLS.findall(source.read_text(encoding="utf-8")))
    print(f"Staged {len(staged)} project resource files.", flush=True)


WEB_PRESET = (
    '[preset.0]\nname="Web"\nplatform="Web"\nrunnable=true\n'
    'custom_features="{features}"\n'
    'export_filter="all_resources"\ninclude_filter=""\nexclude_filter=""\n\n'
    '[preset.0.options]\nvariant/thread_support=false\nhtml/export_icon=true\n'
    'html/canvas_resize_policy=2\nhtml/focus_canvas_on_start=true\n'
)
WINDOWS_PRESET = (
    '[preset.0]\nname="Windows Desktop"\nplatform="Windows Desktop"\nrunnable=true\n'
    'custom_features=""\n'
    'export_filter="all_resources"\ninclude_filter=""\nexclude_filter=""\n\n'
    '[preset.0.options]\ncustom_template/debug=""\ncustom_template/release=""\n'
    'variant/extensions_support=false\nvariant/thread_support=false\n'
    'vram_texture_compression/for_desktop=true\nvram_texture_compression/for_mobile=false\n'
    'binary_format/architecture="x86_64"\ncodesign/enable=false\n'
    'application/modify_resources=true\napplication/icon="res://art/icon/release_icon.png"\n'
    'application/file_version="1.2.0"\napplication/product_version="1.2.0"\n'
    'application/company_name=""\napplication/product_name="Kana Run: Last Train Express"\n'
)


def export(godot: str, playtest: bool, windows: bool = False) -> None:
    build = (ROOT / "build" / "rebuild").resolve()
    if not build.is_relative_to(ROOT / "build"):
        raise ValueError("Staging directory must stay under this project's build directory.")
    web = build / ("windows" if windows else ("playtest-web" if playtest else "web"))
    web.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="source-", dir=build) as temporary:
        stage = Path(temporary)
        stage_sources(stage)
        features = "playtest" if playtest else ""
        preset = WINDOWS_PRESET if windows else WEB_PRESET.replace("{features}", features)
        (stage / "export_presets.cfg").write_text(preset, encoding="utf-8")
        run = [godot, "--headless", "--path", str(stage)]
        subprocess.run([*run, "--import"], check=True)
        if windows:
            subprocess.run([*run, "--export-release", "Windows Desktop", str(web / "KanaRun.exe")], check=True)
            print(f"KanaRun.exe {(web / 'KanaRun.exe').stat().st_size:,} bytes")
            return
        subprocess.run([*run, "--export-release", "Web", str(web / "index.html")], check=True)

    licenses = web / "licenses"
    licenses.mkdir(exist_ok=True)
    sources = (ROOT / "assets/fonts/OFL-NotoSansTC.txt", ROOT / "art/fonts/OFL-ZenMaruGothic.txt")
    for file in (*sources, *(ROOT / "docs/licenses").glob("Godot-*.txt")):
        shutil.copy2(file, licenses / file.name)
    version = cachebust(web)
    print(f"{version}  {(web / (version + '.pck')).stat().st_size:,} PCK bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get(
        "GODOT_BIN", "I:/Projects/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe"))
    parser.add_argument("--playtest", action="store_true", help="Export the optional first-player build separately.")
    parser.add_argument("--windows", action="store_true", help="Export the Windows desktop build instead of Web.")
    args = parser.parse_args()
    export(args.godot, args.playtest, args.windows)
