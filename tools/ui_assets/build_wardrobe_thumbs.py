#!/usr/bin/env python3
"""
Builds crisp 48x48 picture-box thumbnails for every active `new_v4` wardrobe item
from frame 0 (DOWN / IDLE) of the 96x128 4x4 spritesheets in sprites/new/.
Composites eyes/mouth onto the cropped blank face base and hair_back+hair_front
so every clothing/feature tile is instantly recognizable without text labels!
Also ensures every wardrobe item in wardrobe_catalog.json has price_usd = 0 (free).
"""
import json
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CATALOG = os.path.join(ROOT, "game", "assets", "paper_doll", "wardrobe_catalog.json")
SPRITES = os.path.join(ROOT, "game", "assets", "paper_doll", "sprites", "new")
OUT_DIR = os.path.join(ROOT, "game", "assets", "ui", "wardrobe_thumbs")
QA_DIR = os.path.join(ROOT, "qa_output", "ui_assets_preview")
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(QA_DIR, exist_ok=True)

SIZE = 48


def frame0(path: str) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    return im.crop((0, 0, min(96, im.width), min(128, im.height)))


def fit_crop(im: Image.Image, pad: int = 2, box_override=None) -> Image.Image:
    bbox = box_override if box_override is not None else im.getbbox()
    if not bbox:
        return Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    crop = im.crop(bbox)
    cw, ch = crop.size
    target = SIZE - pad * 2
    scale = min(target / cw, target / ch)
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    crop = crop.resize((nw, nh), Image.NEAREST)
    out = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    out.alpha_composite(crop, ((SIZE - nw) // 2, (SIZE - nh) // 2))
    return out


def tint_iris(iris_im: Image.Image, hex_color: str) -> Image.Image:
    r = int(hex_color[1:3], 16)
    g = int(hex_color[3:5], 16)
    b = int(hex_color[5:7], 16)
    px = iris_im.load()
    out = iris_im.copy()
    opx = out.load()
    for y in range(out.height):
        for x in range(out.width):
            cr, cg, cb, ca = px[x, y]
            if ca > 0:
                lum = (cr + cg + cb) / (3.0 * 255.0)
                opx[x, y] = (int(r * lum), int(g * lum), int(b * lum), ca)
    return out


def main():
    with open(CATALOG, "r", encoding="utf-8") as f:
        data = json.load(f)

    # Set ALL items to free (price_usd = 0)
    changed = 0
    for it in data.get("items", []):
        if it.get("price_usd", 0) != 0:
            it["price_usd"] = 0
            changed += 1
    with open(CATALOG, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)
        f.write("\n")
    print(f"Updated {changed} item(s) to price_usd = 0 (all clothes free).")

    face_base = frame0(os.path.join(SPRITES, "bodies", "body_female_neckless_slim.png"))
    thumbs = []

    # Bodies
    for b in data.get("bodies", []):
        bid = b["id"]
        bp = os.path.join(SPRITES, "bodies", f"{bid}.png")
        if os.path.exists(bp):
            th = fit_crop(frame0(bp), pad=2, box_override=(28, 22, 68, 124))
            th.save(os.path.join(OUT_DIR, f"{bid}.png"))
            thumbs.append((bid, th))

    # Items marked new_v4
    for it in data.get("items", []):
        if it.get("status") != "new_v4":
            continue
        iid = it["id"]
        slot = it["slot"]
        th = None
        if slot == "eyes":
            bp = os.path.join(SPRITES, "eyes_base", f"{iid}_tintmask.png")
            ip = os.path.join(SPRITES, "eyes_iris", f"{iid}_tintmask.png")
            if os.path.exists(bp) and os.path.exists(ip):
                comp = face_base.copy()
                comp.alpha_composite(tint_iris(frame0(ip), "#ff4d9e"))
                comp.alpha_composite(frame0(bp))
                th = fit_crop(comp, pad=1, box_override=(33, 35, 63, 59))
        elif slot == "mouth":
            mp = os.path.join(SPRITES, "mouths", f"{iid}.png")
            if os.path.exists(mp):
                comp = face_base.copy()
                comp.alpha_composite(frame0(mp))
                th = fit_crop(comp, pad=1, box_override=(36, 42, 60, 62))
        elif slot == "hair":
            hb = os.path.join(SPRITES, "hair_back", f"{iid}.png")
            hf = os.path.join(SPRITES, "hair_front", f"{iid}.png")
            comp = Image.new("RGBA", (96, 128), (0, 0, 0, 0))
            if os.path.exists(hb):
                comp.alpha_composite(frame0(hb))
            if os.path.exists(hf):
                comp.alpha_composite(frame0(hf))
            th = fit_crop(comp, pad=2)
        elif slot in ("top", "bottom", "footwear", "headwear"):
            folder = {"top": "tops", "bottom": "bottoms", "footwear": "footwear", "headwear": "headwear"}[slot]
            sp = os.path.join(SPRITES, folder, f"{iid}.png")
            if os.path.exists(sp):
                th = fit_crop(frame0(sp), pad=2)
        if th is not None:
            th.save(os.path.join(OUT_DIR, f"{iid}.png"))
            thumbs.append((iid, th))

    # QA contact sheet
    cols = 8
    rows = (len(thumbs) + cols - 1) // cols
    cell = 56
    sheet = Image.new("RGBA", (cols * cell + 16, rows * cell + 16), (22, 16, 42, 255))
    dr = ImageDraw.Draw(sheet)
    for i, (tid, im) in enumerate(thumbs):
        x = 8 + (i % cols) * cell
        y = 8 + (i // cols) * cell
        dr.rectangle((x + 2, y + 2, x + cell - 2, y + cell - 2), fill=(38, 26, 68, 255), outline=(120, 86, 180, 255))
        sheet.alpha_composite(im, (x + 4, y + 4))
    out_sheet = os.path.join(QA_DIR, "wardrobe_thumbs_sheet.png")
    sheet.save(out_sheet)
    print(f"Generated {len(thumbs)} wardrobe thumbnails -> {OUT_DIR}")


if __name__ == "__main__":
    main()
