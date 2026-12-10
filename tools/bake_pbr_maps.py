"""PBR Material & Painted Foliage Card Forge + Tangent-Space Normal/Roughness Baker.

1. Installs freshly generated Nano Banana 3 albedos (tex_ancient_plaster_wall, tex_bark_ancient_pine)
   and supersampled painterly PBR trim textures (roof tiles, carved lacquer wood, weathered jade stone,
   cosmic ruin pillar) into assets/textures/.
2. Generates crisp 1024x1024 RGBA Alpha-Cutout Painted Foliage Cards (with RGB edge dilation
   so mipmaps have ZERO halo fringe in Godot 4.7 Forward+!):
   - tex_peach_blossom_card.png (delicate hanging pink/ivory 5-petal peach blossoms + twigs)
   - tex_pine_needle_card.png   (Eastern ink-wash horizontal layered mountain pine needle fans)
   - tex_bamboo_leaf_card.png   (slender pointed emerald/chartreuse bamboo leaf sprays)
3. Bakes real tangent-space OpenGL _normal.png & _roughness.png maps (scipy Sobel + multi-scale detail)
   for EVERY terrain & architectural albedo texture!
"""

from __future__ import annotations

import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, sobel, distance_transform_edt

BRAIN = Path(r"C:\Users\Admin\.gemini\antigravity\brain\47620a8b-bb2f-429f-b14b-72cceaa4f02f")
TEX_DIR = Path(r"c:\dev\tutien-25d\assets\textures")
TEX_DIR.mkdir(parents=True, exist_ok=True)


def make_seamless_2d(arr: np.ndarray, blend_px: int = 40) -> np.ndarray:
    out = arr.astype(np.float32).copy()
    h, w, _ = out.shape
    for i in range(blend_px):
        w_b = 0.5 * (1.0 - i / float(blend_px))
        l, r = out[:, i, :].copy(), out[:, w - 1 - i, :].copy()
        out[:, i, :] = l * (1.0 - w_b) + r * w_b
        out[:, w - 1 - i, :] = r * (1.0 - w_b) + l * w_b
    for i in range(blend_px):
        w_b = 0.5 * (1.0 - i / float(blend_px))
        t, b = out[i, :, :].copy(), out[h - 1 - i, :, :].copy()
        out[i, :, :] = t * (1.0 - w_b) + b * w_b
        out[h - 1 - i, :, :] = b * (1.0 - w_b) + t * w_b
    return np.clip(out, 0, 255).astype(np.uint8)


def fbm_2d(size: int, seed: int, octaves: int = 5, base_freq: float = 4.0) -> np.ndarray:
    """Fast tileable periodic FBM noise in [0, 1]."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 0.5
    norm = 0.0
    freq = base_freq
    for _ in range(octaves):
        g_sz = max(2, int(freq))
        grid = rng.random((g_sz, g_sz), dtype=np.float32)
        fx = (xx * g_sz) % g_sz
        fy = (yy * g_sz) % g_sz
        ix0 = np.floor(fx).astype(np.int32)
        iy0 = np.floor(fy).astype(np.int32)
        ix1 = (ix0 + 1) % g_sz
        iy1 = (iy0 + 1) % g_sz
        tx = fx - ix0
        ty = fy - iy0
        sx = tx * tx * (3.0 - 2.0 * tx)
        sy = ty * ty * (3.0 - 2.0 * ty)
        v00 = grid[iy0, ix0]
        v10 = grid[iy0, ix1]
        v01 = grid[iy1, ix0]
        v11 = grid[iy1, ix1]
        v = (v00 * (1 - sx) + v10 * sx) * (1 - sy) + (v01 * (1 - sx) + v11 * sx) * sy
        acc += v * amp
        norm += amp
        amp *= 0.52
        freq *= 2.0
    return acc / max(1e-6, norm)


def dilate_alpha_rgb(rgba: np.ndarray) -> np.ndarray:
    """Bleeds nearest valid opaque pixel RGB into transparent regions so mipmaps never have dark/white halos."""
    mask = rgba[:, :, 3] > 28
    if not np.any(mask) or np.all(mask):
        return rgba
    _, indices = distance_transform_edt(~mask, return_indices=True)
    out = rgba.copy()
    for c in range(3):
        out[:, :, c] = np.where(mask, rgba[:, :, c], rgba[indices[0], indices[1], c])
    return out


# ==============================================================================
# 1. ARCHITECTURAL & MATERIAL PBR TRIM TEXTURES (1024x1024 SEAMLESS)
# ==============================================================================
def synth_roof_tiles_jade(size: int = 1024) -> np.ndarray:
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    n1 = fbm_2d(size, 101, 5, 6.0)
    n2 = fbm_2d(size, 102, 4, 18.0)

    cols = 16.0
    rows = 12.0
    # Cylindrical barrel tile rib profile across X + stepped scalloped overlaps across Y!
    u_rib = (xx * cols) % 1.0
    cyl_shade = np.sin(u_rib * math.pi) ** 0.72  # 0 in valleys -> 1 on rounded ridge
    valley = np.exp(-((np.minimum(u_rib, 1.0 - u_rib)) * 16.0) ** 2)

    v_step = (yy * rows) % 1.0
    overlap_shadow = np.clip((v_step * 7.5), 0.0, 1.0) ** 0.45
    ridge_lip = np.exp(-((v_step - 0.04) * 32.0) ** 2)

    # Rich glazed jade-slate ceramic hue with weathered patina & emerald moss in tile valleys!
    base = np.zeros((size, size, 3), dtype=np.float32)
    base[:, :, 0] = 0.11 + 0.11 * cyl_shade
    base[:, :, 1] = 0.27 + 0.18 * cyl_shade
    base[:, :, 2] = 0.25 + 0.16 * cyl_shade

    # Apply tile step shading + subtle specular highlight on glazed curve + weathering variation
    shade = (0.58 + 0.42 * overlap_shadow) * (0.82 + 0.32 * n1) * (1.0 - 0.35 * valley)
    base *= shade[:, :, None]
    base += np.array([0.08, 0.12, 0.11], dtype=np.float32) * (ridge_lip * cyl_shade)[:, :, None]

    # Delicate emerald moss creeping into tile crevices & shady joints
    moss_mask = np.clip((valley * 0.8 + (1.0 - overlap_shadow) * 0.65) * n2 * 2.1 - 0.52, 0.0, 1.0)
    moss_col = np.array([0.16, 0.38, 0.14], dtype=np.float32) * (0.8 + 0.4 * n1)[:, :, None]
    base = base * (1.0 - moss_mask[:, :, None]) + moss_col * moss_mask[:, :, None]
    return np.clip(base * 255.0, 0, 255).astype(np.uint8)


def synth_lacquer_wood_carved(size: int = 1024) -> np.ndarray:
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    # Stretched vertical wood grain noise
    grain = fbm_2d(size, 201, 5, 8.0)
    fine = np.sin(xx * 180.0 + grain * 14.0) * 0.5 + 0.5
    plank_seam = np.exp(-((np.minimum((xx * 6.0) % 1.0, 1.0 - ((xx * 6.0) % 1.0))) * 45.0) ** 2)

    # Deep vermilion-crimson palace lacquer wood
    col = np.zeros((size, size, 3), dtype=np.float32)
    col[:, :, 0] = 0.46 + 0.18 * fine * (0.75 + 0.35 * grain)
    col[:, :, 1] = 0.10 + 0.06 * fine
    col[:, :, 2] = 0.08 + 0.04 * fine
    col *= (1.0 - 0.48 * plank_seam)[:, :, None]

    # Carved antique gold cloud-scroll band along top & bottom trim borders
    band = np.exp(-((np.minimum(yy, 1.0 - yy) - 0.08) * 34.0) ** 2) + np.exp(-((np.abs(yy - 0.50) - 0.04) * 42.0) ** 2)
    scroll = (np.sin(xx * math.pi * 24.0 + np.sin(yy * math.pi * 16.0) * 1.4) * 0.5 + 0.5) ** 2.2
    gold_w = np.clip(band * (0.45 + 0.55 * scroll), 0.0, 0.92)
    gold_col = np.array([0.84, 0.66, 0.25], dtype=np.float32)
    col = col * (1.0 - gold_w[:, :, None]) + gold_col * gold_w[:, :, None]
    return np.clip(col * 255.0, 0, 255).astype(np.uint8)


def synth_weathered_jade_stone(size: int = 1024) -> np.ndarray:
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    n1 = fbm_2d(size, 301, 5, 5.0)
    n2 = fbm_2d(size, 302, 5, 16.0)

    # Traditional ashlar carved white-jade & bluestone masonry blocks with staggered rows
    rows = 8.0
    row_idx = np.floor(yy * rows)
    u = ((xx * 4.0) + 0.5 * (row_idx % 2)) % 1.0
    v = (yy * rows) % 1.0
    mortar = np.maximum(
        np.exp(-((np.minimum(u, 1.0 - u)) * 38.0) ** 2),
        np.exp(-((np.minimum(v, 1.0 - v)) * 32.0) ** 2),
    )
    # Subtle per-block tonal shift + carved recessed border bevel
    bevel = np.minimum(np.minimum(u, 1.0 - u), np.minimum(v, 1.0 - v))
    incised = np.exp(-((bevel - 0.08) * 65.0) ** 2) * 0.35

    col = np.zeros((size, size, 3), dtype=np.float32)
    col[:, :, 0] = 0.66 + 0.14 * n1 - 0.08 * n2
    col[:, :, 1] = 0.71 + 0.13 * n1 - 0.06 * n2
    col[:, :, 2] = 0.69 + 0.12 * n1 - 0.06 * n2
    col *= (1.0 - 0.45 * mortar - incised * 0.35)[:, :, None]

    # Jade moss nestled into weathered stone joints
    moss = np.clip((mortar * 0.9 + (1.0 - n1) * 0.35) * n2 * 1.9 - 0.58, 0.0, 1.0)
    moss_c = np.array([0.20, 0.42, 0.24], dtype=np.float32)
    col = col * (1.0 - moss[:, :, None]) + moss_c * moss[:, :, None]
    return np.clip(col * 255.0, 0, 255).astype(np.uint8)


def synth_cosmic_ruin_pillar(size: int = 1024) -> np.ndarray:
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    n1 = fbm_2d(size, 401, 5, 6.0)
    n2 = fbm_2d(size, 402, 5, 20.0)

    # Dark celestial obsidian-indigo carved basalt
    col = np.zeros((size, size, 3), dtype=np.float32)
    col[:, :, 0] = 0.10 + 0.08 * n1
    col[:, :, 1] = 0.11 + 0.09 * n1
    col[:, :, 2] = 0.18 + 0.12 * n1

    # Carved golden astronomical rings & constellation lines
    dx = (xx * 2.0) % 1.0 - 0.5
    dy = (yy * 2.0) % 1.0 - 0.5
    r = np.hypot(dx, dy)
    ring1 = np.exp(-((r - 0.34) * 58.0) ** 2)
    ring2 = np.exp(-((r - 0.22) * 62.0) ** 2)
    grid_line = np.maximum(
        np.exp(-((np.abs(dx)) * 75.0) ** 2) * (r < 0.38),
        np.exp(-((np.abs(dy)) * 75.0) ** 2) * (r < 0.38),
    )
    gold_m = np.clip((ring1 + ring2 * 0.8 + grid_line * 0.65) * (0.55 + 0.45 * n2), 0.0, 1.0)
    col = col * (1.0 - gold_m[:, :, None]) + np.array([0.88, 0.72, 0.30], dtype=np.float32) * gold_m[:, :, None]

    # Faint glowing sapphire-cyan astral crack seams
    crack = np.exp(-((np.abs(n1 - 0.5) * 28.0) ** 2)) * (n2 > 0.42)
    col += np.array([0.24, 0.68, 1.0], dtype=np.float32) * (crack * 0.65)[:, :, None]
    return np.clip(col * 255.0, 0, 255).astype(np.uint8)


# ==============================================================================
# 2. PAINTED ALPHA-CUTOUT BOTANICAL FOLIAGE CARDS (2048 -> 1024 SUPERSAMPLED!)
# ==============================================================================
def synth_peach_blossom_card(size: int = 1024) -> np.ndarray:
    hi = size * 2
    img = Image.new("RGBA", (hi, hi), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    rng = np.random.default_rng(5501)

    # Graceful curving dark-chestnut branch skeleton fanning across the card
    branches = [
        [(hi * 0.14, hi * 0.82), (hi * 0.36, hi * 0.58), (hi * 0.60, hi * 0.38), (hi * 0.84, hi * 0.24)],
        [(hi * 0.38, hi * 0.56), (hi * 0.28, hi * 0.38), (hi * 0.22, hi * 0.20)],
        [(hi * 0.52, hi * 0.44), (hi * 0.68, hi * 0.54), (hi * 0.85, hi * 0.62)],
        [(hi * 0.46, hi * 0.48), (hi * 0.52, hi * 0.26), (hi * 0.58, hi * 0.14)],
        [(hi * 0.28, hi * 0.68), (hi * 0.48, hi * 0.74), (hi * 0.68, hi * 0.78)],
    ]
    flower_anchors: list[tuple[float, float]] = []
    for br in branches:
        for i in range(len(br) - 1):
            p0, p1 = br[i], br[i + 1]
            w = max(8, int(24 - i * 6))
            draw.line([p0, p1], fill=(78, 44, 38, 255), width=w)
            for t in np.linspace(0.15, 0.95, 7):
                flower_anchors.append((p0[0] * (1 - t) + p1[0] * t, p0[1] * (1 - t) + p1[1] * t))

    # Tender emerald-jade peach sprout leaves tucked behind blossoms
    for cx, cy in flower_anchors:
        if rng.random() < 0.65:
            ang = float(rng.uniform(0.0, math.tau))
            ll = float(rng.uniform(55, 92))
            lw = ll * 0.28
            p_base = (cx, cy)
            p_tip = (cx + math.cos(ang) * ll, cy + math.sin(ang) * ll)
            nx, ny = -math.sin(ang), math.cos(ang)
            mid = (cx + math.cos(ang) * ll * 0.48, cy + math.sin(ang) * ll * 0.48)
            poly = [p_base, (mid[0] + nx * lw, mid[1] + ny * lw), p_tip, (mid[0] - nx * lw, mid[1] - ny * lw)]
            draw.polygon(poly, fill=(64, 128, 72, 245))

    # Rich layered 5-petal Xianxia peach blossoms (deep rose -> soft pink -> luminous pearl-white!)
    palettes = [
        ((244, 132, 166, 252), (255, 188, 206, 252)),
        ((252, 166, 192, 252), (255, 224, 232, 255)),
        ((255, 202, 216, 255), (255, 244, 248, 255)),
        ((232, 108, 146, 250), (250, 170, 194, 252)),
    ]
    for cx0, cy0 in flower_anchors:
        for _ in range(int(rng.integers(5, 9))):
            fx = cx0 + float(rng.normal(0.0, 82.0))
            fy = cy0 + float(rng.normal(0.0, 74.0))
            if fx < 95 or fx > hi - 95 or fy < 95 or fy > hi - 95:
                continue
            rad = float(rng.uniform(54.0, 96.0))
            rot0 = float(rng.uniform(0.0, math.tau))
            c_out, c_in = palettes[int(rng.integers(0, len(palettes)))]
            # Draw 5 rounded overlapping petals
            for pi in range(5):
                a = rot0 + pi * (math.tau / 5.0)
                px = fx + math.cos(a) * rad * 0.56
                py = fy + math.sin(a) * rad * 0.56
                pr = rad * 0.48
                draw.ellipse([px - pr, py - pr, px + pr, py + pr], fill=c_out)
                ir = rad * 0.30
                draw.ellipse([px - ir, py - ir, px + ir, py + ir], fill=c_in)
            # Warm rose-gold flower heart + golden stamen dots
            hr = rad * 0.18
            draw.ellipse([fx - hr, fy - hr, fx + hr, fy + hr], fill=(235, 135, 152, 255))
            for si in range(6):
                sa = rot0 + si * (math.tau / 6.0)
                sx = fx + math.cos(sa) * rad * 0.24
                sy = fy + math.sin(sa) * rad * 0.24
                draw.ellipse([sx - 5, sy - 5, sx + 5, sy + 5], fill=(255, 224, 118, 255))

    down = img.resize((size, size), Image.Resampling.LANCZOS)
    return dilate_alpha_rgb(np.asarray(down, dtype=np.uint8))


def synth_pine_needle_card(size: int = 1024) -> np.ndarray:
    hi = size * 2
    img = Image.new("RGBA", (hi, hi), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    rng = np.random.default_rng(6602)

    # Gnarled horizontal ink-wash mountain pine bough
    draw.line([(hi * 0.10, hi * 0.62), (hi * 0.45, hi * 0.54), (hi * 0.86, hi * 0.58)], fill=(68, 46, 36, 255), width=26)
    draw.line([(hi * 0.34, hi * 0.56), (hi * 0.52, hi * 0.36), (hi * 0.72, hi * 0.32)], fill=(64, 44, 35, 255), width=16)

    # Layered horizontal radiating fans of crisp emerald-teal mountain pine needles!
    fan_centers = [
        (0.24, 0.52, 210), (0.36, 0.42, 235), (0.50, 0.34, 245), (0.64, 0.38, 235),
        (0.76, 0.48, 215), (0.32, 0.60, 210), (0.48, 0.52, 240), (0.62, 0.54, 235),
        (0.42, 0.28, 195), (0.58, 0.28, 200), (0.72, 0.58, 205), (0.20, 0.62, 185),
    ]
    greens = [
        (24, 68, 52, 255),
        (34, 88, 62, 255),
        (46, 112, 74, 255),
        (68, 136, 86, 255),
    ]
    for fx_n, fy_n, rad in fan_centers:
        cx, cy = fx_n * hi, fy_n * hi
        # Soft ink-wash needle bed shadow under each fan so boughs read lush & layered
        draw.ellipse([cx - rad * 0.95, cy - rad * 0.65, cx + rad * 0.95, cy + rad * 0.35], fill=(22, 62, 46, 238))
        for layer in range(3):
            col = greens[min(3, layer + int(rng.integers(0, 2)))]
            n_needles = 52
            for ni in range(n_needles):
                a = math.radians(-172.0 + (164.0 * ni / (n_needles - 1)) + float(rng.uniform(-4.0, 4.0)))
                length = rad * float(rng.uniform(0.76, 1.18)) * (1.0 - layer * 0.12)
                x1 = cx + math.cos(a) * length
                y1 = cy + math.sin(a) * length * 0.78 - layer * 26.0
                draw.line([(cx, cy - layer * 16.0), (x1, y1)], fill=col, width=int(rng.integers(12, 22)))

    down = img.resize((size, size), Image.Resampling.LANCZOS)
    return dilate_alpha_rgb(np.asarray(down, dtype=np.uint8))


def synth_bamboo_leaf_card(size: int = 1024) -> np.ndarray:
    hi = size * 2
    img = Image.new("RGBA", (hi, hi), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    rng = np.random.default_rng(7703)

    # Slender branching bamboo twigs
    twigs = [
        ((hi * 0.16, hi * 0.22), (hi * 0.52, hi * 0.44), (hi * 0.84, hi * 0.68)),
        ((hi * 0.34, hi * 0.32), (hi * 0.66, hi * 0.24)),
        ((hi * 0.48, hi * 0.42), (hi * 0.28, hi * 0.72)),
    ]
    anchors = []
    for tw in twigs:
        for i in range(len(tw) - 1):
            draw.line([tw[i], tw[i + 1]], fill=(68, 114, 52, 255), width=9)
            for t in np.linspace(0.18, 0.96, 6):
                anchors.append((tw[i][0] * (1 - t) + tw[i + 1][0] * t, tw[i][1] * (1 - t) + tw[i + 1][1] * t))

    leaf_cols = [
        (44, 116, 48, 255),
        (66, 146, 58, 255),
        (96, 174, 72, 255),
        (124, 188, 78, 255),
    ]
    for ax, ay in anchors:
        base_ang = float(rng.uniform(0.15, math.pi - 0.15))
        for li in range(int(rng.integers(4, 7))):
            a = base_ang + (li - 2.5) * 0.32 + float(rng.uniform(-0.08, 0.08))
            ll = float(rng.uniform(190.0, 320.0))
            lw = ll * 0.115
            # Curved lanceolate pointed bamboo leaf
            p0 = (ax, ay)
            p1 = (ax + math.cos(a) * ll * 0.42, ay + math.sin(a) * ll * 0.42)
            p2 = (ax + math.cos(a + 0.12) * ll, ay + math.sin(a + 0.12) * ll)
            nx, ny = -math.sin(a), math.cos(a)
            poly = [p0, (p1[0] + nx * lw, p1[1] + ny * lw), p2, (p1[0] - nx * lw, p1[1] - ny * lw)]
            col = leaf_cols[int(rng.integers(0, len(leaf_cols)))]
            draw.polygon(poly, fill=col)
            draw.line([p0, p2], fill=(min(255, col[0] + 28), min(255, col[1] + 28), min(255, col[2] + 18), 255), width=3)

    down = img.resize((size, size), Image.Resampling.LANCZOS)
    return dilate_alpha_rgb(np.asarray(down, dtype=np.uint8))


# ==============================================================================
# 3. TANGENT-SPACE NORMAL & ROUGHNESS BAKER (MULTI-SCALE SOBEL HEIGHTFIELD)
# ==============================================================================
def bake_normal_and_roughness(albedo_path: Path, strength: float = 2.6, base_rough: float = 0.74) -> None:
    img = Image.open(albedo_path).convert("RGB")
    arr = np.asarray(img, dtype=np.float32) / 255.0
    lum = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]

    # Combine fine micro-detail + medium macro bevels for rich crisp PBR normals
    h_fine = gaussian_filter(lum, sigma=0.7, mode="wrap")
    h_mid = gaussian_filter(lum, sigma=2.2, mode="wrap")
    h = 0.62 * h_fine + 0.38 * h_mid

    dx = sobel(h, axis=1, mode="wrap") * strength
    dy = sobel(h, axis=0, mode="wrap") * strength
    nz = np.ones_like(dx)
    inv_len = 1.0 / np.sqrt(dx * dx + dy * dy + nz * nz)
    nx = (-dx * inv_len) * 0.5 + 0.5
    ny = (-dy * inv_len) * 0.5 + 0.5
    nz_u = (nz * inv_len) * 0.5 + 0.5
    norm_rgb = np.stack([nx, ny, nz_u], axis=-1)
    norm_out = albedo_path.with_name(albedo_path.stem + "_normal.png")
    Image.fromarray(np.clip(norm_rgb * 255.0, 0, 255).astype(np.uint8)).save(norm_out, optimize=True)

    # Darker crevices -> rougher, sunlit glazed ridges -> glossier
    rough = np.clip(base_rough + (0.48 - h) * 0.42, 0.22, 0.96)
    rough_out = albedo_path.with_name(albedo_path.stem + "_roughness.png")
    Image.fromarray(np.clip(rough * 255.0, 0, 255).astype(np.uint8)).save(rough_out, optimize=True)
    print(f"[PBR] Baked {norm_out.name:36s} & {rough_out.name}")


def main() -> None:
    # 1. Install the 2 brand-new Nano Banana 3 albedos seamlessly
    nb_installs = [
        ("tex_ancient_plaster_wall_1796921213397.jpg", "tex_ancient_plaster_wall.png"),
        ("tex_bark_ancient_pine_1796921215313.jpg", "tex_bark_ancient_pine.png"),
    ]
    for src_name, dst_name in nb_installs:
        src = BRAIN / src_name
        if src.exists():
            im = Image.open(src).convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
            arr = make_seamless_2d(np.asarray(im), blend_px=36)
            Image.fromarray(arr).save(TEX_DIR / dst_name, optimize=True)
            print(f"[NB3] Installed {dst_name}")

    # 2. Synthesize & save the 4 seamless architectural trim PBR albedos
    arch_jobs = [
        ("tex_roof_tiles_jade.png", synth_roof_tiles_jade),
        ("tex_lacquer_wood_carved.png", synth_lacquer_wood_carved),
        ("tex_weathered_jade_stone.png", synth_weathered_jade_stone),
        ("tex_cosmic_ruin_pillar.png", synth_cosmic_ruin_pillar),
    ]
    for fname, fn in arch_jobs:
        arr = fn(1024)
        Image.fromarray(arr).save(TEX_DIR / fname, optimize=True)
        print(f"[TRIM] Forged {fname}")

    # 3. Synthesize & save the 3 RGBA Alpha-Cutout Painted Foliage Cards (0% edge halo!)
    card_jobs = [
        ("tex_peach_blossom_card.png", synth_peach_blossom_card),
        ("tex_pine_needle_card.png", synth_pine_needle_card),
        ("tex_bamboo_leaf_card.png", synth_bamboo_leaf_card),
    ]
    for fname, fn in card_jobs:
        arr = fn(1024)
        Image.fromarray(arr, mode="RGBA").save(TEX_DIR / fname, optimize=True)
        cov = float((arr[:, :, 3] > 96).mean() * 100.0)
        print(f"[CARD] Forged {fname:30s} (alpha coverage: {cov:.1f}%)")

    # 4. Bake tangent-space _normal.png & _roughness.png for ALL terrain & architectural albedos!
    bake_targets = [
        ("tex_bamboo_floor.png", 2.4, 0.84),
        ("tex_courtyard_stone.png", 3.0, 0.72),
        ("tex_sword_grave_earth.png", 3.2, 0.86),
        ("tex_cosmic_asteroid.png", 3.0, 0.64),
        ("tex_xianxia_ground.png", 2.2, 0.82),
        ("tex_xianxia_cliff.png", 3.4, 0.78),
        ("tex_ancient_plaster_wall.png", 2.2, 0.80),
        ("tex_bark_ancient_pine.png", 3.4, 0.86),
        ("tex_roof_tiles_jade.png", 3.4, 0.46),
        ("tex_lacquer_wood_carved.png", 2.4, 0.42),
        ("tex_weathered_jade_stone.png", 2.8, 0.62),
        ("tex_cosmic_ruin_pillar.png", 3.0, 0.48),
    ]
    for fname, str_n, rough_v in bake_targets:
        p = TEX_DIR / fname
        if p.exists():
            bake_normal_and_roughness(p, strength=str_n, base_rough=rough_v)


if __name__ == "__main__":
    main()
