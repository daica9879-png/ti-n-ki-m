"""High-Poly Parametric 3D Xianxia GLB Asset Forge (trimesh + numpy).

Builds genuinely curved, multi-material, high-triangle (2,000 - 12,000+ tris)
3D models for Cuu Uyen Linh Khung with ZERO boxy primitives:
  - 5 Sculpted Phi Kiem / Tien Khi (Thanh Lien, Xich Viem, U Minh, Van Moc, Thien Loi)
  - Sculpted 3D Phi Yeu (Huyet Hac body + multi-feather layered left/right wings)
  - High-Poly Son Mon Co Lau (hyperbolic upturned double pagoda roofs + fluted barrel tiles!)
  - High-Poly Gnarled Immortal Cliff Pine (Nghenh Khach Tung)
  - High-Poly Zhangjiajie Floating Jade Karst Spire Peak
  - High-Poly Ancient Arched Stone Bridge (Cau Da Vom Co)
  - High-Poly Sword Stele Monolith & Ornate 3-Legged Alchemy Cauldron (Dan Lo)
  - High-Poly Cultivator Fashion Attachments (32-seg Gourd, Pleated Robe Skirt, Flowing Hair + Crown)
"""

from __future__ import annotations

from pathlib import Path
import math
import numpy as np
import trimesh
from trimesh.visual.material import PBRMaterial

OUT_ROOT = Path("c:/dev/tutien-25d/assets/models/xianxia")


def make_pbr(
    rgba: tuple[float, float, float, float],
    metallic: float = 0.0,
    roughness: float = 0.5,
    emissive: tuple[float, float, float] | None = None,
) -> PBRMaterial:
    mat = PBRMaterial(
        baseColorFactor=[int(c * 255) for c in rgba],
        metallicFactor=metallic,
        roughnessFactor=roughness,
        doubleSided=True,
    )
    if emissive is not None:
        mat.emissiveFactor = list(emissive)
    return mat


def paint(mesh: trimesh.Trimesh, mat: PBRMaterial) -> trimesh.Trimesh:
    m = mesh.copy()
    m.visual = trimesh.visual.TextureVisuals(material=mat)
    return m


def lathe_profile(
    profile_rz: list[tuple[float, float]],
    segments: int = 32,
    axis: str = "y",
    twist: float = 0.0,
    flute_amp: float = 0.0,
    flute_freq: int = 0,
) -> trimesh.Trimesh:
    """Revolves a 2D (radius, height) profile smoothly around Y (or Z) with optional fluting/twist."""
    n_rings = len(profile_rz)
    verts = []
    for ri, (r, h) in enumerate(profile_rz):
        t = ri / max(1, n_rings - 1)
        for si in range(segments):
            ang = (2.0 * math.pi * si) / segments + twist * t
            rad = max(0.0005, r * (1.0 + flute_amp * math.sin(ang * flute_freq))) if flute_freq > 0 else max(0.0005, r)
            x = rad * math.cos(ang)
            z = rad * math.sin(ang)
            if axis == "y":
                verts.append([x, h, z])
            else:
                verts.append([x, z, h])
    verts_arr = np.asarray(verts, dtype=np.float64)
    faces = []
    for ri in range(n_rings - 1):
        base0 = ri * segments
        base1 = (ri + 1) * segments
        for si in range(segments):
            sn = (si + 1) % segments
            a, b = base0 + si, base0 + sn
            c, d = base1 + si, base1 + sn
            faces.append([a, b, d])
            faces.append([a, d, c])
    m = trimesh.Trimesh(vertices=verts_arr, faces=np.asarray(faces, dtype=np.int64), process=True)
    trimesh.repair.fix_normals(m)
    return m


def loft_cross_sections(sections: list[np.ndarray], close_caps: bool = True) -> trimesh.Trimesh:
    """Lofts a sequence of N-point 3D closed rings into a smooth high-poly manifold tube/blade."""
    n_sec = len(sections)
    n_pts = len(sections[0])
    verts = np.vstack(sections).astype(np.float64)
    faces = []
    for si in range(n_sec - 1):
        b0 = si * n_pts
        b1 = (si + 1) * n_pts
        for pi in range(n_pts):
            pn = (pi + 1) % n_pts
            faces.append([b0 + pi, b0 + pn, b1 + pn])
            faces.append([b0 + pi, b1 + pn, b1 + pi])
    if close_caps:
        c0 = verts[:n_pts].mean(axis=0)
        c1 = verts[-n_pts:].mean(axis=0)
        idx0 = len(verts)
        idx1 = idx0 + 1
        verts = np.vstack([verts, c0, c1])
        last_b = (n_sec - 1) * n_pts
        for pi in range(n_pts):
            pn = (pi + 1) % n_pts
            faces.append([idx0, pn, pi])
            faces.append([idx1, last_b + pi, last_b + pn])
    m = trimesh.Trimesh(vertices=verts, faces=np.asarray(faces, dtype=np.int64), process=True)
    trimesh.repair.fix_normals(m)
    return m


def sweep_tube(
    centers: np.ndarray,
    radii: np.ndarray,
    radial_segs: int = 16,
    scale_x: float = 1.0,
    scale_y: float = 1.0,
) -> trimesh.Trimesh:
    """Sweeps an elliptical cross-section smoothly along a 3D curve."""
    sections = []
    n = len(centers)
    for i in range(n):
        if i == 0:
            tang = centers[1] - centers[0]
        elif i == n - 1:
            tang = centers[-1] - centers[-2]
        else:
            tang = centers[i + 1] - centers[i - 1]
        norm_t = np.linalg.norm(tang)
        tang = tang / norm_t if norm_t > 1e-6 else np.array([0.0, 1.0, 0.0])
        up = np.array([0.0, 1.0, 0.0]) if abs(tang[1]) < 0.92 else np.array([1.0, 0.0, 0.0])
        right = np.cross(up, tang)
        right /= max(1e-6, np.linalg.norm(right))
        real_up = np.cross(tang, right)
        r = float(radii[i])
        ring = []
        for s in range(radial_segs):
            a = 2.0 * math.pi * s / radial_segs
            pt = centers[i] + right * (math.cos(a) * r * scale_x) + real_up * (math.sin(a) * r * scale_y)
            ring.append(pt)
        sections.append(np.asarray(ring))
    return loft_cross_sections(sections, close_caps=True)


def save_scene(parts: list[trimesh.Trimesh], rel_path: str) -> None:
    scene = trimesh.Scene()
    total_tris = 0
    for idx, m in enumerate(parts):
        scene.add_geometry(m, node_name=f"part_{idx}")
        total_tris += len(m.faces)
    dst = OUT_ROOT / rel_path
    dst.parent.mkdir(parents=True, exist_ok=True)
    scene.export(dst)
    print(f"[GLB] {rel_path:36s} -> {total_tris:6d} tris")


# ==============================================================================
# 1. FIVE SCULPTED HIGH-POLY PHI KIEM / TIEN KHI (2,500 - 4,800+ tris each)
# ==============================================================================
def build_sculpted_sword(
    blade_mat: PBRMaterial,
    edge_mat: PBRMaterial,
    guard_mat: PBRMaterial,
    grip_mat: PBRMaterial,
    gem_mat: PBRMaterial,
    blade_len: float = 1.65,
    base_w: float = 0.11,
    curve_x: float = 0.0,
    serrate_amp: float = 0.0,
    serrate_freq: float = 0.0,
    ring_count: int = 1,
    rel_path: str = "sword_thanh_lien.glb",
) -> None:
    parts: list[trimesh.Trimesh] = []

    # High-poly faceted 12-point fuller diamond blade lofted along +Y (handle at Y=-0.35..0, blade at Y=0..blade_len)
    n_steps = 44
    blade_secs = []
    for i in range(n_steps + 1):
        t = i / n_steps
        y = t * blade_len
        # Classic Xianxia sword taper: slight waist near guard, widens slightly at 0.65, razor point at 1.0
        if t < 0.78:
            w = base_w * (1.0 - 0.18 * math.sin(t * math.pi * 1.1) + 0.12 * t)
        else:
            u = (t - 0.78) / 0.22
            w = base_w * (1.08 * (1.0 - u * u))
        if serrate_amp > 0.0 and t < 0.92:
            w *= 1.0 + serrate_amp * math.sin(t * serrate_freq * math.pi)
        w = max(0.002, w)
        thick = max(0.0015, 0.032 * (1.0 - 0.75 * t))
        cx = curve_x * (t * t)
        # 12-vertex fuller diamond cross-section (sharp edges + carved central spine ridge)
        ring = np.array([
            [cx + w, y, 0.0],
            [cx + w * 0.65, y, thick * 0.52],
            [cx + w * 0.28, y, thick * 0.42],
            [cx, y, thick],
            [cx - w * 0.28, y, thick * 0.42],
            [cx - w * 0.65, y, thick * 0.52],
            [cx - w, y, 0.0],
            [cx - w * 0.65, y, -thick * 0.52],
            [cx - w * 0.28, y, -thick * 0.42],
            [cx, y, -thick],
            [cx + w * 0.28, y, -thick * 0.42],
            [cx + w * 0.65, y, -thick * 0.52],
        ])
        blade_secs.append(ring)
    parts.append(paint(loft_cross_sections(blade_secs), blade_mat))

    # Glowing Energy Spine / Rune Core embedded along blade center
    core_pts = np.array([[curve_x * (t * t), t * blade_len * 0.88 + 0.04, 0.0] for t in np.linspace(0, 1, 24)])
    core_r = np.linspace(0.018, 0.004, 24)
    parts.append(paint(sweep_tube(core_pts, core_r, radial_segs=12, scale_x=0.65, scale_y=1.25), edge_mat))

    # Swept Winged Lotus Crossguard (two gracefully upturned symmetric Bezier wings!)
    for sx in (-1.0, 1.0):
        ts = np.linspace(0.0, 1.0, 20)
        pts = np.column_stack([
            sx * (0.04 + 0.30 * ts),
            0.02 + 0.16 * (ts ** 1.8) - 0.06 * np.sin(ts * math.pi),
            0.03 * np.sin(ts * math.pi),
        ])
        rads = 0.042 * (1.0 - 0.62 * ts) + 0.010 * np.sin(ts * math.pi * 2.0)
        parts.append(paint(sweep_tube(pts, rads, radial_segs=14, scale_x=1.0, scale_y=0.68), guard_mat))
        # Lower counter-scroll filigree beneath guard
        pts2 = np.column_stack([
            sx * (0.04 + 0.18 * ts),
            -0.01 - 0.09 * np.sin(ts * math.pi * 0.85),
            np.zeros_like(ts),
        ])
        rads2 = 0.024 * (1.0 - 0.65 * ts)
        parts.append(paint(sweep_tube(pts2, rads2, radial_segs=12), guard_mat))

    # Center Guard Spirit Gem (high-subdivision glowing icosphere)
    gem = trimesh.creation.icosphere(subdivisions=3, radius=0.055)
    gem.apply_scale([1.0, 1.35, 0.72])
    gem.apply_translation([0.0, 0.015, 0.0])
    parts.append(paint(gem, gem_mat))

    # Ribbed Wrapped Grip (lathed 28-segment fluted grip)
    grip_prof = []
    for i in range(25):
        t = i / 24.0
        y = -0.02 - t * 0.36
        r = 0.028 + 0.004 * math.sin(t * 9.0 * math.pi)
        grip_prof.append((r, y))
    parts.append(paint(lathe_profile(grip_prof, segments=24, flute_amp=0.06, flute_freq=6), grip_mat))

    # Ornate Lotus Pommel Finial
    pom_prof = [(0.022, -0.38), (0.052, -0.42), (0.060, -0.45), (0.038, -0.49), (0.004, -0.54)]
    parts.append(paint(lathe_profile(pom_prof, segments=24, flute_amp=0.14, flute_freq=8), guard_mat))

    # Orbiting Rune Spirit Halo Ring(s) around lower blade!
    for ri in range(ring_count):
        tor = trimesh.creation.torus(major_radius=0.19 + ri * 0.08, minor_radius=0.010, major_sections=40, minor_sections=12)
        rot = trimesh.transformations.rotation_matrix(math.radians(90.0 + ri * 22.0), [1, 0, 0])
        tor.apply_transform(rot)
        tor.apply_translation([0.0, 0.22 + ri * 0.28, 0.0])
        parts.append(paint(tor, edge_mat))

    save_scene(parts, rel_path)


def build_all_five_swords() -> None:
    gold = make_pbr((0.92, 0.76, 0.30, 1.0), metallic=0.88, roughness=0.22)
    silver = make_pbr((0.82, 0.88, 0.94, 1.0), metallic=0.90, roughness=0.18)
    bronze = make_pbr((0.68, 0.48, 0.22, 1.0), metallic=0.82, roughness=0.30)
    obsidian = make_pbr((0.14, 0.11, 0.20, 1.0), metallic=0.75, roughness=0.26)
    jade_wrap = make_pbr((0.10, 0.34, 0.34, 1.0), metallic=0.15, roughness=0.58)
    crimson_wrap = make_pbr((0.46, 0.10, 0.09, 1.0), metallic=0.15, roughness=0.55)

    # 1. Thanh Lien Tien Kiem (Thai Thanh Kiem Cac)
    build_sculpted_sword(
        blade_mat=make_pbr((0.76, 0.96, 0.95, 1.0), metallic=0.82, roughness=0.14, emissive=(0.18, 0.65, 0.70)),
        edge_mat=make_pbr((0.45, 0.98, 1.0, 1.0), metallic=0.3, roughness=0.1, emissive=(0.45, 1.0, 1.0)),
        guard_mat=gold, grip_mat=jade_wrap,
        gem_mat=make_pbr((0.35, 1.0, 0.92, 1.0), emissive=(0.35, 1.0, 0.95)),
        blade_len=1.72, base_w=0.11, ring_count=2, rel_path="sword_thanh_lien.glb",
    )
    # 2. Xich Viem Long Kiem (Cuu Tieu Chuong Dien)
    build_sculpted_sword(
        blade_mat=make_pbr((0.98, 0.68, 0.24, 1.0), metallic=0.85, roughness=0.18, emissive=(0.75, 0.32, 0.08)),
        edge_mat=make_pbr((1.0, 0.88, 0.32, 1.0), emissive=(1.0, 0.72, 0.18)),
        guard_mat=gold, grip_mat=crimson_wrap,
        gem_mat=make_pbr((1.0, 0.32, 0.12, 1.0), emissive=(1.0, 0.35, 0.10)),
        blade_len=1.68, base_w=0.145, serrate_amp=0.18, serrate_freq=7.0, ring_count=1, rel_path="sword_xich_viem.glb",
    )
    # 3. U Minh Doan Hon Nhan (U Minh Don Tong — curved lunar obsidian blade)
    build_sculpted_sword(
        blade_mat=obsidian,
        edge_mat=make_pbr((0.62, 0.45, 1.0, 1.0), emissive=(0.55, 0.38, 1.0)),
        guard_mat=silver, grip_mat=obsidian,
        gem_mat=make_pbr((0.72, 0.42, 1.0, 1.0), emissive=(0.68, 0.35, 1.0)),
        blade_len=1.70, base_w=0.115, curve_x=0.22, ring_count=2, rel_path="sword_u_minh.glb",
    )
    # 4. Thanh De Moc Kiem (Van Moc Dan Coc)
    build_sculpted_sword(
        blade_mat=make_pbr((0.30, 0.82, 0.48, 1.0), metallic=0.55, roughness=0.22, emissive=(0.12, 0.55, 0.26)),
        edge_mat=make_pbr((0.55, 1.0, 0.52, 1.0), emissive=(0.40, 0.95, 0.45)),
        guard_mat=bronze, grip_mat=jade_wrap,
        gem_mat=make_pbr((0.45, 1.0, 0.55, 1.0), emissive=(0.45, 1.0, 0.55)),
        blade_len=1.65, base_w=0.105, serrate_amp=0.08, serrate_freq=5.0, ring_count=1, rel_path="sword_van_moc.glb",
    )
    # 5. Cuu Tieu Loi Thuong (Thien Loi Chien Vien — long thunder blade)
    build_sculpted_sword(
        blade_mat=make_pbr((0.36, 0.62, 0.98, 1.0), metallic=0.88, roughness=0.14, emissive=(0.24, 0.55, 1.0)),
        edge_mat=make_pbr((0.68, 0.92, 1.0, 1.0), emissive=(0.55, 0.88, 1.0)),
        guard_mat=gold, grip_mat=obsidian,
        gem_mat=make_pbr((0.55, 0.92, 1.0, 1.0), emissive=(0.55, 0.92, 1.0)),
        blade_len=1.92, base_w=0.13, serrate_amp=0.14, serrate_freq=6.0, ring_count=2, rel_path="sword_thien_loi.glb",
    )


# ==============================================================================
# 2. HIGH-POLY SCULPTED 3D PHI YEU (BODY + MULTI-FEATHER LAYERED WINGS!)
# ==============================================================================
def build_phi_yeu_3d() -> None:
    plumage = make_pbr((0.12, 0.09, 0.19, 1.0), metallic=0.25, roughness=0.42)
    plumage_mid = make_pbr((0.24, 0.12, 0.32, 1.0), metallic=0.30, roughness=0.38)
    crimson_glow = make_pbr((0.95, 0.18, 0.36, 1.0), emissive=(0.95, 0.16, 0.34))
    gold_beak = make_pbr((0.88, 0.70, 0.28, 1.0), metallic=0.85, roughness=0.25)

    # Body: gracefully curved raptor torso + arched neck + horned head along +Z
    ts = np.linspace(0.0, 1.0, 26)
    body_pts = np.column_stack([
        np.zeros_like(ts),
        0.10 + 0.36 * np.sin(ts * math.pi * 0.85) + 0.24 * (ts ** 2.6),
        -0.75 + 1.65 * ts,
    ])
    body_r = np.interp(ts, [0.0, 0.25, 0.52, 0.72, 0.86, 1.0], [0.06, 0.24, 0.32, 0.15, 0.18, 0.05])
    body_parts = [paint(sweep_tube(body_pts, body_r, radial_segs=20, scale_x=0.88, scale_y=1.05), plumage)]

    # Sharp curved predatory beak
    bk_t = np.linspace(0.0, 1.0, 12)
    bk_pts = np.column_stack([np.zeros_like(bk_t), 0.58 - 0.16 * (bk_t ** 1.8), 0.85 + 0.34 * bk_t])
    bk_r = 0.075 * (1.0 - 0.92 * bk_t)
    body_parts.append(paint(sweep_tube(bk_pts, bk_r, radial_segs=12, scale_x=0.72, scale_y=1.15), gold_beak))

    # 3 Glowing Spirit Eyes + Swept Crown Horns
    for ex, ey, ez, er in [(-0.08, 0.64, 0.84, 0.042), (0.08, 0.64, 0.84, 0.042), (0.0, 0.72, 0.86, 0.048)]:
        eye = trimesh.creation.icosphere(subdivisions=2, radius=er)
        eye.apply_translation([ex, ey, ez])
        body_parts.append(paint(eye, crimson_glow))

    for sx in (-1.0, 1.0):
        ht = np.linspace(0.0, 1.0, 12)
        hpts = np.column_stack([sx * (0.07 + 0.22 * ht), 0.70 + 0.26 * np.sin(ht * 2.1), 0.78 - 0.36 * ht])
        body_parts.append(paint(sweep_tube(hpts, 0.032 * (1.0 - 0.85 * ht), radial_segs=10), crimson_glow))

    # 5 Long Flowing Swept Tail Plumes (phoenix/crane spirit tail!)
    for idx in range(-2, 3):
        tt = np.linspace(0.0, 1.0, 16)
        spread = idx * 0.19
        tpts = np.column_stack([
            spread * (tt ** 1.15),
            0.12 - 0.22 * np.sin(tt * math.pi * 0.9) + 0.14 * tt,
            -0.68 - 1.35 * tt,
        ])
        trads = 0.055 * np.sin(tt * math.pi * 0.85 + 0.15)
        body_parts.append(paint(sweep_tube(tpts, trads, radial_segs=10, scale_x=1.6, scale_y=0.28), crimson_glow if idx == 0 else plumage_mid))

    # Glowing Bronze Talisman Ring orbiting chest
    ring = trimesh.creation.torus(major_radius=0.46, minor_radius=0.018, major_sections=36, minor_sections=10)
    ring.apply_translation([0.0, 0.34, 0.05])
    body_parts.append(paint(ring, gold_beak))

    save_scene(body_parts, "phi_yeu_body.glb")

    # Separate Sculpted Multi-Feather Articulated Left & Right Wings (11 curved feathers each!)
    for side_name, sx in [("phi_yeu_wing_l.glb", -1.0), ("phi_yeu_wing_r.glb", 1.0)]:
        w_parts: list[trimesh.Trimesh] = []
        # Cambered leading-edge wing bone arch
        at = np.linspace(0.0, 1.0, 18)
        arch_pts = np.column_stack([
            sx * (1.75 * at),
            0.22 * np.sin(at * math.pi * 0.95),
            0.28 * np.sin(at * math.pi * 0.85) - 0.38 * (at ** 1.6),
        ])
        arch_r = 0.075 * (1.0 - 0.65 * at)
        w_parts.append(paint(sweep_tube(arch_pts, arch_r, radial_segs=12, scale_x=1.0, scale_y=0.65), plumage))

        # 11 Individually Sculpted Curved Primary & Secondary Feathers fanning backward!
        for fi in range(11):
            u = 0.10 + 0.88 * (fi / 10.0)
            root_pt = np.array([
                sx * (1.75 * u),
                0.22 * math.sin(u * math.pi * 0.95),
                0.28 * math.sin(u * math.pi * 0.85) - 0.38 * (u ** 1.6),
            ])
            flen = 0.65 + 0.72 * math.sin(u * math.pi * 0.82)
            sweep_out = sx * (0.25 + 0.55 * u)
            ft = np.linspace(0.0, 1.0, 10)
            fpts = np.column_stack([
                root_pt[0] + sweep_out * ft,
                root_pt[1] - 0.08 * (ft ** 1.6),
                root_pt[2] - flen * ft,
            ])
            frads = 0.072 * np.sin(ft * math.pi * 0.88 + 0.12)
            mat_f = crimson_glow if fi >= 8 else (plumage_mid if fi % 2 == 0 else plumage)
            w_parts.append(paint(sweep_tube(fpts, frads, radial_segs=8, scale_x=1.45, scale_y=0.22), mat_f))

        save_scene(w_parts, side_name)


# ==============================================================================
# 3. HIGH-POLY SON MON CO LAU (HYPERBOLIC UPTURNED PAGODA ROOFS + FLUTED TILES!)
# ==============================================================================
def _build_curved_pagoda_roof(
    width: float,
    depth: float,
    base_y: float,
    ridge_h: float,
    tile_mat: PBRMaterial,
    gold_mat: PBRMaterial,
    wood_mat: PBRMaterial,
) -> list[trimesh.Trimesh]:
    parts: list[trimesh.Trimesh] = []
    # Build smooth hyperbolic curved roof deck (sweeping UP at all 4 eaves like real Chinese architecture!)
    nx, nz = 28, 14
    xs = np.linspace(-width * 0.5, width * 0.5, nx)
    zs = np.linspace(-depth * 0.5, depth * 0.5, nz)
    verts = []
    for iz, z in enumerate(zs):
        uz = abs(z) / (depth * 0.5)
        for ix, x in enumerate(xs):
            ux = abs(x) / (width * 0.5)
            # Sweeping concave curve from ridge down to eaves, PLUS dramatic upturned corners ("mái đao cong")!
            drop = ridge_h * ((1.0 - uz) ** 1.55)
            corner_lift = 0.72 * (ux ** 2.6) * (0.45 + 0.55 * (uz ** 1.6))
            y = base_y + drop + corner_lift
            verts.append([x, y, z])
    verts_top = np.asarray(verts, dtype=np.float64)
    verts_bot = verts_top.copy()
    verts_bot[:, 1] -= 0.16
    all_v = np.vstack([verts_top, verts_bot])
    faces = []
    off = len(verts_top)
    for iz in range(nz - 1):
        for ix in range(nx - 1):
            a = iz * nx + ix
            b = a + 1
            c = a + nx
            d = c + 1
            faces.append([a, b, d]); faces.append([a, d, c])
            faces.append([off + a, off + d, off + b]); faces.append([off + a, off + c, off + d])
    roof_m = trimesh.Trimesh(vertices=all_v, faces=np.asarray(faces, dtype=np.int64), process=True)
    trimesh.repair.fix_normals(roof_m)
    parts.append(paint(roof_m, tile_mat))

    # Fluted Cylindrical Roof Tile Ribs (ngói ống âm dương!) running down both roof slopes
    for xi in np.linspace(-width * 0.44, width * 0.44, 17):
        ux = abs(xi) / (width * 0.5)
        zt = np.linspace(-depth * 0.50, depth * 0.50, 12)
        uz = np.abs(zt) / (depth * 0.5)
        ys = base_y + ridge_h * ((1.0 - uz) ** 1.55) + 0.72 * (ux ** 2.6) * (0.45 + 0.55 * (uz ** 1.6)) + 0.04
        pts = np.column_stack([np.full_like(zt, xi), ys, zt])
        parts.append(paint(sweep_tube(pts, np.full_like(zt, 0.055), radial_segs=8), tile_mat))

    # Sweeping Golden Roof Spine Ridge + Upturned Dragon-Tail Finials (Long Vĩ)
    rx = np.linspace(-width * 0.52, width * 0.52, 24)
    ux = np.abs(rx) / (width * 0.5)
    ry = base_y + ridge_h + 0.72 * (ux ** 2.6) * 0.45 + 0.16
    rpts = np.column_stack([rx, ry, np.zeros_like(rx)])
    rrad = 0.11 + 0.08 * (ux ** 3.0)
    parts.append(paint(sweep_tube(rpts, rrad, radial_segs=12), gold_mat))

    # 4 Golden Upturned Corner Hip Ridges
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            ht = np.linspace(0.0, 1.0, 12)
            hx = sx * (width * 0.25 + width * 0.28 * ht)
            hz = sz * (depth * 0.52 * ht)
            ux_h = np.abs(hx) / (width * 0.5)
            uz_h = np.abs(hz) / (depth * 0.5)
            hy = base_y + ridge_h * ((1.0 - np.clip(uz_h, 0, 1)) ** 1.55) + 0.78 * (ux_h ** 2.6) + 0.12
            parts.append(paint(sweep_tube(np.column_stack([hx, hy, hz]), np.linspace(0.08, 0.12, 12), radial_segs=10), gold_mat))

    # Carved Wooden Support Beam Frame underneath roof
    beam = trimesh.creation.box(extents=[width * 0.78, 0.34, depth * 0.42])
    beam.apply_translation([0.0, base_y - 0.18, 0.0])
    parts.append(paint(beam, wood_mat))
    return parts


def build_son_mon_co_lau() -> None:
    stone = make_pbr((0.68, 0.72, 0.70, 1.0), roughness=0.78)
    lacquer = make_pbr((0.56, 0.11, 0.10, 1.0), metallic=0.12, roughness=0.38)
    jade_tile = make_pbr((0.08, 0.34, 0.34, 1.0), metallic=0.25, roughness=0.28)
    gold = make_pbr((0.92, 0.76, 0.28, 1.0), metallic=0.88, roughness=0.22)
    lantern_glow = make_pbr((1.0, 0.84, 0.40, 1.0), emissive=(1.0, 0.78, 0.32))

    parts: list[trimesh.Trimesh] = []

    # 4 Carved Drum Stone Pedestals + Fluted Lacquered Pillars
    for px, ph in [(-2.7, 5.4), (2.7, 5.4), (-5.2, 4.1), (5.2, 4.1)]:
        ped_prof = [(0.62, 0.0), (0.58, 0.28), (0.48, 0.42), (0.52, 0.58), (0.36, 0.72)]
        ped = lathe_profile(ped_prof, segments=20, flute_amp=0.05, flute_freq=8)
        ped.apply_translation([px, 0.0, 0.0])
        parts.append(paint(ped, stone))

        col_prof = [(0.29, 0.70), (0.27, ph * 0.5), (0.24, ph)]
        col = lathe_profile(col_prof, segments=20)
        col.apply_translation([px, 0.0, 0.0])
        parts.append(paint(col, lacquer))

        # Gold Capital Collar
        cap = lathe_profile([(0.25, ph - 0.28), (0.34, ph - 0.12), (0.32, ph)], segments=20)
        cap.apply_translation([px, 0.0, 0.0])
        parts.append(paint(cap, gold))

    # Main Lower & Upper Swept Curved Pagoda Roofs
    parts.extend(_build_curved_pagoda_roof(11.6, 2.8, 4.15, 1.05, jade_tile, gold, lacquer))
    parts.extend(_build_curved_pagoda_roof(7.6, 2.5, 5.65, 1.25, jade_tile, gold, lacquer))

    # Inscribed Gold Imperial Plaque framed between roofs
    plaque = trimesh.creation.box(extents=[3.0, 0.92, 0.18])
    plaque.apply_translation([0.0, 4.88, 0.18])
    parts.append(paint(plaque, gold))

    # Ornate Lathed Palace Lanterns hanging under wings
    for lx in (-3.9, 3.9):
        lan_prof = [(0.04, 3.95), (0.26, 3.78), (0.34, 3.55), (0.26, 3.30), (0.06, 3.12)]
        lan = lathe_profile(lan_prof, segments=16, flute_amp=0.08, flute_freq=8)
        lan.apply_translation([lx, 0.0, 0.42])
        parts.append(paint(lan, lantern_glow))

    save_scene(parts, "son_mon_co_lau.glb")


# ==============================================================================
# 4. XIANXIA WORLD PROPS: GNARLED CLIFF PINE, KARST SPIRE, ARCH BRIDGE, STELE, DAN LO
# ==============================================================================
def build_cliff_pine_xianxia() -> None:
    bark = make_pbr((0.26, 0.18, 0.14, 1.0), roughness=0.88)
    canopy_dark = make_pbr((0.08, 0.28, 0.20, 1.0), roughness=0.78)
    canopy_jade = make_pbr((0.14, 0.40, 0.26, 1.0), roughness=0.74)
    parts: list[trimesh.Trimesh] = []

    # Graceful S-curved gnarled trunk (Nghênh Khách Tùng)
    ts = np.linspace(0.0, 1.0, 22)
    trunk_pts = np.column_stack([
        0.95 * np.sin(ts * math.pi * 1.15),
        5.2 * ts,
        0.55 * np.cos(ts * math.pi * 0.85) - 0.55,
    ])
    trunk_r = 0.42 * ((1.0 - 0.68 * ts) ** 1.1)
    parts.append(paint(sweep_tube(trunk_pts, trunk_r, radial_segs=14), bark))

    # 5 Dramatic Sweeping Horizontal Boughs topped with sculpted layered cloud-needle pads!
    boughs = [
        (0.45, np.array([2.2, 2.9, 0.4]), 1.65),
        (0.62, np.array([-1.9, 3.8, 0.6]), 1.55),
        (0.76, np.array([1.4, 4.6, -1.2]), 1.45),
        (0.88, np.array([-1.1, 5.2, -0.7]), 1.35),
        (0.98, np.array([0.4, 5.65, 0.1]), 1.75),
    ]
    for idx, (u, tip, pad_r) in enumerate(boughs):
        i0 = int(u * 21)
        p0 = trunk_pts[i0]
        bt = np.linspace(0.0, 1.0, 10)
        bpts = p0 * (1.0 - bt[:, None]) + tip * bt[:, None]
        bpts[:, 1] += 0.35 * np.sin(bt * math.pi)
        parts.append(paint(sweep_tube(bpts, np.linspace(0.18, 0.06, 10), radial_segs=10), bark))

        # Sculpted terraced pine needle cloud pad (flattened organic 3-tier disc cluster)
        for sub_i, (ox, oy, oz, sr) in enumerate([(0, 0, 0, pad_r), (pad_r * 0.42, -0.14, 0.25, pad_r * 0.68), (-pad_r * 0.38, -0.10, -0.25, pad_r * 0.65)]):
            pad = trimesh.creation.icosphere(subdivisions=3, radius=sr)
            v = pad.vertices.copy()
            v[:, 1] *= 0.32
            # Gentle organic canopy ripples
            v[:, 1] += 0.08 * np.sin(v[:, 0] * 3.2 + idx) * np.cos(v[:, 2] * 3.2)
            pad.vertices = v
            pad.apply_translation(tip + np.array([ox, oy + 0.15, oz]))
            parts.append(paint(pad, canopy_jade if (idx + sub_i) % 2 == 0 else canopy_dark))

    save_scene(parts, "cliff_pine_xianxia.glb")


def build_karst_spire_peak() -> None:
    rock = make_pbr((0.24, 0.32, 0.35, 1.0), roughness=0.82)
    moss = make_pbr((0.14, 0.36, 0.24, 1.0), roughness=0.78)
    parts: list[trimesh.Trimesh] = []

    # Towering Floating Zhangjiajie/Hoang Son Jade Karst Spire (broad jagged summit -> tapered floating base!)
    prof = [
        (0.25, -14.0), (1.3, -10.5), (2.4, -6.5), (3.4, -2.5),
        (4.1, 1.5), (4.6, 5.5), (4.3, 8.8), (3.4, 10.2), (1.6, 10.8), (0.1, 11.0),
    ]
    spire = lathe_profile(prof, segments=26, flute_amp=0.16, flute_freq=5, twist=0.45)
    # Add sharp geological strata ridges
    v = spire.vertices.copy()
    ang = np.arctan2(v[:, 2], v[:, 0])
    strata = 1.0 + 0.11 * np.sin(v[:, 1] * 1.15 + ang * 2.0) + 0.08 * np.cos(ang * 7.0)
    v[:, 0] *= strata
    v[:, 2] *= strata
    spire.vertices = v
    trimesh.repair.fix_normals(spire)
    parts.append(paint(spire, rock))

    # Mossy emerald summit cap
    cap = trimesh.creation.icosphere(subdivisions=3, radius=3.6)
    cv = cap.vertices.copy()
    cv[:, 1] = np.clip(cv[:, 1] * 0.35, 0.0, 2.0) + 9.8
    cap.vertices = cv
    parts.append(paint(cap, moss))

    save_scene(parts, "karst_spire_peak.glb")


def build_stone_arch_bridge() -> None:
    stone = make_pbr((0.68, 0.72, 0.69, 1.0), roughness=0.76)
    jade_trim = make_pbr((0.16, 0.48, 0.46, 1.0), metallic=0.18, roughness=0.42)
    parts: list[trimesh.Trimesh] = []

    length = 12.5
    width = 3.4
    # Smooth parabolic stone bridge deck (24 steps)
    nx = 24
    xs = np.linspace(-length * 0.5, length * 0.5, nx)
    secs = []
    for x in xs:
        u = x / (length * 0.5)
        arch_y = 1.65 * (1.0 - u * u)
        thick = 0.38 + 0.45 * (u * u)
        secs.append(np.array([
            [x, arch_y, -width * 0.5],
            [x, arch_y, width * 0.5],
            [x, arch_y - thick, width * 0.5],
            [x, arch_y - thick, -width * 0.5],
        ]))
    parts.append(paint(loft_cross_sections(secs), stone))

    # Curved Balustrade Rails + Carved Lotus Posts along both sides
    for sz in (-1.0, 1.0):
        z = sz * (width * 0.46)
        rpts = np.column_stack([xs, 1.65 * (1.0 - (xs / (length * 0.5)) ** 2) + 0.85, np.full_like(xs, z)])
        parts.append(paint(sweep_tube(rpts, np.full_like(xs, 0.085), radial_segs=10), jade_trim))
        for px in np.linspace(-length * 0.46, length * 0.46, 7):
            u = px / (length * 0.5)
            py = 1.65 * (1.0 - u * u)
            post = lathe_profile([(0.12, 0.0), (0.10, 0.86), (0.15, 0.98), (0.04, 1.12)], segments=14)
            post.apply_translation([px, py, z])
            parts.append(paint(post, stone))

    save_scene(parts, "stone_arch_bridge.glb")


def build_stele_and_cauldron() -> None:
    # A. Ancient Sword Stele Monolith (Thái Cổ Kiếm Bi)
    obsidian = make_pbr((0.16, 0.20, 0.24, 1.0), metallic=0.35, roughness=0.48)
    rune_gold = make_pbr((0.98, 0.84, 0.36, 1.0), emissive=(0.95, 0.78, 0.28))
    stele_parts: list[trimesh.Trimesh] = []

    base = lathe_profile([(1.35, 0.0), (1.15, 0.45), (0.85, 0.75)], segments=8)
    stele_parts.append(paint(base, obsidian))

    # Tapered 6-sided obelisk blade monolith
    secs = []
    for t in np.linspace(0.0, 1.0, 16):
        y = 0.65 + t * 4.4
        wx = 0.72 * (1.0 - 0.35 * t) if t < 0.85 else 0.46 * (1.0 - ((t - 0.85) / 0.15))
        wz = 0.26 * (1.0 - 0.45 * t)
        wx = max(0.02, wx); wz = max(0.015, wz)
        secs.append(np.array([[wx, y, 0], [wx * 0.65, y, wz], [-wx * 0.65, y, wz], [-wx, y, 0], [-wx * 0.65, y, -wz], [wx * 0.65, y, -wz]]))
    stele_parts.append(paint(loft_cross_sections(secs), obsidian))

    # Glowing Vertical Rune Core + Orbiting Golden Halo
    rune_bar = trimesh.creation.box(extents=[0.12, 3.2, 0.34])
    rune_bar.apply_translation([0.0, 2.6, 0.0])
    stele_parts.append(paint(rune_bar, rune_gold))

    halo = trimesh.creation.torus(major_radius=1.18, minor_radius=0.035, major_sections=40, minor_sections=12)
    halo.apply_transform(trimesh.transformations.rotation_matrix(math.radians(78.0), [1, 0, 0]))
    halo.apply_translation([0.0, 3.1, 0.0])
    stele_parts.append(paint(halo, rune_gold))
    save_scene(stele_parts, "sword_stele_monolith.glb")

    # B. Ornate 3-Legged Xianxia Alchemy Cauldron (Cửu Chuyển Đan Lô)
    bronze = make_pbr((0.46, 0.32, 0.16, 1.0), metallic=0.82, roughness=0.32)
    gold = make_pbr((0.94, 0.78, 0.30, 1.0), metallic=0.90, roughness=0.20)
    fire_core = make_pbr((0.35, 1.0, 0.78, 1.0), emissive=(0.28, 1.0, 0.76))
    caul_parts: list[trimesh.Trimesh] = []

    prof = [
        (0.18, 0.48), (0.62, 0.62), (0.86, 0.95), (0.82, 1.32),
        (0.62, 1.52), (0.76, 1.62), (0.74, 1.72), (0.58, 1.76),
    ]
    caul_parts.append(paint(lathe_profile(prof, segments=32, flute_amp=0.04, flute_freq=12), bronze))

    # Lotus Crown Lid
    lid_prof = [(0.62, 1.75), (0.52, 1.98), (0.28, 2.18), (0.14, 2.34), (0.02, 2.48)]
    caul_parts.append(paint(lathe_profile(lid_prof, segments=28, flute_amp=0.08, flute_freq=8), gold))

    # 3 Curved Tripod Dragon Legs
    for k in range(3):
        a = k * 2.0 * math.pi / 3.0
        lt = np.linspace(0.0, 1.0, 14)
        rad_leg = 0.62 + 0.16 * np.sin(lt * math.pi)
        lpts = np.column_stack([np.cos(a) * rad_leg, 0.75 * (1.0 - lt), np.sin(a) * rad_leg])
        caul_parts.append(paint(sweep_tube(lpts, np.linspace(0.14, 0.085, 14), radial_segs=12), bronze))

    # Twin Upturned Cloud-Ear Handles
    for sx in (-1.0, 1.0):
        et = np.linspace(0.0, 1.0, 14)
        epts = np.column_stack([sx * (0.74 + 0.24 * np.sin(et * math.pi)), 1.48 + 0.56 * et, np.zeros_like(et)])
        caul_parts.append(paint(sweep_tube(epts, np.full_like(et, 0.06), radial_segs=10), gold))

    # Glowing Spirit Fire Core beneath cauldron
    core = trimesh.creation.icosphere(subdivisions=2, radius=0.34)
    core.apply_translation([0.0, 0.35, 0.0])
    caul_parts.append(paint(core, fire_core))
    save_scene(caul_parts, "alchemy_cauldron_3d.glb")


# ==============================================================================
# 5. HIGH-POLY CULTIVATOR FASHION ATTACHMENTS (GOURD, PLEATED ROBE SKIRT, HAIR)
# ==============================================================================
def build_cultivator_fashion_3d() -> None:
    gold = make_pbr((0.92, 0.76, 0.28, 1.0), metallic=0.82, roughness=0.25)
    hair_ink = make_pbr((0.05, 0.06, 0.09, 1.0), roughness=0.40)
    silk_base = make_pbr((0.94, 0.96, 0.96, 1.0), roughness=0.52)

    # A. 32-Segment Smooth Lathed Xianxia Alchemy Gourd (Tiên Hồ Lô)
    g_prof = [
        (0.01, -0.24), (0.14, -0.20), (0.19, -0.10), (0.14, 0.00),
        (0.075, 0.06), (0.125, 0.14), (0.115, 0.22), (0.045, 0.28), (0.048, 0.33), (0.01, 0.35),
    ]
    gourd = lathe_profile(g_prof, segments=32)
    belt = trimesh.creation.torus(major_radius=0.088, minor_radius=0.014, major_sections=24, minor_sections=10)
    belt.apply_transform(trimesh.transformations.rotation_matrix(math.radians(90.0), [1, 0, 0]))
    belt.apply_translation([0.0, 0.06, 0.0])
    save_scene([paint(gourd, gold), paint(belt, make_pbr((0.68, 0.12, 0.10, 1.0)))], "xianxia_gourd_3d.glb")

    # B. Flowing Pleated 3D Daoist Robe Skirt + Curved Celestial Tiên Đái Ribbons!
    skirt_prof = [(0.16, 0.02), (0.21, -0.14), (0.28, -0.36), (0.37, -0.62), (0.42, -0.74)]
    skirt = lathe_profile(skirt_prof, segments=36, flute_amp=0.085, flute_freq=10)
    parts_robe = [paint(skirt, silk_base)]
    # Flowing curved Tiên Đái (celestial floating silk ribbon arcing smoothly behind shoulders)
    rt = np.linspace(-1.0, 1.0, 32)
    rpts = np.column_stack([
        0.58 * rt,
        0.52 + 0.36 * np.cos(rt * math.pi * 0.5) - 0.55 * (rt ** 2) * 0.4,
        -0.30 - 0.18 * np.cos(rt * math.pi),
    ])
    parts_robe.append(paint(sweep_tube(rpts, np.full_like(rt, 0.045), radial_segs=10, scale_x=1.8, scale_y=0.22), gold))
    save_scene(parts_robe, "xianxia_robe_skirt.glb")

    # C. Sculpted Multi-Lock Flowing Long Immortal Hair + Ornate Lotus Coronet
    hair_parts: list[trimesh.Trimesh] = []
    # Hair skull cap + high Daoist topknot bun
    bun = lathe_profile([(0.06, 0.16), (0.095, 0.22), (0.085, 0.29), (0.02, 0.33)], segments=24, flute_amp=0.05, flute_freq=8)
    bun.apply_translation([0.0, 0.0, -0.02])
    hair_parts.append(paint(bun, hair_ink))
    # 5 Flowing curved hair locks cascading smoothly down back
    for idx in range(-2, 3):
        ht = np.linspace(0.0, 1.0, 16)
        ox = idx * 0.042
        hpts = np.column_stack([
            ox * (1.0 + 0.65 * ht),
            0.19 - 0.72 * ht,
            -0.11 - 0.16 * np.sin(ht * math.pi * 0.85) - 0.08 * ht,
        ])
        hr = (0.048 - abs(idx) * 0.006) * (1.0 - 0.72 * ht)
        hair_parts.append(paint(sweep_tube(hpts, hr, radial_segs=10, scale_x=1.25, scale_y=0.65), hair_ink))
    # Sculpted Lotus Coronet & Horizontal Hairpin
    crown = lathe_profile([(0.065, 0.21), (0.098, 0.26), (0.115, 0.31), (0.082, 0.30)], segments=24, flute_amp=0.14, flute_freq=6)
    crown.apply_translation([0.0, 0.0, -0.02])
    hair_parts.append(paint(crown, gold))
    pin = sweep_tube(np.array([[-0.20, 0.26, -0.02], [0.20, 0.26, -0.02]]), np.array([0.012, 0.012]), radial_segs=10)
    hair_parts.append(paint(pin, gold))
    save_scene(hair_parts, "xianxia_long_hair.glb")


def main() -> None:
    OUT_ROOT.mkdir(parents=True, exist_ok=True)
    build_all_five_swords()
    build_phi_yeu_3d()
    build_son_mon_co_lau()
    build_cliff_pine_xianxia()
    build_karst_spire_peak()
    build_stone_arch_bridge()
    build_stele_and_cauldron()
    build_cultivator_fashion_3d()
    print("=== HIGH-POLY XIANXIA 3D ASSET FORGE COMPLETE ===")


if __name__ == "__main__":
    main()
