"""Install the hand-painted plates over the files the game actually loads.
States such as pressed and disabled are lighting changes of the same painting.
"""
import os
from PIL import Image, ImageEnhance, ImageFilter, ImageOps
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "art")
SRC = r"C:\Users\York\.cursor\projects\i-Projects-Kana-Run-2-0\assets"

RUNNER = {
    "accel": (270, 405, 8, 8, 1),
    "brake": (270, 405, 13, 8, 2),
    "hit_correct": (330, 420, 15, 8, 2),
    "hit_shield": (270, 405, 17, 8, 3),
    "hit_wrong": (330, 420, 9, 8, 2),
    "idle": (270, 405, 10, 8, 2),
    "lane_left": (270, 405, 14, 8, 2),
    "lane_right": (270, 405, 15, 8, 2),
    "run": (270, 405, 8, 8, 1),
}
FEET = {
    "accel": 399, "brake": 399, "hit_correct": 414, "hit_shield": 399,
    "hit_wrong": 414, "idle": 399, "lane_left": 399, "lane_right": 399, "run": 399,
}


def open_src(name):
    return Image.open(os.path.join(SRC, name)).convert("RGBA")


def key_magenta(im):
    a = np.array(im.convert("RGBA")).astype(np.int16)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    mag = (r > 140) & (b > 110) & (g < 130) & ((r - g) > 45) & ((b - g) > 35)
    hard = mag.astype(np.uint8) * 255
    mask = Image.fromarray(hard, "L").filter(ImageFilter.MaxFilter(5))
    alpha = np.array(mask)
    out = a.copy()
    out[:, :, 3] = np.where(alpha > 0, 0, 255)
    img = Image.fromarray(out.astype(np.uint8), "RGBA")
    box = img.getbbox()
    return img.crop(box) if box else img


def fit(im, size):
    return im.resize(size, Image.Resampling.LANCZOS)


def save(im, rel):
    path = os.path.join(ART, rel)
    im.save(path)
    print(rel, im.size)


def grade(im, brightness=1.0, color=1.0):
    out = ImageEnhance.Color(im).enhance(color)
    return ImageEnhance.Brightness(out).enhance(brightness)


def three_lane(track):
    im = fit(track.convert("RGB"), (512, 512))
    px = im.load()
    asphalt = px[40, 40]
    cream = px[256, 20]
    for y in range(512):
        for x in range(230, 282):
            px[x, y] = asphalt
        for edge in (170, 341):
            for dx in range(0, 6):
                px[edge + dx, y] = cream
    return im


def skyline_band(im):
    w, h = im.size
    band = im.crop((0, int(h * 0.52), w, h))
    return fit(band, (2160, 420))


def warm(im):
    arr = np.array(im.convert("RGB")).astype(np.int16)
    arr[:, :, 0] = np.clip(arr[:, :, 0] * 1.15 + 12, 0, 255)
    arr[:, :, 2] = np.clip(arr[:, :, 2] * 0.82, 0, 255)
    return Image.fromarray(arr.astype(np.uint8), "RGB")


def place_feet(pose, fw, fh, ay):
    cell = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
    scale = min((fw * 0.86) / pose.width, (ay - 8) / pose.height)
    nw, nh = max(1, int(pose.width * scale)), max(1, int(pose.height * scale))
    sprite = pose.resize((nw, nh), Image.Resampling.LANCZOS)
    x = (fw - nw) // 2
    y = int(ay) - nh
    cell.paste(sprite, (x, max(0, y)), sprite)
    return cell


def sheet(name, pose):
    fw, fh, frames, cols, rows = RUNNER[name]
    canvas = Image.new("RGBA", (cols * fw, rows * fh), (0, 0, 0, 0))
    frame = place_feet(pose, fw, fh, FEET[name])
    for i in range(frames):
        canvas.paste(frame, ((i % cols) * fw, (i // cols) * fh), frame)
    return canvas


def paint_ui(button, panel, sky, star):
    ui = os.path.join(ART, "ui")
    for name in os.listdir(ui):
        if not name.endswith(".png"):
            continue
        path = os.path.join(ui, name)
        w, h = Image.open(path).size
        low = name.lower()
        if low.startswith("star_"):
            glyph = star
            if "empty" in low:
                glyph = grade(star, 0.55, 0.15)
            im = fit(glyph, (w, h))
        elif any(low.startswith(p) for p in ("btn_", "tab_", "stage_row", "zone_header", "dist_", "mode_", "seg_")):
            src = button
            if "pressed" in low:
                src = grade(button, 0.78)
            elif "disabled" in low or "locked" in low or "inactive" in low:
                src = grade(button, 0.62, 0.35)
            elif "active" in low or "selected" in low or "cleared" in low or "boss" in low:
                src = grade(button, 1.08, 1.15)
            im = fit(src, (w, h))
        elif low in ("select_bg.png", "result_bg.png", "countdown_bg.png"):
            src = sky if low != "result_bg.png" else warm(sky)
            im = fit(src, (w, h))
        elif low.startswith("icon_") or low.startswith("judge_"):
            src = star if "heart" in low or "ok" in low else grade(star, 0.7, 0.4)
            if "timer" in low:
                src = panel
            canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
            glyph = fit(src, (int(w * 0.8), int(h * 0.8)))
            canvas.paste(glyph, ((w - glyph.width) // 2, (h - glyph.height) // 2), glyph)
            im = canvas
        else:
            src = panel
            if "lag" in low:
                src = grade(panel, 0.7, 0.8)
            im = fit(src.convert("RGBA"), (w, h))
        im.save(path)
        print("ui", name, im.size)


def main():
    buildings = {
        "house_a": key_magenta(open_src("kr-bldg-a.jpg")),
        "shop": key_magenta(open_src("kr-bldg-c.jpg")),
        "house_l_cyber": key_magenta(open_src("kr-bldg-b.jpg")),
    }
    record = os.path.join(SRC, "kr-bldg-d.jpg")
    if os.path.exists(record):
        buildings["house_l_record"] = key_magenta(open_src("kr-bldg-d.jpg"))
    else:
        buildings["house_l_record"] = ImageOps.mirror(buildings["house_a"])
    buildings["house_b"] = ImageOps.mirror(buildings["house_l_cyber"])
    buildings["house_r_karaoke"] = ImageOps.mirror(buildings["shop"])
    buildings["house_r_109"] = ImageOps.mirror(buildings["house_a"])
    buildings["house_r_tower"] = buildings["house_l_cyber"]
    sizes = {
        "house_a": (534, 720), "shop": (502, 720), "house_l_record": (483, 720),
        "house_b": (457, 720), "house_r_karaoke": (351, 720), "house_r_109": (364, 720),
        "house_l_cyber": (489, 720), "house_r_tower": (558, 720),
    }
    for name, im in buildings.items():
        save(fit(im, sizes[name]), f"stage/props/{name}.png")

    sky = open_src("kr-sky-only.jpg")
    save(fit(sky, (1080, 1920)), "stage/sky.png")
    save(fit(warm(sky), (1080, 1920)), "stage/sky_zone2.png")
    save(skyline_band(open_src("kr-skyline.jpg")), "stage/far_skyline.png")
    save(three_lane(open_src("kr-track.jpg")), "stage/track_tile.png")
    save(fit(open_src("kr-sidewalk.jpg"), (512, 512)), "stage/sidewalk_tile.png")

    star = key_magenta(open_src("kr-star.jpg"))
    button = open_src("kr-button.jpg")
    panel = open_src("kr-panel.jpg")
    paint_ui(button, panel, sky, star)

    icon = fit(sky, (512, 512)).convert("RGBA")
    runner = key_magenta(open_src("kr-runner.jpg"))
    mark = fit(runner, (280, 420))
    icon.paste(mark, ((512 - mark.width) // 2, 40), mark)
    save(icon, "icon/icon_512.png")

    pose_a = key_magenta(open_src("kr-runner.jpg"))
    pose_b = key_magenta(open_src("kr-runner-b.jpg")) if os.path.exists(os.path.join(SRC, "kr-runner-b.jpg")) else pose_a
    for name in RUNNER:
        pose = pose_b if name in ("run", "accel") else pose_a
        # Alternate the two strides inside the looping run.
        if name in ("run", "accel"):
            fw, fh, frames, cols, rows = RUNNER[name]
            canvas = Image.new("RGBA", (cols * fw, rows * fh), (0, 0, 0, 0))
            frames_img = [place_feet(pose_a, fw, fh, FEET[name]), place_feet(pose_b, fw, fh, FEET[name])]
            for i in range(frames):
                frame = frames_img[i % 2]
                canvas.paste(frame, ((i % cols) * fw, (i // cols) * fh), frame)
            save(canvas, f"runner/{name}.png")
        else:
            save(sheet(name, pose), f"runner/{name}.png")


if __name__ == "__main__":
    main()
