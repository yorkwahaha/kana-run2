"""Generate high-resolution anti-aliased Cyber Tokyo Frosted-Glass 9-slice UI assets.
Matches the chamfered neon glass aesthetic from Style 1 concept art.
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT_DIR = os.path.join("art", "ui", "cyber")
os.makedirs(OUT_DIR, exist_ok=True)


def chamfer_poly(x0: float, y0: float, x1: float, y1: float, c: float) -> list[tuple[float, float]]:
    return [
        (x0 + c, y0),
        (x1 - c, y0),
        (x1, y0 + c),
        (x1, y1 - c),
        (x1 - c, y1),
        (x0 + c, y1),
        (x0, y1 - c),
        (x0, y0 + c),
    ]


def make_vertical_gradient(w: int, h: int, top_rgba: tuple, bot_rgba: tuple) -> Image.Image:
    t = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None, None]
    top = np.array(top_rgba, dtype=np.float32)[None, None, :]
    bot = np.array(bot_rgba, dtype=np.float32)[None, None, :]
    arr = np.broadcast_to(top * (1.0 - t) + bot * t, (h, w, 4)).clip(0, 255).astype(np.uint8)
    return Image.fromarray(arr, mode="RGBA")


def build_chamfer_glass(
    filename: str,
    w: int,
    h: int,
    pad: int,
    chamfer: int,
    top_col: tuple,
    bot_col: tuple,
    rim_col: tuple,
    glow_col: tuple,
    rim_width: float = 3.0,
    glow_blur: float = 9.0,
    top_sheen: int = 44,
    bracket_col: tuple | None = None,
    left_bar_col: tuple | None = None,
) -> None:
    """Render an anti-aliased 2x supersampled chamfered frosted-glass 9-patch asset."""
    S = 2
    W, H = w * S, h * S
    P = pad * S
    C = chamfer * S
    poly = chamfer_poly(P, P, W - 1 - P, H - 1 - P, C)
    inner_poly = chamfer_poly(P + 4 * S, P + 4 * S, W - 1 - P - 4 * S, H - 1 - P - 4 * S, max(2, C - 3 * S))

    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))

    # 1. Soft outer neon bloom
    if glow_col[3] > 0:
        glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        gd.polygon(poly, outline=glow_col, width=int(round((rim_width + 3.0) * S)))
        glow = glow.filter(ImageFilter.GaussianBlur(radius=glow_blur * S))
        canvas = Image.alpha_composite(canvas, glow)

    # 2. Clipped vertical glass gradient interior
    grad = make_vertical_gradient(W, H, top_col, bot_col)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)

    # Smooth vertical glass reflection in upper region (scales cleanly in 9-slice at any aspect ratio)
    if top_sheen > 0:
        sheen_y = np.linspace(1.0, 0.0, H, dtype=np.float32)[:, None, None]
        sheen_band = np.clip((sheen_y - 0.56) / 0.44, 0.0, 1.0)
        sheen_alpha = (sheen_band * float(top_sheen)).clip(0, 255).astype(np.uint8)
        sheen_arr = np.zeros((H, W, 4), dtype=np.uint8)
        sheen_arr[:, :, :3] = 255
        sheen_arr[:, :, 3] = sheen_alpha[:, :, 0]
        grad = Image.alpha_composite(grad, Image.fromarray(sheen_arr, mode="RGBA"))

    interior = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    interior.paste(grad, (0, 0), mask)
    canvas = Image.alpha_composite(canvas, interior)

    # 3. Inner subtle dark/bright hairline bevel
    bevel = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bevel)
    bd.polygon(inner_poly, outline=(255, 255, 255, 34), width=S)
    # Bright top specular edge line
    bd.line(
        [(P + C + 2 * S, P + 2 * S), (W - 1 - P - C - 2 * S, P + 2 * S)],
        fill=(255, 255, 255, 130),
        width=max(2, S),
    )
    canvas = Image.alpha_composite(canvas, bevel)

    # 4. Crisp outer neon border along chamfered polygon
    border = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rd = ImageDraw.Draw(border)
    rw = max(2, int(round(rim_width * S)))
    # Draw closed polygon segments cleanly
    pts = poly + [poly[0]]
    rd.line(pts, fill=rim_col, width=rw, joint="curve")
    canvas = Image.alpha_composite(canvas, border)

    # 5. Optional corner cyber brackets / left accent bar
    accents = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ad = ImageDraw.Draw(accents)
    if bracket_col is not None:
        bl = 12 * S
        bt = 3 * S
        x0, y0, x1, y1 = P - 1, P - 1, W - 1 - P + 1, H - 1 - P + 1
        # Top chamfer highlight ticks
        ad.line([(x0 + C, y0), (x0 + C + bl, y0)], fill=bracket_col, width=bt)
        ad.line([(x1 - C - bl, y0), (x1 - C, y0)], fill=bracket_col, width=bt)
        ad.line([(x0 + C, y1), (x0 + C + bl, y1)], fill=bracket_col, width=bt)
        ad.line([(x1 - C - bl, y1), (x1 - C, y1)], fill=bracket_col, width=bt)
    if left_bar_col is not None:
        bx0 = P + 6 * S
        by0 = P + C + 4 * S
        by1 = H - 1 - P - C - 4 * S
        if by1 > by0:
            ad.rounded_rectangle([bx0, by0, bx0 + 4 * S, by1], radius=2 * S, fill=left_bar_col)
    canvas = Image.alpha_composite(canvas, accents)

    out = canvas.resize((w, h), Image.Resampling.LANCZOS)
    out.save(os.path.join(OUT_DIR, filename))
    print(f"Built {filename} ({w}x{h})")


def main() -> None:
    # 1. Main Menu / Dialog Frosted Cyber Panel (256x256, 9-patch margin ~44px)
    build_chamfer_glass(
        "panel_glass.png", 256, 256, pad=14, chamfer=22,
        top_col=(14, 24, 54, 236), bot_col=(7, 12, 30, 246),
        rim_col=(54, 236, 255, 245), glow_col=(20, 210, 255, 130),
        rim_width=3.2, glow_blur=8.5, top_sheen=24,
        bracket_col=(255, 212, 102, 240),
    )

    # 2. Primary Cyan / Accel Frosted Glass Buttons (256x120, margin 36px)
    build_chamfer_glass(
        "btn_cyan_normal.png", 256, 120, pad=12, chamfer=16,
        top_col=(18, 104, 146, 232), bot_col=(9, 44, 78, 242),
        rim_col=(62, 244, 255, 255), glow_col=(24, 225, 255, 165),
        rim_width=3.2, glow_blur=8.0, top_sheen=52,
    )
    build_chamfer_glass(
        "btn_cyan_hover.png", 256, 120, pad=12, chamfer=16,
        top_col=(28, 138, 188, 240), bot_col=(14, 62, 106, 248),
        rim_col=(150, 252, 255, 255), glow_col=(54, 240, 255, 215),
        rim_width=3.6, glow_blur=9.5, top_sheen=68,
        bracket_col=(255, 232, 140, 240),
    )
    build_chamfer_glass(
        "btn_cyan_pressed.png", 256, 120, pad=12, chamfer=16,
        top_col=(42, 168, 214, 245), bot_col=(18, 86, 134, 250),
        rim_col=(220, 255, 255, 255), glow_col=(80, 245, 255, 240),
        rim_width=3.8, glow_blur=10.0, top_sheen=80,
    )

    # 3. Coral / Amber-Red Brake Glass Buttons (matches BRAKE in reference)
    build_chamfer_glass(
        "btn_coral_normal.png", 256, 120, pad=12, chamfer=16,
        top_col=(148, 52, 42, 232), bot_col=(72, 20, 32, 242),
        rim_col=(255, 118, 76, 255), glow_col=(255, 82, 64, 175),
        rim_width=3.2, glow_blur=8.5, top_sheen=48,
    )
    build_chamfer_glass(
        "btn_coral_hover.png", 256, 120, pad=12, chamfer=16,
        top_col=(185, 68, 52, 242), bot_col=(96, 28, 42, 248),
        rim_col=(255, 168, 115, 255), glow_col=(255, 108, 80, 220),
        rim_width=3.6, glow_blur=9.5, top_sheen=64,
    )
    build_chamfer_glass(
        "btn_coral_pressed.png", 256, 120, pad=12, chamfer=16,
        top_col=(220, 92, 62, 248), bot_col=(128, 36, 52, 250),
        rim_col=(255, 220, 170, 255), glow_col=(255, 135, 92, 245),
        rim_width=3.8, glow_blur=10.0, top_sheen=78,
    )

    # 4. Secondary Indigo-Slate Glass Buttons
    build_chamfer_glass(
        "btn_slate_normal.png", 256, 120, pad=12, chamfer=14,
        top_col=(22, 36, 76, 228), bot_col=(12, 20, 48, 240),
        rim_col=(74, 178, 248, 220), glow_col=(36, 148, 255, 95),
        rim_width=2.6, glow_blur=6.5, top_sheen=36,
    )
    build_chamfer_glass(
        "btn_slate_hover.png", 256, 120, pad=12, chamfer=14,
        top_col=(34, 58, 116, 240), bot_col=(18, 32, 74, 248),
        rim_col=(255, 207, 92, 250), glow_col=(255, 188, 64, 155),
        rim_width=3.2, glow_blur=8.0, top_sheen=52,
    )
    build_chamfer_glass(
        "btn_slate_pressed.png", 256, 120, pad=12, chamfer=14,
        top_col=(48, 78, 145, 246), bot_col=(24, 42, 92, 250),
        rim_col=(255, 228, 130, 255), glow_col=(255, 204, 88, 195),
        rim_width=3.4, glow_blur=8.5, top_sheen=66,
    )
    build_chamfer_glass(
        "btn_slate_disabled.png", 256, 120, pad=12, chamfer=14,
        top_col=(15, 20, 38, 195), bot_col=(10, 14, 28, 210),
        rim_col=(68, 84, 118, 135), glow_col=(0, 0, 0, 0),
        rim_width=2.0, glow_blur=0.0, top_sheen=12,
    )

    # 5. Emerald Lock Button & Magenta Retry/Restart Button
    build_chamfer_glass(
        "btn_emerald_on.png", 256, 120, pad=12, chamfer=14,
        top_col=(14, 116, 98, 238), bot_col=(8, 56, 54, 246),
        rim_col=(52, 245, 197, 255), glow_col=(40, 235, 185, 180),
        rim_width=3.2, glow_blur=8.5, top_sheen=54,
    )
    build_chamfer_glass(
        "btn_magenta_normal.png", 256, 120, pad=12, chamfer=14,
        top_col=(92, 30, 88, 234), bot_col=(46, 16, 56, 244),
        rim_col=(255, 96, 178, 250), glow_col=(255, 72, 165, 145),
        rim_width=3.0, glow_blur=8.0, top_sheen=44,
    )
    build_chamfer_glass(
        "btn_magenta_pressed.png", 256, 120, pad=12, chamfer=14,
        top_col=(135, 42, 122, 244), bot_col=(68, 22, 78, 250),
        rim_col=(255, 165, 218, 255), glow_col=(255, 96, 185, 210),
        rim_width=3.4, glow_blur=9.0, top_sheen=66,
    )

    # 6. Amber / Gold Highlight Tab & Equipped Card
    build_chamfer_glass(
        "tab_gold_active.png", 256, 108, pad=10, chamfer=14,
        top_col=(44, 62, 118, 242), bot_col=(22, 34, 72, 248),
        rim_col=(255, 208, 92, 255), glow_col=(255, 186, 56, 155),
        rim_width=3.2, glow_blur=7.5, top_sheen=52,
    )

    # 7. Shop / Select / Result Cards (256x112, margin 26px)
    build_chamfer_glass(
        "card_glass.png", 256, 112, pad=8, chamfer=12,
        top_col=(16, 28, 62, 226), bot_col=(10, 17, 40, 238),
        rim_col=(68, 178, 245, 185), glow_col=(28, 140, 235, 70),
        rim_width=2.2, glow_blur=5.0, top_sheen=24,
        left_bar_col=(54, 236, 255, 220),
    )
    build_chamfer_glass(
        "card_glass_active.png", 256, 112, pad=8, chamfer=12,
        top_col=(24, 48, 94, 238), bot_col=(14, 28, 58, 246),
        rim_col=(255, 208, 92, 245), glow_col=(255, 192, 64, 130),
        rim_width=2.8, glow_blur=6.5, top_sheen=38,
        left_bar_col=(255, 208, 92, 255),
    )

    # 8. Center Prompt Cue Hologram Box ("a") & Top Stat Pills
    build_chamfer_glass(
        "cue_card_glass.png", 256, 160, pad=10, chamfer=18,
        top_col=(14, 28, 60, 224), bot_col=(7, 15, 36, 236),
        rim_col=(82, 246, 255, 255), glow_col=(36, 225, 255, 195),
        rim_width=3.2, glow_blur=9.0, top_sheen=44,
        bracket_col=(210, 252, 255, 210),
    )
    build_chamfer_glass(
        "stat_pill_glass.png", 256, 80, pad=8, chamfer=11,
        top_col=(14, 26, 58, 218), bot_col=(8, 15, 38, 232),
        rim_col=(64, 214, 255, 225), glow_col=(24, 190, 255, 115),
        rim_width=2.2, glow_blur=5.5, top_sheen=30,
    )
    build_chamfer_glass(
        "listen_pill_glass.png", 220, 64, pad=6, chamfer=10,
        top_col=(20, 54, 96, 232), bot_col=(12, 32, 66, 240),
        rim_col=(76, 242, 255, 245), glow_col=(28, 210, 255, 135),
        rim_width=2.2, glow_blur=4.5, top_sheen=38,
    )


if __name__ == "__main__":
    main()
