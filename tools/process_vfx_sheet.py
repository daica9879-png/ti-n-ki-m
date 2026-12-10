"""Post-process Nano Banana 3 generated character sprites and 4x4 VFX flipbooks for Godot 4.7.

- Character sprites (chroma-key green #00FF00): HSV + flood-fill / spill-suppressed alpha matting,
  tightly cropped with balanced padding and bottom-aligned feet/center.
- VFX 4x4 flipbooks (pure black #000000): resampled to exact 1024x1024, black-floor noise crushed,
  alpha derived smoothly from max RGB luminance (so they work cleanly in both additive & alpha-blend
  HDR Godot 4.7 shaders without rectangular black boxes).
"""

from __future__ import annotations

import argparse
from pathlib import Path
import numpy as np
from PIL import Image


def process_chroma_sprite(src: Path, dst: Path, out_size: int = 512) -> None:
    img = Image.open(src).convert("RGBA")
    arr = np.asarray(img, dtype=np.float32) / 255.0
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]

    # Green-screen dominance score (handles JPEG compression fringes cleanly)
    max_rb = np.maximum(r, b)
    green_excess = g - max_rb

    # Soft alpha matte: pure green has green_excess > 0.35; fringe lies in [0.08, 0.32]
    alpha = np.clip(1.0 - (green_excess - 0.10) / 0.22, 0.0, 1.0)
    # Keep dark pixels opaque unless strongly green
    is_dark_non_green = (g < 0.25) & (green_excess < 0.15)
    alpha = np.where(is_dark_non_green, 1.0, alpha)

    # Despill green fringe on semi-transparent edge pixels
    despilled_g = np.minimum(g, max_rb + 0.04)
    edge_mask = (alpha < 0.98) | (green_excess > 0.08)
    g_out = np.where(edge_mask, despilled_g, g)

    # Kill very faint background speckles
    alpha = np.where(alpha < 0.06, 0.0, alpha)

    rgba = np.stack([r, g_out, b, alpha], axis=-1)
    out_img = Image.fromarray(np.clip(rgba * 255.0, 0, 255).astype(np.uint8), "RGBA")

    # Tight crop around visible silhouette with 6% margin, fit into square canvas
    bbox = out_img.getbbox()
    if bbox:
        cropped = out_img.crop(bbox)
    else:
        cropped = out_img

    cw, ch = cropped.size
    pad_target = int(out_size * 0.90)
    scale = min(pad_target / max(1, cw), pad_target / max(1, ch))
    nw, nh = max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    ox = (out_size - nw) // 2
    oy = out_size - nh - int(out_size * 0.04)
    canvas.paste(resized, (ox, max(0, oy)), resized)

    dst.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(dst, "PNG", optimize=True)
    print(f"[SPRITE] {src.name} -> {dst} ({out_size}x{out_size})")


def process_vfx_flipbook(src: Path, dst: Path, out_size: int = 1024, grid: int = 4) -> None:
    img = Image.open(src).convert("RGB")
    if img.size != (out_size, out_size):
        img = img.resize((out_size, out_size), Image.Resampling.LANCZOS)

    arr = np.asarray(img, dtype=np.float32) / 255.0
    # Crush JPEG dark-block compression noise (< 0.045) to pure 0
    luma_max = np.max(arr, axis=-1)
    floor = 0.045
    clean_scale = np.clip((luma_max - floor) / (1.0 - floor), 0.0, 1.0)
    # Smooth power curve so soft glows remain lush while edges hit pure 0
    alpha = np.power(clean_scale, 0.85)

    # Soft vignette edge-feather inside every 4x4 cell so no frame bleeds across borders
    cell = out_size // grid
    border_px = max(4, int(cell * 0.035))
    ramp = np.ones(cell, dtype=np.float32)
    t = np.linspace(0.0, 1.0, border_px, dtype=np.float32)
    ramp[:border_px] = t
    ramp[-border_px:] = t[::-1]
    cell_mask = np.outer(ramp, ramp)
    full_mask = np.tile(cell_mask, (grid, grid))

    alpha = alpha * full_mask

    # Boost RGB slightly where alpha > 0 to avoid dark fringes when alpha-blended
    rgb = np.clip((arr - floor * 0.6) / (1.0 - floor * 0.6), 0.0, 1.0) * full_mask[:, :, None]

    rgba = np.concatenate([rgb, alpha[:, :, None]], axis=-1)
    out_img = Image.fromarray(np.clip(rgba * 255.0, 0, 255).astype(np.uint8), "RGBA")

    dst.parent.mkdir(parents=True, exist_ok=True)
    out_img.save(dst, "PNG", optimize=True)
    print(f"[VFX 4x4] {src.name} -> {dst} ({out_size}x{out_size})")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--mode", choices=["sprite", "vfx"], required=True)
    parser.add_argument("--src", type=Path, required=True)
    parser.add_argument("--dst", type=Path, required=True)
    parser.add_argument("--size", type=int, default=0)
    args = parser.parse_args()

    if args.mode == "sprite":
        process_chroma_sprite(args.src, args.dst, args.size or 512)
    else:
        process_vfx_flipbook(args.src, args.dst, args.size or 1024)


if __name__ == "__main__":
    main()
