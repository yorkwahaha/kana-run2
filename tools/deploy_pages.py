"""Deploy both web builds to GitHub Pages.

Root of the site serves the rebuild (Last Train Express v1.2); the legacy
Night Station build is kept under /legacy/. The assembled staging tree in
build/pages-deploy is committed to the gh-pages branch and force-pushed.
"""
import argparse
import os
import shutil
import stat
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REBUILD_WEB = ROOT / "build" / "rebuild" / "web"
LEGACY_WEB = ROOT / "build" / "web"
STAGE = ROOT / "build" / "pages-deploy"
REMOTE = "https://github.com/yorkwahaha/kana-run2.git"
SITE = "https://yorkwahaha.github.io/kana-run2/"


def run(cmd, cwd=None, check=True):
    print("+", " ".join(str(c) for c in cmd), flush=True)
    return subprocess.run([str(c) for c in cmd], cwd=cwd, check=check)


def copy_build(src: Path, dst: Path) -> None:
    if not (src / "index.html").exists():
        raise SystemExit(f"missing web export at {src}")
    shutil.copytree(src, dst, dirs_exist_ok=True,
                    ignore=shutil.ignore_patterns(".git"))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--skip-export", action="store_true",
                        help="reuse existing build/rebuild/web and build/web exports")
    args = parser.parse_args()

    if not args.skip_export:
        run([sys.executable, ROOT / "tools" / "export_rebuild.py"])
        run(["cmd", "/c", "export-web.bat"], cwd=ROOT)

    if STAGE.exists():
        # Git objects are read-only on Windows; force-writable then retry.
        def _force(func, path, _exc):
            os.chmod(path, stat.S_IWRITE)
            func(path)
        try:
            shutil.rmtree(STAGE, onexc=_force)
        except TypeError:  # Python < 3.12 fallback
            shutil.rmtree(STAGE, onerror=lambda f, p, e: (os.chmod(p, stat.S_IWRITE), f(p))[1])
    STAGE.mkdir(parents=True)
    copy_build(REBUILD_WEB, STAGE)
    copy_build(LEGACY_WEB, STAGE / "legacy")
    (STAGE / ".nojekyll").write_text("", encoding="utf-8")

    if not (STAGE / ".git").exists():
        run(["git", "init"], cwd=STAGE)
        run(["git", "remote", "add", "origin", REMOTE], cwd=STAGE)
    run(["git", "checkout", "-B", "gh-pages"], cwd=STAGE)
    run(["git", "add", "-A"], cwd=STAGE)
    staged = subprocess.run(["git", "diff", "--cached", "--quiet"], cwd=STAGE)
    if staged.returncode != 0:
        run(["git", "commit", "-m",
             "Deploy Last Train Express v1.2 (legacy under /legacy/) to GitHub Pages"], cwd=STAGE)
    else:
        print("no changes to deploy")
    run(["git", "push", "-f", "origin", "gh-pages"], cwd=STAGE)
    print(f"Deployed: {SITE}  legacy: {SITE}legacy/")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
