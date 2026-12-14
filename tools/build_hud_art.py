"""Generate high-craft translucent neon-glass HUD & Cockpit PNG art assets (4x supersampled).
Matches the luminous translucent arcade HUD style in Style 1 concept art:
  - Translucent fiery coral BRAKE pad & electric cyan ACCEL pad with wide neon bloom
  - Glowing semicircular Speedometer dial backing & progress arc ring
  - Chunky slanted 5-cell HP chassis & glowing ice-cyan energy blocks
  - Chamfered stat pills + glowing clock & reticle icon badges
  - Rounded-chamfered square center cue hologram card
"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HUD_DIR = os.path.join("art", "ui", "hud")
os.makedirs(HUD_DIR, exist_ok=True)


def make_grad(w: int, h: int, c_top: tuple, c_bot: tuple) -> Image.Image:
    t = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None, None]
    a = np.array(c_top, dtype=np.float32)[None, None, :]
    b = np.array(c_bot, dtype=np.float32)[None, None, :]
    arr = np.broadcast_to(a * (1.0 - t) + b * t, (h, w, 4)).clip(0, 255).astype(np.uint8)
    return Image.fromarray(arr, mode="RGBA")


def asymmetric_pad_poly(x0: float, y0: float, x1: float, y1: float, r: float, chamfer: float, chamfer_corner: str) -> list[tuple[float, float]]:
    """Create polygon with rounded outer corners and optional 45-degree chamfered inner corner."""
    pts: list[tuple[float, float]] = []

    def arc_pts(cx: float, cy: float, rx: float, a0: float, a1: float, steps: int = 8) -> list[tuple[float, float]]:
        return [(cx + rx * math.cos(a0 + (a1 - a0) * i / steps), cy + rx * math.sin(a0 + (a1 - a0) * i / steps)) for i in range(steps + 1)]

    # Top-left
    if chamfer_corner == "tl":
        pts.extend([(x0, y0 + chamfer), (x0 + chamfer, y0)])
    else:
        pts.extend(arc_pts(x0 + r, y0 + r, r, math.pi, 1.5 * math.pi))

    # Top-right
    if chamfer_corner == "tr":
        pts.extend([(x1 - chamfer, y0), (x1, y0 + chamfer)])
    else:
        pts.extend(arc_pts(x1 - r, y0 + r, r, 1.5 * math.pi, 2.0 * math.pi))

    # Bottom-right
    if chamfer_corner == "br":
        pts.extend([(x1, y1 - chamfer), (x1 - chamfer, y1)])
    else:
        pts.extend(arc_pts(x1 - r, y1 - r, r, 0.0, 0.5 * math.pi))

    # Bottom-left
    if chamfer_corner == "bl":
        pts.extend([(x0 + chamfer, y1), (x0, y1 - chamfer)])
    else:
        pts.extend(arc_pts(x0 + r, y1 - r, r, 0.5 * math.pi, math.pi))

    return pts


def make_pure_glow(W: int, H: int, pts_closed: list[tuple[float, float]], rgb: tuple, width: int, blur_r: float, alpha_mult: float) -> Image.Image:
    """Blur alpha mask separately so outer neon bloom stays pure vivid color (no black halo!)."""
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).line(pts_closed, fill=255, width=width, joint="curve")
    m = m.filter(ImageFilter.GaussianBlur(radius=blur_r))
    m_arr = np.clip(np.array(m, dtype=np.float32) * alpha_mult, 0, 255).astype(np.uint8)
    out = np.zeros((H, W, 4), dtype=np.uint8)
    out[:, :, 0] = rgb[0]
    out[:, :, 1] = rgb[1]
    out[:, :, 2] = rgb[2]
    out[:, :, 3] = m_arr
    return Image.fromarray(out, mode="RGBA")


def build_neon_pad(
    filename: str,
    w: int,
    h: int,
    pad: int,
    r: float,
    chamfer: float,
    chamfer_corner: str,
    fill_top: tuple,
    fill_bot: tuple,
    rim_core: tuple,
    rim_glow: tuple,
    inner_glow_col: tuple,
    bloom_strength: float = 1.35,
) -> None:
    S = 2
    W, H = w * S, h * S
    P = pad * S
    poly = asymmetric_pad_poly(P, P, W - 1 - P, H - 1 - P, r * S, chamfer * S, chamfer_corner)
    pts_closed = poly + [poly[0]]

    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))

    # 1. Pure-color wide + tight neon outer bloom (zero black fringe)
    glow_wide = make_pure_glow(W, H, pts_closed, rim_glow[:3], 8 * S, 13 * S, 0.72 * bloom_strength)
    glow_tight = make_pure_glow(W, H, pts_closed, rim_glow[:3], 4 * S, 4.5 * S, 0.95 * bloom_strength)
    canvas = Image.alpha_composite(canvas, glow_wide)
    canvas = Image.alpha_composite(canvas, glow_tight)

    # 2. Translucent glass gradient fill + pure-color inner edge glow
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)

    grad = make_grad(W, H, fill_top, fill_bot)
    in_glow = make_pure_glow(W, H, pts_closed, inner_glow_col[:3], 12 * S, 8 * S, float(inner_glow_col[3]) / 255.0)
    grad = Image.alpha_composite(grad, in_glow)

    # Soft top specular sheen inside upper 26%
    sheen_y = np.linspace(1.0, 0.0, H, dtype=np.float32)[:, None, None]
    sheen_a = (np.clip((sheen_y - 0.72) / 0.28, 0.0, 1.0) * 42.0).clip(0, 255).astype(np.uint8)
    sheen_arr = np.zeros((H, W, 4), dtype=np.uint8)
    sheen_arr[:, :, :3] = 255
    sheen_arr[:, :, 3] = sheen_a[:, :, 0]
    grad = Image.alpha_composite(grad, Image.fromarray(sheen_arr, mode="RGBA"))

    interior = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    interior.paste(grad, (0, 0), mask)
    canvas = Image.alpha_composite(canvas, interior)

    # 3. Crisp bright hot neon rim border
    border = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(border).line(pts_closed, fill=rim_core, width=int(round(3.4 * S)), joint="curve")
    canvas = Image.alpha_composite(canvas, border)

    out = canvas.resize((w, h), Image.Resampling.LANCZOS)
    out.save(os.path.join(HUD_DIR, filename))
    print(f"Built {filename} ({w}x{h})")


def build_speedometer_assets() -> None:
    """Build 560x340 speedometer dome backing + glowing progress arc ring."""
    w, h = 560, 340
    S = 2
    W, H = w * S, h * S
    cx, cy = W * 0.5, H * 0.74
    r_outer = 186 * S
    r_track = 170 * S

    a_start = 166.0   # degrees (PIL 0 is right, clockwise; 180 is left, 270 is top, 360 is right)
    a_end = 374.0     # 208 deg arc spanning over top

    # 1. speedo_dial_bg.png
    bg = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Frosted dome polygon
    dome_pts = []
    for i in range(49):
        deg = a_start + (a_end - a_start) * i / 48.0
        rad = math.radians(deg)
        dome_pts.append((cx + r_outer * math.cos(rad), cy + r_outer * math.sin(rad)))
    dome_pts.append((cx + r_outer * math.cos(math.radians(a_end)), cy + 42 * S))
    dome_pts.append((cx + r_outer * math.cos(math.radians(a_start)), cy + 42 * S))
    dome_mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(dome_mask).polygon(dome_pts, fill=255)
    dome_grad = make_grad(W, H, (12, 28, 66, 175), (6, 12, 32, 195))
    dome_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dome_layer.paste(dome_grad, (0, 0), dome_mask)
    bg = Image.alpha_composite(bg, dome_layer)

    # Outer cyan glow track ring
    bbox_outer = [cx - r_outer, cy - r_outer, cx + r_outer, cy + r_outer]
    bbox_inner = [cx - (r_outer - 22 * S), cy - (r_outer - 22 * S), cx + (r_outer - 22 * S), cy + (r_outer - 22 * S)]

    gm = Image.new("L", (W, H), 0)
    ImageDraw.Draw(gm).arc(bbox_outer, start=a_start, end=a_end, fill=255, width=6 * S)
    gm = gm.filter(ImageFilter.GaussianBlur(radius=9 * S))
    g_arr = np.zeros((H, W, 4), dtype=np.uint8)
    g_arr[:, :, 0], g_arr[:, :, 1], g_arr[:, :, 2] = 40, 235, 255
    g_arr[:, :, 3] = np.clip(np.array(gm, dtype=np.float32) * 0.85, 0, 255).astype(np.uint8)
    bg = Image.alpha_composite(bg, Image.fromarray(g_arr, mode="RGBA"))

    ring_draw = ImageDraw.Draw(bg)
    ring_draw.arc(bbox_outer, start=a_start, end=a_end, fill=(100, 248, 255, 235), width=int(2.6 * S))
    ring_draw.arc(bbox_inner, start=a_start, end=a_end, fill=(64, 170, 245, 125), width=int(1.6 * S))

    # Crisp radial ticks (25 steps, major every 4th)
    for i in range(25):
        frac = i / 24.0
        deg = a_start + (a_end - a_start) * frac
        rad = math.radians(deg)
        major = (i % 4 == 0)
        r0 = r_outer - (18 * S if major else 10 * S)
        r1 = r_outer - 4 * S
        col = (225, 252, 255, 225) if major else (90, 215, 255, 130)
        w_t = int(2.6 * S) if major else int(1.4 * S)
        ring_draw.line(
            [(cx + r0 * math.cos(rad), cy + r0 * math.sin(rad)), (cx + r1 * math.cos(rad), cy + r1 * math.sin(rad))],
            fill=col,
            width=w_t,
        )

    # Bottom glowing cyber accent line + twin cyan indicator dashes
    by = cy + 36 * S
    ring_draw.line([(cx - 115 * S, by), (cx + 115 * S, by)], fill=(54, 236, 255, 165), width=2 * S)
    ring_draw.rounded_rectangle([cx - 34 * S, by + 10 * S, cx - 8 * S, by + 17 * S], radius=3 * S, fill=(72, 245, 255, 230))
    ring_draw.rounded_rectangle([cx + 8 * S, by + 10 * S, cx + 34 * S, by + 17 * S], radius=3 * S, fill=(72, 245, 255, 230))

    bg.resize((w, h), Image.Resampling.LANCZOS).save(os.path.join(HUD_DIR, "speedo_dial_bg.png"))
    print("Built speedo_dial_bg.png")

    # 2. speedo_arc_ring.png (white glowing arc ring tinted & angle-masked by shader!)
    ag_m = Image.new("L", (W, H), 0)
    bbox_arc = [cx - r_track, cy - r_track, cx + r_track, cy + r_track]
    ImageDraw.Draw(ag_m).arc(bbox_arc, start=a_start, end=a_end, fill=255, width=14 * S)
    ag_m = ag_m.filter(ImageFilter.GaussianBlur(radius=9 * S))
    arc_arr = np.full((H, W, 4), 255, dtype=np.uint8)
    arc_arr[:, :, 3] = np.array(ag_m, dtype=np.uint8)
    arc_img = Image.fromarray(arc_arr, mode="RGBA")
    ImageDraw.Draw(arc_img).arc(bbox_arc, start=a_start, end=a_end, fill=(255, 255, 255, 255), width=9 * S)
    arc_img.resize((w, h), Image.Resampling.LANCZOS).save(os.path.join(HUD_DIR, "speedo_arc_ring.png"))
    print("Built speedo_arc_ring.png")


def build_hp_assets() -> None:
    """Build chunky slanted 5-cell HP frame & glowing energy blocks (matching Image 1)."""
    w, h = 520, 84
    S = 2
    W, H = w * S, h * S

    # Outer chassis around the 5 cells: x from 14 to W-14
    pad = 12 * S
    c = 12 * S
    poly = asymmetric_pad_poly(pad, pad, W - 1 - pad, H - 1 - pad, 8 * S, c, "br")
    # Also chamfer top-left slightly
    pts = [(pad + c, pad), (W - 1 - pad - 8 * S, pad), (W - 1 - pad, pad + 8 * S), (W - 1 - pad, H - 1 - pad - c), (W - 1 - pad - c, H - 1 - pad), (pad, H - 1 - pad), (pad, pad + c)]
    pts_c = pts + [pts[0]]

    # Dark translucent tray with neon cyan rim (pure cyan bloom, no black fringe)
    tray = make_pure_glow(W, H, pts_c, (40, 232, 255), 4 * S, 6 * S, 0.85)

    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    fill_t = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fill_t.paste(make_grad(W, H, (12, 26, 60, 210), (7, 14, 36, 225)), (0, 0), mask)
    tray = Image.alpha_composite(tray, fill_t)
    ImageDraw.Draw(tray).line(pts_c, fill=(84, 244, 255, 240), width=int(2.4 * S), joint="curve")

    # 5 Skewed cell polygons inside
    inner_l = 22 * S
    inner_r = W - 26 * S
    top_y = 20 * S
    bot_y = H - 20 * S
    skew = 11 * S
    gap = 7 * S
    cell_w = (inner_r - inner_l - gap * 4) / 5.0

    cells_fill = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cells_glow_m = Image.new("L", (W, H), 0)
    cell_grad = make_grad(W, H, (140, 252, 255, 255), (18, 178, 255, 245))

    for i in range(5):
        cx0 = inner_l + i * (cell_w + gap)
        cx1 = cx0 + cell_w
        c_poly = [(cx0 + skew, top_y), (cx1 + skew, top_y), (cx1, bot_y), (cx0, bot_y)]
        # Dark socket in tray
        ImageDraw.Draw(tray).polygon(c_poly, fill=(14, 30, 62, 200), outline=(42, 118, 180, 120))
        # Luminous cell + pure cyan outer glow mask
        ImageDraw.Draw(cells_glow_m).polygon(c_poly, fill=255)
        cm = Image.new("L", (W, H), 0)
        ImageDraw.Draw(cm).polygon(c_poly, fill=255)
        cl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        cl.paste(cell_grad, (0, 0), cm)
        # Bright top highlight bar inside each cell
        ImageDraw.Draw(cl).line([(cx0 + skew + 3 * S, top_y + 2 * S), (cx1 + skew - 3 * S, top_y + 2 * S)], fill=(255, 255, 255, 210), width=2 * S)
        cells_fill = Image.alpha_composite(cells_fill, cl)

    cells_glow_m = cells_glow_m.filter(ImageFilter.GaussianBlur(radius=6 * S))
    glow_arr = np.zeros((H, W, 4), dtype=np.uint8)
    glow_arr[:, :, 0] = 46
    glow_arr[:, :, 1] = 238
    glow_arr[:, :, 2] = 255
    glow_arr[:, :, 3] = np.clip(np.array(cells_glow_m, dtype=np.float32) * 0.85, 0, 255).astype(np.uint8)
    cells_final = Image.alpha_composite(Image.fromarray(glow_arr, mode="RGBA"), cells_fill)

    tray.resize((w, h), Image.Resampling.LANCZOS).save(os.path.join(HUD_DIR, "hp_chassis.png"))
    cells_final.resize((w, h), Image.Resampling.LANCZOS).save(os.path.join(HUD_DIR, "hp_cells_glow.png"))
    print("Built hp_chassis.png & hp_cells_glow.png")


def build_hud_icons() -> None:
    """Build crisp glowing cyan Clock icon & amber-coral Target Stone icon (96x96)."""
    S = 2
    sz = 96
    W = sz * S
    cx = cy = W * 0.5

    # 1. icon_clock.png
    im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    glow = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    r = 32 * S
    # Octagon badge + clock hands
    oct_pts = [(cx + r * math.cos(math.radians(22.5 + 45 * i)), cy + r * math.sin(math.radians(22.5 + 45 * i))) for i in range(8)]
    gd.polygon(oct_pts, outline=(46, 238, 255, 220), width=4 * S)
    glow = glow.filter(ImageFilter.GaussianBlur(radius=6 * S))
    im = Image.alpha_composite(im, glow)
    d = ImageDraw.Draw(im)
    d.polygon(oct_pts, fill=(14, 38, 82, 230), outline=(110, 248, 255, 255), width=int(2.8 * S))
    d.line([(cx, cy), (cx, cy - 16 * S)], fill=(235, 252, 255, 255), width=3 * S)
    d.line([(cx, cy), (cx + 12 * S, cy + 5 * S)], fill=(70, 242, 255, 255), width=3 * S)
    d.ellipse([cx - 3 * S, cy - 3 * S, cx + 3 * S, cy + 3 * S], fill=(255, 255, 255, 255))
    im.resize((sz, sz), Image.Resampling.LANCZOS).save(os.path.join(HUD_DIR, "icon_clock.png"))

    # 2. icon_target.png (glowing amber-coral hexagonal reticle emblem)
    im2 = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    glow2 = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    gd2 = ImageDraw.Draw(glow2)
    hex_pts = [(cx + r * math.cos(math.radians(30 + 60 * i)), cy + r * math.sin(math.radians(30 + 60 * i))) for i in range(6)]
    gd2.polygon(hex_pts, outline=(255, 118, 84, 220), width=4 * S)
    glow2 = glow2.filter(ImageFilter.GaussianBlur(radius=6 * S))
    im2 = Image.alpha_composite(im2, glow2)
    d2 = ImageDraw.Draw(im2)
    d2.polygon(hex_pts, fill=(64, 20, 42, 230), outline=(255, 165, 108, 255), width=int(2.8 * S))
    # Mini tablet glyph emblem inside
    d2.rounded_rectangle([cx - 12 * S, cy - 15 * S, cx + 12 * S, cy + 15 * S], radius=4 * S, fill=(255, 130, 92, 90), outline=(255, 224, 150, 255), width=2 * S)
    d2.line([(cx - 6 * S, cy - 4 * S), (cx + 6 * S, cy - 4 * S)], fill=(255, 240, 195, 240), width=2 * S)
    d2.line([(cx, cy - 8 * S), (cx, cy + 7 * S)], fill=(255, 240, 195, 240), width=2 * S)
    im2.resize((sz, sz), Image.Resampling.LANCZOS).save(os.path.join(HUD_DIR, "icon_target.png"))
    print("Built icon_clock.png & icon_target.png")


def main() -> None:
    # Asymmetric glowing translucent BRAKE & ACCEL glass pads (mirroring Image 1)
    build_neon_pad(
        "btn_brake_glass.png", 380, 180, pad=22, r=24, chamfer=28, chamfer_corner="tr",
        fill_top=(185, 58, 28, 122), fill_bot=(120, 16, 42, 138),
        rim_core=(255, 198, 136, 255), rim_glow=(255, 76, 38, 255),
        inner_glow_col=(255, 118, 52, 175), bloom_strength=1.25,
    )
    build_neon_pad(
        "btn_brake_glass_pressed.png", 380, 180, pad=22, r=24, chamfer=28, chamfer_corner="tr",
        fill_top=(235, 92, 42, 178), fill_bot=(165, 28, 62, 192),
        rim_core=(255, 240, 205, 255), rim_glow=(255, 110, 56, 255),
        inner_glow_col=(255, 158, 86, 215), bloom_strength=1.45,
    )

    build_neon_pad(
        "btn_accel_glass.png", 380, 180, pad=22, r=24, chamfer=28, chamfer_corner="tl",
        fill_top=(18, 155, 198, 122), fill_bot=(10, 72, 156, 138),
        rim_core=(176, 252, 255, 255), rim_glow=(24, 228, 255, 255),
        inner_glow_col=(54, 238, 255, 175), bloom_strength=1.25,
    )
    build_neon_pad(
        "btn_accel_glass_pressed.png", 380, 180, pad=22, r=24, chamfer=28, chamfer_corner="tl",
        fill_top=(46, 210, 240, 178), fill_bot=(18, 108, 204, 192),
        rim_core=(235, 255, 255, 255), rim_glow=(72, 245, 255, 255),
        inner_glow_col=(128, 252, 255, 215), bloom_strength=1.45,
    )

    # Center Prompt Hologram Card (rounded square matching Image 1 "a" tile)
    build_neon_pad(
        "cue_holo_card.png", 300, 240, pad=24, r=32, chamfer=0, chamfer_corner="",
        fill_top=(14, 34, 72, 156), fill_bot=(7, 16, 42, 182),
        rim_core=(155, 252, 255, 255), rim_glow=(34, 228, 255, 255),
        inner_glow_col=(48, 220, 255, 135), bloom_strength=1.35,
    )

    # Stat Pill Backdrop (translucent dark indigo glass + vivid cyan bloom)
    build_neon_pad(
        "stat_pill_neon.png", 360, 100, pad=14, r=14, chamfer=14, chamfer_corner="br",
        fill_top=(16, 30, 68, 178), fill_bot=(8, 17, 42, 196),
        rim_core=(110, 242, 255, 245), rim_glow=(34, 212, 255, 185),
        inner_glow_col=(44, 198, 255, 85), bloom_strength=1.25,
    )

    build_speedometer_assets()
    build_hp_assets()
    build_hud_icons()


if __name__ == "__main__":
    main()
