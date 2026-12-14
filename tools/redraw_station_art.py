"""Redraw street pieces that cannot ship: trademark buildings, vector sky,
cartoon props, and kana painted on the road ahead.

Pixel scale is nearest-neighbor. Signs use original shop names only.
"""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "art")
FONT = os.path.join(ROOT, "assets", "fonts", "hud_cjk.ttf")
KANA_FONT = os.path.join(ART, "fonts", "kana_main.ttf")

NIGHT = (18, 22, 36, 255)
WALL = (28, 36, 58, 255)
WALL_D = (16, 20, 34, 255)
WIN = (92, 214, 232, 255)
WIN_DIM = (36, 54, 78, 255)
AMBER = (232, 168, 64, 255)
SIGN = (14, 18, 32, 255)
PAPER = (236, 228, 206, 255)
INK = (24, 28, 40, 255)
STONE = (168, 164, 156, 255)
LEAF = (46, 92, 62, 255)


def save(im, rel):
    path = os.path.join(ART, rel)
    im.save(path)
    print("wrote", rel, im.size)


def up(small, scale):
    return small.resize((small.width * scale, small.height * scale), Image.NEAREST)


def rect(d, x, y, w, h, color):
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=color)


def sign(d, x, y, w, h, text, size):
    rect(d, x, y, w, h, SIGN)
    d.rectangle([x, y, x + w - 1, y + h - 1], outline=AMBER)
    font = ImageFont.truetype(FONT, size)
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    d.text((x + (w - tw) / 2 - bbox[0], y + (h - th) / 2 - bbox[1]), text, font=font, fill=AMBER)


def windows(d, x, y, cols, rows, gap, lit_fn):
    for r in range(rows):
        for c in range(cols):
            rect(d, x + c * gap, y + r * gap, 3, 4, WIN if lit_fn(c, r) else WIN_DIM)


def building_left_arcade():
    s = Image.new("RGBA", (89, 120), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 8, 18, 70, 98, WALL)
    rect(d, 78, 28, 8, 88, WALL_D)
    rect(d, 14, 8, 4, 14, WALL_D)
    rect(d, 40, 6, 3, 16, WALL_D)
    windows(d, 14, 36, 6, 5, 8, lambda c, r: (c + r) % 3 != 0)
    sign(d, 12, 22, 62, 12, "音街", 9)
    rect(d, 16, 92, 54, 16, (20, 28, 48, 255))
    windows(d, 18, 94, 5, 1, 10, lambda c, r: True)
    rect(d, 8, 114, 78, 4, (40, 36, 32, 255))
    return up(s, 6)


def building_left_station():
    s = Image.new("RGBA", (163, 240), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 18, 36, 120, 196, WALL)
    rect(d, 138, 56, 16, 176, WALL_D)
    rect(d, 48, 10, 8, 30, WALL_D)
    rect(d, 90, 16, 6, 24, WALL_D)
    windows(d, 28, 78, 8, 8, 12, lambda c, r: (c * 2 + r) % 4 != 0)
    sign(d, 26, 46, 100, 24, "月台", 18)
    rect(d, 30, 190, 96, 28, (22, 32, 52, 255))
    sign(d, 36, 196, 84, 16, "改札", 12)
    rect(d, 18, 228, 136, 8, (48, 42, 36, 255))
    return up(s, 3)


def building_right_books():
    s = Image.new("RGBA", (91, 180), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 16, 24, 62, 148, WALL)
    rect(d, 8, 40, 8, 132, WALL_D)
    windows(d, 22, 52, 5, 7, 10, lambda c, r: (c + r * 3) % 5 != 0)
    sign(d, 18, 28, 56, 18, "駅前", 14)
    rect(d, 22, 140, 48, 22, (32, 24, 28, 255))
    sign(d, 24, 144, 44, 14, "本屋", 11)
    rect(d, 8, 170, 78, 6, (48, 42, 36, 255))
    return up(s, 4)


def sky(kind):
    im = Image.new("RGBA", (270, 480), (0, 0, 0, 0))
    px = im.load()
    top = (10, 12, 28) if kind == "night" else (28, 16, 22)
    mid = (18, 28, 58) if kind == "night" else (72, 36, 28)
    bot = (24, 32, 64) if kind == "night" else (96, 58, 36)
    for y in range(480):
        t = y / 479.0
        c = top if t < 0.45 else (mid if t < 0.75 else bot)
        for x in range(270):
            px[x, y] = c + (255,)
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(7 if kind == "night" else 11)
    for _ in range(80):
        x, y = int(rng.integers(0, 270)), int(rng.integers(0, 200))
        rect(d, x, y, 1, 1, (220, 226, 240, 255))
    if kind == "night":
        rect(d, 124, 40, 22, 210, (22, 26, 44, 255))
        rect(d, 112, 28, 46, 16, (22, 26, 44, 255))
        rect(d, 132, 8, 6, 24, AMBER)
        rect(d, 130, 70, 10, 10, PAPER)
        d.rectangle([130, 70, 139, 79], outline=INK)
    else:
        rect(d, 70, 150, 130, 18, (48, 28, 32, 255))
        rect(d, 86, 168, 98, 90, (36, 24, 32, 255))
        rect(d, 78, 132, 114, 20, AMBER)
        sign(d, 90, 134, 90, 16, "北口", 12)
    return up(im, 4)


def skyline():
    im = Image.new("RGBA", (540, 105), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(3)
    x = 0
    while x < 540:
        w = int(rng.integers(10, 28))
        h = int(rng.integers(28, 96))
        rect(d, x, 105 - h, w, h, (16 + int(rng.integers(0, 18)), 18, 32, 255))
        for wy in range(105 - h + 6, 100, 8):
            for wx in range(x + 2, x + w - 3, 4):
                if rng.random() > 0.45:
                    col = WIN if rng.random() > 0.7 else AMBER
                    rect(d, wx, wy, 2, 3, col)
        x += w + 2
    return up(im, 4)


def sidewalk():
    s = Image.new("RGBA", (64, 64), (0, 0, 0, 255))
    d = ImageDraw.Draw(s)
    for y in range(0, 64, 8):
        for x in range(0, 64, 8):
            shade = 36 if ((x // 8) + (y // 8)) % 2 == 0 else 28
            rect(d, x, y, 8, 8, (shade, shade + 2, shade + 8, 255))
    for y in range(4, 60, 16):
        rect(d, 40, y, 12, 6, (196, 168, 48, 255))
    return up(s, 8)


def clean_track():
    # The old tile printed kana on the lanes ahead of the runner. Replace it.
    s = Image.new("RGB", (64, 64), (18, 22, 32))
    d = ImageDraw.Draw(s)
    rng = np.random.default_rng(5)
    for _ in range(40):
        x, y = int(rng.integers(0, 64)), int(rng.integers(0, 64))
        rect(d, x, y, 2, 1, (28, 32, 42, 255))
    d.rectangle([20, 0, 22, 63], fill=(230, 230, 220))
    d.rectangle([42, 0, 44, 63], fill=(230, 230, 220))
    for puddle in ((8, 18, 6, 3), (50, 40, 7, 3), (12, 48, 4, 2)):
        rect(d, *puddle, (40, 180, 190, 255))
    d.ellipse([28, 26, 38, 36], outline=(70, 74, 82), width=1)
    im = up(s, 8)
    im.save(os.path.join(ART, "stage", "track_tile.png"))
    print("rewrote track without kana")


def bench():
    s = Image.new("RGBA", (64, 26), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    for i, y in enumerate((6, 10, 14)):
        rect(d, 6, y, 52, 3, (92, 68, 42, 255) if i != 1 else (110, 82, 50, 255))
    rect(d, 8, 4, 3, 18, (40, 44, 52, 255))
    rect(d, 53, 4, 3, 18, (40, 44, 52, 255))
    rect(d, 10, 18, 3, 6, (40, 44, 52, 255))
    rect(d, 51, 18, 3, 6, (40, 44, 52, 255))
    return up(s, 8)


def lamp():
    s = Image.new("RGBA", (13, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 6, 16, 2, 108, (48, 52, 60, 255))
    rect(d, 2, 8, 10, 8, AMBER)
    rect(d, 4, 6, 6, 2, (255, 220, 140, 255))
    return up(s, 4)


def shrub():
    s = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 28, 28, 6, 16, (42, 32, 24, 255))
    for box in ((8, 16, 20, 16), (20, 8, 24, 20), (36, 14, 18, 16), (16, 22, 30, 12)):
        rect(d, *box, LEAF)
    return up(s, 8)


def planter():
    s = Image.new("RGBA", (64, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 8, 10, 48, 12, (58, 48, 40, 255))
    rect(d, 18, 4, 8, 8, LEAF)
    rect(d, 30, 2, 10, 10, (64, 110, 70, 255))
    rect(d, 42, 5, 6, 7, LEAF)
    return up(s, 8)


def vending():
    s = Image.new("RGBA", (34, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 4, 4, 26, 56, (32, 48, 62, 255))
    rect(d, 8, 8, 18, 28, (16, 22, 32, 255))
    for y in range(10, 32, 6):
        for x, col in ((10, (220, 80, 90, 255)), (16, (80, 160, 220, 255)), (22, AMBER)):
            rect(d, x, y, 3, 4, col)
    sign(d, 6, 38, 22, 10, "茶", 8)
    rect(d, 10, 50, 14, 4, (20, 24, 32, 255))
    return up(s, 8)


def fence():
    s = Image.new("RGBA", (64, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 0, 4, 64, 2, (70, 74, 82, 255))
    rect(d, 0, 12, 64, 2, (70, 74, 82, 255))
    for x in range(2, 64, 8):
        rect(d, x, 2, 2, 16, (54, 58, 66, 255))
    return up(s, 8)


def go_sign():
    im = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([16, 48, 239, 207], fill=SIGN)
    d.rectangle([16, 48, 239, 207], outline=AMBER, width=8)
    return im


def app_icon():
    s = Image.new("RGBA", (64, 64), (0, 0, 0, 255))
    d = ImageDraw.Draw(s)
    for y in range(64):
        c = (12, 16, 32, 255) if y < 36 else (22, 26, 38, 255)
        rect(d, 0, y, 64, 1, c)
    rect(d, 4, 18, 8, 22, WALL)
    rect(d, 52, 14, 8, 26, WALL)
    rect(d, 18, 16, 28, 34, STONE)
    d.rectangle([18, 16, 45, 49], outline=INK)
    font = ImageFont.truetype(KANA_FONT, 22)
    d.text((22, 20), "あ", font=font, fill=INK)
    rect(d, 30, 50, 4, 8, (48, 36, 72, 255))
    return up(s, 8)


def _side_wall(d, w, h, side):
    if side == "left":
        rect(d, w - 14, int(h * 0.22), 8, int(h * 0.7), WALL_D)
    else:
        rect(d, 6, int(h * 0.22), 8, int(h * 0.7), WALL_D)


def building_ramen():
    w, h = 251, 360
    s = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 10, 48, 220, 290, WALL)
    _side_wall(d, w, h, "left")
    rect(d, 36, 18, 6, 34, WALL_D)
    rect(d, 150, 12, 5, 40, WALL_D)
    sign(d, 28, 56, 190, 36, "ラーメン", 22)
    windows(d, 32, 110, 7, 4, 24, lambda c, r: (c + r) % 2 == 0)
    rect(d, 24, 250, 180, 70, (92, 48, 28, 255))
    for x in (40, 78, 116, 154):
        rect(d, x, 262, 22, 12, (210, 170, 90, 255))
    rect(d, 24, 246, 180, 8, (160, 42, 36, 255))
    rect(d, 10, 332, 228, 8, (48, 42, 36, 255))
    return up(s, 2)


def building_records():
    w, h = 161, 240
    s = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 8, 28, 140, 200, WALL)
    _side_wall(d, w, h, "left")
    rect(d, 28, 8, 5, 24, WALL_D)
    sign(d, 16, 36, 124, 28, "レコード", 16)
    windows(d, 20, 74, 5, 6, 20, lambda c, r: (c * 3 + r) % 4 != 0)
    d.ellipse([58, 168, 92, 202], outline=AMBER, width=3)
    d.ellipse([70, 180, 80, 190], fill=AMBER)
    rect(d, 8, 224, 148, 6, (48, 42, 36, 255))
    return up(s, 3)


def building_izakaya():
    w, h = 228, 360
    s = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 16, 40, 196, 300, WALL)
    _side_wall(d, w, h, "right")
    sign(d, 40, 48, 150, 34, "さけ", 24)
    for x in (36, 78, 120, 162):
        rect(d, x, 92, 10, 16, (180, 42, 36, 255))
    windows(d, 36, 124, 6, 5, 26, lambda c, r: r < 4 and (c + r) % 3 != 0)
    rect(d, 30, 270, 160, 48, (70, 36, 28, 255))
    for i in range(8):
        rect(d, 34 + i * 18, 274, 10, 36, (120, 28, 32, 255) if i % 2 == 0 else (40, 24, 28, 255))
    rect(d, 16, 340, 200, 8, (48, 42, 36, 255))
    im = up(s, 2)
    return im.resize((457, 720), Image.NEAREST)


def building_karaoke():
    w, h = 117, 240
    s = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 14, 20, 90, 208, WALL)
    _side_wall(d, w, h, "right")
    sign(d, 18, 28, 78, 26, "うた", 18)
    windows(d, 24, 64, 3, 8, 22, lambda c, r: (r + c) % 2 == 0)
    rect(d, 22, 196, 68, 18, (40, 24, 48, 255))
    rect(d, 14, 222, 96, 6, (48, 42, 36, 255))
    return up(s, 3)


def building_north_exit():
    w, h = 186, 240
    s = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    rect(d, 48, 8, 70, 28, WALL)
    rect(d, 36, 36, 96, 36, WALL)
    rect(d, 16, 72, 150, 156, WALL)
    _side_wall(d, w, h, "right")
    rect(d, 78, 0, 4, 12, AMBER)
    sign(d, 28, 80, 124, 28, "きた", 18)
    windows(d, 30, 118, 6, 5, 20, lambda c, r: (c + r * 2) % 3 != 0)
    rect(d, 16, 224, 158, 6, (48, 42, 36, 255))
    return up(s, 3)


def main():
    save(building_left_arcade(), "stage/props/house_a.png")
    save(building_left_station(), "stage/props/house_l_cyber.png")
    save(building_right_books(), "stage/props/house_r_109.png")
    save(building_ramen(), "stage/props/shop.png")
    save(building_records(), "stage/props/house_l_record.png")
    save(building_izakaya(), "stage/props/house_b.png")
    save(building_karaoke(), "stage/props/house_r_karaoke.png")
    save(building_north_exit(), "stage/props/house_r_tower.png")
    save(sky("night"), "stage/sky.png")
    save(sky("warm"), "stage/sky_zone2.png")
    save(skyline(), "stage/far_skyline.png")
    save(sidewalk(), "stage/sidewalk_tile.png")
    clean_track()
    save(bench(), "stage/props/bench.png")
    save(lamp(), "stage/props/lamp.png")
    save(shrub(), "stage/props/shrub.png")
    save(planter(), "stage/props/planter.png")
    save(vending(), "stage/props/vending.png")
    save(fence(), "stage/props/fence.png")
    save(go_sign(), "ui/countdown_bg_go.png")
    save(app_icon(), "icon/icon_512.png")


if __name__ == "__main__":
    main()
