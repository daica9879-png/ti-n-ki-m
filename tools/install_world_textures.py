"""Convert Nano Banana 3 world textures & 360 cosmic skybox into clean Godot PNGs.

Ensures seamless edge wrap on tileable ground textures and smooth 0/360 horizontal
continuity on the 2048x1024 equirectangular PanoramaSkyMaterial skybox.
"""

from __future__ import annotations

from pathlib import Path
import numpy as np
from PIL import Image

BRAIN = Path(r"C:\Users\Admin\.gemini\antigravity\brain\47620a8b-bb2f-429f-b14b-72cceaa4f02f")
OUT = Path(r"c:\dev\tutien-25d\assets\textures")
OUT.mkdir(parents=True, exist_ok=True)


def make_seamless_horizontal(arr: np.ndarray, blend_px: int = 64) -> np.ndarray:
    """Blends left/right seam across a strip so 360 equirectangular sky wraps invisibly."""
    h, w, c = arr.shape
    out = arr.astype(np.float32).copy()
    rolled = np.roll(out, w // 2, axis=1)
    # Only blend within a narrow band centered on the seam (rolled center -> original edges)
    half = w // 2
    for dx in range(-blend_px, blend_px):
        alpha = 0.5 * (1.0 + np.cos(np.pi * dx / blend_px))  # 1 at seam, 0 at edge
        x_seam = (half + dx) % w
        left_ref = rolled[:, (half - blend_px + dx) % w, :]
        right_ref = rolled[:, (half + blend_px + dx) % w, :]
        target = 0.5 * (left_ref + right_ref)
        rolled[:, x_seam, :] = rolled[:, x_seam, :] * (1.0 - 0.55 * alpha) + target * (0.55 * alpha)
    return np.clip(np.roll(rolled, -(w // 2), axis=1), 0, 255).astype(np.uint8)


def make_seamless_tile_2d(arr: np.ndarray, blend_px: int = 44) -> np.ndarray:
    """Applies subtle mirrored-free edge cross-fade on X and Y edges for zero visible tiling seams."""
    out = arr.astype(np.float32).copy()
    h, w, _ = out.shape
    # Horizontal wrap feather
    for i in range(blend_px):
        t = i / float(blend_px)  # 0 at edge -> 1 inside
        w_blend = 0.5 * (1.0 - t)
        left = out[:, i, :].copy()
        right = out[:, w - 1 - i, :].copy()
        out[:, i, :] = left * (1.0 - w_blend) + right * w_blend
        out[:, w - 1 - i, :] = right * (1.0 - w_blend) + left * w_blend
    # Vertical wrap feather
    for i in range(blend_px):
        t = i / float(blend_px)
        w_blend = 0.5 * (1.0 - t)
        top = out[i, :, :].copy()
        bot = out[h - 1 - i, :, :].copy()
        out[i, :, :] = top * (1.0 - w_blend) + bot * w_blend
        out[h - 1 - i, :, :] = bot * (1.0 - w_blend) + top * w_blend
    return np.clip(out, 0, 255).astype(np.uint8)


def main() -> None:
    jobs = [
        ("tex_bamboo_floor_1796846681508.jpg", "tex_bamboo_floor.png", (1024, 1024), "tile"),
        ("tex_courtyard_stone_1796846697805.jpg", "tex_courtyard_stone.png", (1024, 1024), "tile"),
        ("tex_sword_grave_earth_1796846705940.jpg", "tex_sword_grave_earth.png", (1024, 1024), "tile"),
        ("tex_cosmic_asteroid_1796846713438.jpg", "tex_cosmic_asteroid.png", (1024, 1024), "tile"),
        ("sky_cosmic_nebula_1796846690866.jpg", "sky_cosmic_nebula.png", (2048, 1024), "sky"),
    ]
    for src_name, dst_name, size, mode in jobs:
        src = BRAIN / src_name
        if not src.exists():
            raise FileNotFoundError(f"Missing generated image: {src}")
        img = Image.open(src).convert("RGB").resize(size, Image.Resampling.LANCZOS)
        arr = np.asarray(img)
        if mode == "tile":
            arr = make_seamless_tile_2d(arr, blend_px=36)
        else:
            arr = make_seamless_horizontal(arr, blend_px=72)
        out_path = OUT / dst_name
        Image.fromarray(arr).save(out_path, optimize=True)
        print(f"[TEX] {dst_name:28s} -> {size[0]}x{size[1]} ({out_path.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
