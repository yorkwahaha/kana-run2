"""Build OFL HUD subsets from Google Fonts' Noto Sans TC and optional SC.
Usage: python tools/make_hud_font.py NotoSansTC-full.ttf [NotoSansSC-full.ttf]
"""
import sys
from pathlib import Path

from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from fontTools import subset

EXTRA = "暫停繼續重來重播加速煞車下一關回選鎖定新紀錄＋聽音模式連擊提示答對撞錯漏題過關失敗時間重玩加速煞車換線開始羅馬拼音星秒第一關行★☆○×・ー、。！？：（）「」音樂音效語音音量評價等級完美評級"


def write_subset(font, chars, destination):
    font = instancer.instantiateVariableFont(font, {"wght": 800})
    options = subset.Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    builder = subset.Subsetter(options)
    builder.populate(unicodes=chars)
    builder.subset(font)
    font.save(destination)


sources = [*Path("scripts").glob("*.gd"), *Path("config").glob("*.json")]
chars = {ord(ch) for p in sources for ch in p.read_text(encoding="utf-8")}
chars.update(range(0x3040, 0x3100))
chars.update(range(0x20, 0x7F))
chars.update(map(ord, EXTRA))
tc = TTFont(sys.argv[1])
missing = chars - tc.getBestCmap().keys()
write_subset(tc, chars, "assets/fonts/hud_cjk.ttf")
if len(sys.argv) > 2:
    sc = TTFont(sys.argv[2])
    missing_han = {cp for cp in missing - sc.getBestCmap().keys() if 0x3400 <= cp <= 0x9fff}
    if missing_han:
        raise ValueError("Missing Han glyphs: " + "".join(map(chr, sorted(missing_han))))
    write_subset(sc, missing, "assets/fonts/hud_noto_sc.ttf")
