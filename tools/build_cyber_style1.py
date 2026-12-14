"""Build crisp orthographic Cyber Tokyo assets for Style 1.

Generates:
  - art/runner/cyber_runner.png   (12x10 sole-aligned atlas from the hand-drawn 龍 cyber runner)
  - art/stage/cyber_road.png      (1536x1024 starry indigo sky & distant cyber Tokyo horizon)
  - art/stage/cyber_facades.png   (2048x1024 4x orthographic Tokyo storefronts for 3D chunks)
  - art/stage/cyber_signs.png     (1024x512  8x protruding glowing neon signboards)
  - art/stage/cyber_sakura.png    (512x512   neon-lit pink cherry blossom cluster)
  - art/tablet/cyber_slate.png    (512x576   obsidian stone tablet with cyan-violet neon rim)
"""
from io import BytesIO
from pathlib import Path
from subprocess import check_output
import math
import random
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "art"

FONT_CANDIDATES = [
    Path(r"C:\Windows\Fonts\BIZ-UDGothicB.ttc"),
    Path(r"C:\Windows\Fonts\meiryob.ttc"),
    Path(r"C:\Windows\Fonts\YuGothB.ttc"),
    ART / "fonts" / "kana_main.ttf",
]


def load_jp_font(size: int) -> ImageFont.FreeTypeFont:
    for p in FONT_CANDIDATES:
        if p.exists():
            try:
                return ImageFont.truetype(str(p), size)
            except OSError:
                continue
    return ImageFont.load_default()


def build_cyber_runner() -> None:
    specs = [
        ("run", 8, 270, 405, 8, 135.0, 399.0),
        ("accel", 8, 270, 405, 8, 135.0, 399.0),
        ("idle", 10, 270, 405, 8, 135.0, 399.0),
        ("lane_left", 14, 270, 405, 8, 135.0, 399.0),
        ("lane_right", 15, 270, 405, 8, 135.0, 399.0),
        ("hit_correct", 15, 330, 420, 8, 165.0, 414.0),
        ("hit_wrong", 9, 330, 420, 8, 165.0, 414.0),
        ("brake", 13, 270, 405, 8, 135.0, 399.0),
        ("hit_shield", 17, 270, 405, 8, 135.0, 399.0),
    ]
    cell_w, cell_h = 220, 280
    grid_cols, grid_rows = 12, 10
    sole_x, sole_y = 110, 276
    scale = 2.0 / 3.0

    atlas = Image.new("RGBA", (cell_w * grid_cols, cell_h * grid_rows), (0, 0, 0, 0))
    slot = 0
    for name, count, fw, fh, cols, ax, ay in specs:
        raw = check_output(["git", "show", f"0a2bdce:art/runner/{name}.png"], cwd=str(ROOT))
        sheet = Image.open(BytesIO(raw)).convert("RGBA")
        for f in range(count):
            cx = (f % cols) * fw
            cy = (f // cols) * fh
            crop = sheet.crop((cx, cy, cx + fw, cy + fh))
            rw = round(fw * scale)
            rh = round(fh * scale)
            resized = crop.resize((rw, rh), Image.Resampling.LANCZOS)
            dx = round(sole_x - ax * scale)
            dy = round(sole_y - ay * scale)
            tx = (slot % grid_cols) * cell_w + dx
            ty = (slot // grid_cols) * cell_h + dy
            atlas.paste(resized, (tx, ty), resized)
            slot += 1

    out = ART / "runner" / "cyber_runner.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(out)
    print(f"Saved {out.name}: {atlas.size}, {slot} frames")


def draw_glow_rect(base: Image.Image, box, outline, fill=None, width=3, radius=8, glow_r=10, glow_alpha=180):
    glow = Image.new("RGBA", base.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    col_glow = outline[:3] + (glow_alpha,)
    gd.rounded_rectangle(box, radius=radius, outline=col_glow, width=width + 4)
    glow = glow.filter(ImageFilter.GaussianBlur(glow_r))
    base.alpha_composite(glow)
    d = ImageDraw.Draw(base)
    d.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)


def draw_glow_text(base: Image.Image, pos, text, font, fill, glow_col, glow_r=6, anchor="mm"):
    glow = Image.new("RGBA", base.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.text(pos, text, font=font, fill=glow_col + (210,), anchor=anchor)
    glow = glow.filter(ImageFilter.GaussianBlur(glow_r))
    base.alpha_composite(glow)
    d = ImageDraw.Draw(base)
    d.text(pos, text, font=font, fill=fill + (255,), anchor=anchor)


def build_cyber_sky_plate() -> None:
    """1536x1024 deep cyber indigo starry sky + glowing Tokyo skyline centered on VP (773, 456)."""
    w, h = 1536, 1024
    vp_x, vp_y = 773, 456
    img = Image.new("RGBA", (w, h), (7, 10, 28, 255))
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        if y <= vp_y:
            k = y / vp_y
            r = int(6 + 22 * (k ** 2.1))
            g = int(10 + 26 * (k ** 2.3))
            b = int(30 + 62 * (k ** 1.6))
        else:
            k = (y - vp_y) / (h - vp_y)
            r = int(28 - 18 * k)
            g = int(34 - 22 * k)
            b = int(88 - 54 * k)
        for x in range(w):
            px[x, y] = (r, g, b, 255)

    # Horizon cyan/magenta atmospheric glow band
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((vp_x - 420, vp_y - 110, vp_x + 420, vp_y + 130), fill=(40, 175, 255, 70))
    gd.ellipse((vp_x - 240, vp_y - 75, vp_x + 240, vp_y + 75), fill=(255, 65, 175, 65))
    glow = glow.filter(ImageFilter.GaussianBlur(55))
    img.alpha_composite(glow)

    # Crisp stars in upper sky
    rng = random.Random(2099)
    sd = ImageDraw.Draw(img)
    for _ in range(190):
        sx = rng.randint(0, w - 1)
        sy = rng.randint(0, vp_y - 40)
        fade = 1.0 - (sy / vp_y)
        br = int(130 + 125 * rng.random() * fade)
        sz = 1 if rng.random() < 0.8 else 2
        col = (br, min(255, br + 15), 255, int(190 * fade + 40))
        sd.ellipse((sx - sz, sy - sz, sx + sz, sy + sz), fill=col)

    # Distant Cyber Tokyo skyline silhouettes + lit neon windows + Tokyo Tower spire
    skyline = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    kd = ImageDraw.Draw(skyline)
    # Distant cyber tower at center-right
    tx = vp_x + 48
    kd.polygon([(tx - 24, vp_y + 10), (tx + 24, vp_y + 10), (tx + 5, vp_y - 165), (tx - 5, vp_y - 165)], fill=(15, 20, 48, 255))
    kd.rectangle((tx - 2, vp_y - 210, tx + 2, vp_y - 165), fill=(255, 70, 150, 255))
    kd.ellipse((tx - 4, vp_y - 216, tx + 4, vp_y - 208), fill=(255, 110, 190, 255))
    # Cross-bracing neon glow on tower
    for ty in range(vp_y - 150, vp_y, 26):
        kd.line((tx - 10, ty, tx + 10, ty), fill=(40, 220, 255, 160), width=2)

    bx = 0
    while bx < w:
        bw = rng.randint(36, 78)
        bh = rng.randint(45, 175)
        dist_center = abs((bx + bw * 0.5) - vp_x)
        if dist_center < 110:
            bh = min(bh, 68)
        top = vp_y - bh
        body_col = (12, 16, 40, 255) if rng.random() < 0.5 else (16, 20, 48, 255)
        kd.rectangle((bx, top, bx + bw, vp_y + 20), fill=body_col)
        # Roof neon accent strip
        if rng.random() < 0.45:
            acc = (0, 235, 255, 210) if rng.random() < 0.55 else (255, 55, 165, 210)
            kd.rectangle((bx + 2, top, bx + bw - 2, top + 3), fill=acc)
        # Tiny lit windows
        win_col = rng.choice([(60, 230, 255, 180), (255, 95, 195, 170), (255, 200, 110, 175)])
        for wy in range(top + 12, vp_y - 8, 12):
            for wx in range(bx + 6, bx + bw - 6, 10):
                if rng.random() < 0.38:
                    kd.rectangle((wx, wy, wx + 4, wy + 5), fill=win_col)
        bx += bw - 2

    img.alpha_composite(skyline)

    out = ART / "stage" / "cyber_road.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(out)
    print(f"Saved {out.name}: {img.size}")


def _rectify_wall(name: str, src_pts: list[tuple[float, float]], out_w: int = 512, out_h: int = 1024) -> Image.Image:
    raw = check_output(["git", "show", f"0a2bdce:art/stage/props/{name}.png"], cwd=str(ROOT))
    arr = np.frombuffer(raw, np.uint8)
    bgr = cv2.imdecode(arr, cv2.IMREAD_UNCHANGED)
    if bgr.shape[2] == 4:
        rgba = cv2.cvtColor(bgr, cv2.COLOR_BGRA2RGBA)
    else:
        rgba = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGBA)
    src = np.array(src_pts, dtype=np.float32)
    dst = np.array([[0, 0], [out_w - 1, 0], [out_w - 1, out_h - 1], [0, out_h - 1]], dtype=np.float32)
    mat = cv2.getPerspectiveTransform(src, dst)
    warped = cv2.warpPerspective(rgba, mat, (out_w, out_h), flags=cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)
    # Fill any transparent corners with dark cyber indigo wall color
    alpha = warped[..., 3:4].astype(np.float32) / 255.0
    bg = np.array([18, 22, 46], dtype=np.float32)
    comp = warped[..., :3].astype(np.float32) * alpha + bg * (1.0 - alpha)
    return Image.fromarray(np.clip(comp, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def build_cyber_facades() -> None:
    """2048x1024 atlas with 4 rectified hand-drawn Cyber Tokyo storefronts."""
    pw, ph = 512, 1024
    atlas = Image.new("RGBA", (pw * 4, ph), (16, 20, 42, 255))

    # Each 4-point quad traces TL, TR, BR, BL of a flat hand-drawn facade face:
    # 0: Izakaya (house_b 457x720, left storefront face)
    p0 = _rectify_wall("house_b", [(52, 185), (242, 72), (242, 710), (52, 654)], pw, ph)
    # 1: SEGA Arcade (house_a 534x720, left storefront face)
    p1 = _rectify_wall("house_a", [(38, 178), (298, 98), (298, 706), (38, 668)], pw, ph)
    # 2: Ramen Shop (shop 502x720, right ramen counter face)
    p2 = _rectify_wall("shop", [(274, 152), (455, 222), (455, 678), (274, 712)], pw, ph)
    # 3: Record Shop (house_l_record 483x720, front-left vinyl shopface)
    p3 = _rectify_wall("house_l_record", [(56, 170), (206, 98), (206, 706), (56, 670)], pw, ph)

    for idx, panel in enumerate([p0, p1, p2, p3]):
        # Subtle side shadow vignette so adjacent 3D building chunks separate cleanly
        shade = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
        sd = ImageDraw.Draw(shade)
        sd.rectangle((0, 0, 14, ph), fill=(8, 10, 24, 150))
        sd.rectangle((pw - 14, 0, pw, ph), fill=(8, 10, 24, 150))
        panel.alpha_composite(shade)
        atlas.paste(panel, (idx * pw, 0))

    out = ART / "stage" / "cyber_facades.png"
    atlas.save(out)
    print(f"Saved {out.name}: {atlas.size}")


def build_cyber_signs() -> None:
    """1024x512 atlas of 8 protruding neon signs (4x2 grid of 256x256)."""
    cw, ch = 256, 256
    atlas = Image.new("RGBA", (cw * 4, ch * 2), (0, 0, 0, 0))
    f_vert = load_jp_font(44)
    f_wide = load_jp_font(48)

    signs = [
        ("居酒屋", (0, 235, 255), True),
        ("ラ｜メン", (255, 190, 55), True),
        ("ゲ｜ム", (255, 55, 175), True),
        ("カラオケ", (145, 110, 255), True),
        ("24H", (0, 245, 195), False),
        ("東京", (255, 85, 145), False),
        ("酒・串", (255, 165, 60), False),
        ("CYBER", (55, 225, 255), False),
    ]
    for i, (txt, col, vertical) in enumerate(signs):
        tile = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        if vertical:
            draw_glow_rect(tile, (74, 18, 182, 238), col + (255,), fill=(12, 16, 38, 240), width=4, radius=14, glow_r=10, glow_alpha=220)
            step = 185 // max(1, len(txt))
            y0 = 128 - (len(txt) - 1) * step // 2
            for k, ch_txt in enumerate(txt):
                draw_glow_text(tile, (128, y0 + k * step), ch_txt, f_vert, (255, 250, 240), col, glow_r=6)
        else:
            draw_glow_rect(tile, (18, 66, 238, 190), col + (255,), fill=(12, 16, 38, 240), width=4, radius=14, glow_r=10, glow_alpha=220)
            draw_glow_text(tile, (128, 128), txt, f_wide, (255, 250, 240), col, glow_r=7)

        gx = (i % 4) * cw
        gy = (i // 4) * ch
        atlas.paste(tile, (gx, gy), tile)

    out = ART / "stage" / "cyber_signs.png"
    atlas.save(out)
    print(f"Saved {out.name}: {atlas.size}")


def build_cyber_sakura() -> None:
    """512x512 hand-drawn sakura_big recolored into neon-lit cherry blossom pink."""
    raw = check_output(["git", "show", "0a2bdce:art/stage/props/sakura_big.png"], cwd=str(ROOT))
    im = Image.open(BytesIO(raw)).convert("RGBA").resize((512, 512), Image.Resampling.LANCZOS)
    arr = np.array(im, dtype=np.float32)
    r, g, b, a = arr[..., 0], arr[..., 1], arr[..., 2], arr[..., 3]
    # Cyan/blue canopy pixels have high (g + b) relative to r
    blossom_mask = np.clip(((g + b) * 0.5 - r) / 80.0, 0.0, 1.0) * (a > 10.0)
    lum = (0.25 * r + 0.45 * g + 0.30 * b) / 255.0
    pink_r = np.clip(215.0 + lum * 55.0, 0, 255)
    pink_g = np.clip(75.0 + (lum ** 1.4) * 145.0, 0, 255)
    pink_b = np.clip(160.0 + lum * 85.0, 0, 255)
    arr[..., 0] = r * (1.0 - blossom_mask) + pink_r * blossom_mask
    arr[..., 1] = g * (1.0 - blossom_mask) + pink_g * blossom_mask
    arr[..., 2] = b * (1.0 - blossom_mask) + pink_b * blossom_mask
    out = ART / "stage" / "cyber_sakura.png"
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").save(out)
    print(f"Saved {out.name}: {im.size}")


def build_cyber_slate() -> None:
    """512x576 dark obsidian chamfered tablet with glowing cyan-violet cyber rim."""
    w, h = 512, 576
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pts = [(64, 24), (448, 24), (488, 64), (488, 512), (448, 552), (64, 552), (24, 512), (24, 64)]
    inner = [(76, 40), (436, 40), (472, 76), (472, 500), (436, 536), (76, 536), (40, 500), (40, 76)]

    # Outer cyan/violet bloom
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.polygon(pts, outline=(35, 235, 255, 210), width=14)
    glow = glow.filter(ImageFilter.GaussianBlur(12))
    img.alpha_composite(glow)

    d = ImageDraw.Draw(img)
    d.polygon(pts, fill=(18, 24, 48, 250), outline=(55, 235, 255, 255), width=5)
    d.polygon(inner, fill=(13, 18, 38, 255), outline=(145, 90, 255, 180), width=2)

    # Subtle diagonal scanline/mineral sheen
    sheen = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sheen)
    for y in range(44, 534, 8):
        sd.line((44, y, 468, y), fill=(90, 180, 255, 14), width=2)
    sd.polygon([(76, 40), (260, 40), (140, 536), (40, 500), (40, 76)], fill=(255, 255, 255, 14))
    img.alpha_composite(sheen)

    # Corner tech brackets
    for bx, by, sx, sy in [(44, 44, 1, 1), (468, 44, -1, 1), (44, 532, 1, -1), (468, 532, -1, -1)]:
        d.line((bx, by + sy * 34, bx + sx * 22, by + sy * 12), fill=(255, 215, 120, 220), width=3)

    out = ART / "tablet" / "cyber_slate.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    print(f"Saved {out.name}: {img.size}")


if __name__ == "__main__":
    build_cyber_runner()
    build_cyber_sky_plate()
    build_cyber_facades()
    build_cyber_signs()
    build_cyber_sakura()
    build_cyber_slate()
