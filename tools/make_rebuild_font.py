"""Build the game UI subset from a local, OFL Noto Sans TC source font."""

import argparse
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont


root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("source", type=Path)
args = parser.parse_args()

text = "".join(path.read_text(encoding="utf-8") for path in (root / "scripts/rebuild").glob("*.gd"))
text += "".join(chr(code) for code in range(32, 127))
font = TTFont(args.source)
if "fvar" in font:
    font = instantiateVariableFont(font, {"wght": 650})
subsetter = subset.Subsetter()
subsetter.populate(text=text)
subsetter.subset(font)
font.save(root / "assets/fonts/rebuild_ui.ttf")
