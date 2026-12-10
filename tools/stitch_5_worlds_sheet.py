"""Stitches the 5 live Forward+ AAA Fusion screenshots into 1 labeled Showcase Contact Sheet."""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

BRAIN = Path(r"C:\Users\Admin\.gemini\antigravity\brain\47620a8b-bb2f-429f-b14b-72cceaa4f02f")
SHOTS = BRAIN / "scratch" / "fusion_shots"
OUT = BRAIN / "aaa_fusion_8worlds_showcase.png"


def main() -> None:
    items = [
        ("01_sunset_town_npcs.png", "1. TRUC HAI CO TRAN (Sunset [F9] · 5 Rigged Hub NPCs · Spirit Mount [H] · Lanterns)"),
        ("02_tuyet_vuc.png", "2. TUYET VUC HAN PHONG (New Biome #6 · 240m Glacial Peaks + Snowfall [F10])"),
        ("03_huyet_hai.png", "3. HUYET HAI MA VUC (New Biome #7 · 260m Blood Moon + Crimson Sea + Iron Chains)"),
        ("04_thai_co_phe_tich.png", "4. THAI CO PHE TICH (New Biome #8 · 300m Ancient Temple Ruins + Colossus Sword)"),
        ("05_cosmic_calligraphy.png", "5. TINH KHONG VU TRU (640m · 12-Realm Dap Thien · 24-Bone Co Than Hero · Calligraphy [R])"),
    ]

    tile_w, tile_h = 960, 540
    banner_w, banner_h = 1920, 1080
    pad = 16
    hdr_h = 34
    canvas_w = tile_w * 2 + pad * 3
    canvas_h = (tile_h + hdr_h) * 2 + (banner_h + hdr_h) + pad * 4

    canvas = Image.new("RGB", (canvas_w, canvas_h), (10, 14, 22))
    draw = ImageDraw.Draw(canvas)
    try:
        font = ImageFont.truetype("arialbd.ttf", 19)
    except Exception:
        font = ImageFont.load_default()

    for idx in range(4):
        fname, caption = items[idx]
        img = Image.open(SHOTS / fname).convert("RGB").resize((tile_w, tile_h), Image.Resampling.LANCZOS)
        col, row = idx % 2, idx // 2
        x = pad + col * (tile_w + pad)
        y = pad + row * (tile_h + hdr_h + pad)
        draw.rectangle([x, y, x + tile_w, y + hdr_h], fill=(22, 28, 44))
        draw.text((x + 12, y + 6), caption, fill=(248, 226, 148), font=font)
        canvas.paste(img, (x, y + hdr_h))

    fname5, caption5 = items[4]
    img5 = Image.open(SHOTS / fname5).convert("RGB").resize((banner_w, banner_h), Image.Resampling.LANCZOS)
    bx, by = pad, pad + 2 * (tile_h + hdr_h + pad)
    draw.rectangle([bx, by, bx + banner_w, by + hdr_h], fill=(38, 20, 48))
    draw.text((bx + 14, by + 6), caption5, fill=(255, 224, 132), font=font)
    canvas.paste(img5, (bx, by + hdr_h))

    canvas.save(OUT, optimize=True)
    print(f"[SHEET] Saved AAA Fusion Showcase -> {OUT} ({canvas.size[0]}x{canvas.size[1]})")


if __name__ == "__main__":
    main()
