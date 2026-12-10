"""HH3D Xianxia World Visual Overhaul 3D Asset Forge (trimesh + numpy).

Forges:
  A. Card-Canopy HH3D Trees (ZERO cotton-candy blob spheres!):
     - peach_tree_trunk.glb + peach_tree_canopy.glb (gnarled bark + 32 angled UV blossom cards)
     - cliff_pine_trunk.glb + cliff_pine_canopy.glb (S-curve pine + 28 horizontal ink-wash needle cards)
  B. Signature Xianxia Environmental Storytelling Props (9 models):
     - iron_chain_segment.glb     (14m catenary Thiet Toa Lien Phong!)
     - sect_banner_pole.glb       (carved lacquer banner pole w/ dragon finial)
     - lantern_arch_string.glb    (12m drooping crimson palace lantern garland)
     - wooden_sampan_boat.glb     (curved river sampan w/ bamboo awning & lantern)
     - incense_brazier_3d.glb     (ornate 3-legged bronze incense cauldron)
     - jade_balustrade_rail.glb   (carved Han Bach Ngoc white-jade terrace railing)
     - cosmic_palace_ruin.glb     (shattered celestial temple pillars & void stairs!)
     - shattered_planet_ring.glb  (distant fractured 3D planet w/ planetary ring!)
     - spirit_vein_shrine.glb     (Linh Mach Tranh Doat floating jade crystal shrine!)
  C. 4 Zone-Specific High-Poly 3D Enemy Models:
     - enemy_bamboo_wolf.glb          (Truc Lam Yeu Lang — quadruped spirit wolf)
     - enemy_blood_sword_spirit.glb   (Huyet Sat Kiem Linh — haunted orbiting sword spirit)
     - enemy_void_star_wyrm.glb       (Hu Khong Tinh Mang — celestial space serpent)
     - enemy_ancient_god_colossus.glb (Co Than Tan Anh / Tinh Hoang Boss w/ 6 star orbs!)
"""

from __future__ import annotations

import math
from pathlib import Path
import numpy as np
import trimesh
from trimesh.visual.material import PBRMaterial

OUT_ROOT = Path("c:/dev/tutien-25d/assets/models/xianxia")


def make_pbr(
    rgba: tuple[float, float, float, float],
    metallic: float = 0.0,
    roughness: float = 0.55,
    emissive: tuple[float, float, float] | None = None,
) -> PBRMaterial:
    mat = PBRMaterial(
        baseColorFactor=[int(min(1.0, max(0.0, c)) * 255) for c in rgba],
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


def xform(mesh: trimesh.Trimesh, pos=(0.0, 0.0, 0.0), rot_xyz=(0.0, 0.0, 0.0), scale=(1.0, 1.0, 1.0)) -> trimesh.Trimesh:
    m = mesh.copy()
    S = np.diag([scale[0], scale[1], scale[2], 1.0])
    Rx = trimesh.transformations.rotation_matrix(math.radians(rot_xyz[0]), [1, 0, 0])
    Ry = trimesh.transformations.rotation_matrix(math.radians(rot_xyz[1]), [0, 1, 0])
    Rz = trimesh.transformations.rotation_matrix(math.radians(rot_xyz[2]), [0, 0, 1])
    T = trimesh.transformations.translation_matrix(pos)
    m.apply_transform(T @ Ry @ Rx @ Rz @ S)
    return m


def safe_normals(m: trimesh.Trimesh) -> None:
    try:
        trimesh.repair.fix_normals(m, multibody=False)
    except Exception:
        pass
    _ = m.vertex_normals


def lathe_profile(profile_rz: list[tuple[float, float]], segments: int = 20) -> trimesh.Trimesh:
    verts = []
    for r, h in profile_rz:
        for si in range(segments):
            ang = 2.0 * math.pi * si / segments
            rr = max(0.001, r)
            verts.append([rr * math.cos(ang), h, rr * math.sin(ang)])
    faces = []
    for ri in range(len(profile_rz) - 1):
        b0, b1 = ri * segments, (ri + 1) * segments
        for si in range(segments):
            sn = (si + 1) % segments
            faces.append([b0 + si, b0 + sn, b1 + sn])
            faces.append([b0 + si, b1 + sn, b1 + si])
    m = trimesh.Trimesh(vertices=np.asarray(verts), faces=np.asarray(faces), process=True)
    safe_normals(m)
    return m


def loft_sections(sections: list[np.ndarray], close_caps: bool = True) -> trimesh.Trimesh:
    n_sec = len(sections)
    n_pts = len(sections[0])
    verts = np.vstack(sections).astype(np.float64)
    faces = []
    for si in range(n_sec - 1):
        b0, b1 = si * n_pts, (si + 1) * n_pts
        for pi in range(n_pts):
            pn = (pi + 1) % n_pts
            faces.append([b0 + pi, b0 + pn, b1 + pn])
            faces.append([b0 + pi, b1 + pn, b1 + pi])
    if close_caps:
        c0 = verts[:n_pts].mean(axis=0)
        c1 = verts[-n_pts:].mean(axis=0)
        i0, i1 = len(verts), len(verts) + 1
        verts = np.vstack([verts, c0, c1])
        lb = (n_sec - 1) * n_pts
        for pi in range(n_pts):
            pn = (pi + 1) % n_pts
            faces.append([i0, pn, pi])
            faces.append([i1, lb + pi, lb + pn])
    m = trimesh.Trimesh(vertices=verts, faces=np.asarray(faces), process=True)
    safe_normals(m)
    return m


def sweep_tube(centers: np.ndarray, radii: np.ndarray, radial_segs: int = 12, sx: float = 1.0, sy: float = 1.0) -> trimesh.Trimesh:
    sections = []
    n = len(centers)
    for i in range(n):
        tang = centers[1] - centers[0] if i == 0 else (centers[-1] - centers[-2] if i == n - 1 else centers[i + 1] - centers[i - 1])
        nt = np.linalg.norm(tang)
        tang = tang / nt if nt > 1e-6 else np.array([0.0, 1.0, 0.0])
        up = np.array([0.0, 1.0, 0.0]) if abs(tang[1]) < 0.92 else np.array([1.0, 0.0, 0.0])
        right = np.cross(up, tang)
        right /= max(1e-6, np.linalg.norm(right))
        rup = np.cross(tang, right)
        r = float(radii[i])
        ring = [
            centers[i] + right * (math.cos(2.0 * math.pi * s / radial_segs) * r * sx)
            + rup * (math.sin(2.0 * math.pi * s / radial_segs) * r * sy)
            for s in range(radial_segs)
        ]
        sections.append(np.asarray(ring))
    return loft_sections(sections, close_caps=True)


def make_curved_foliage_card(w: float, h: float, arch: float = 0.28) -> trimesh.Trimesh:
    """3x3 gently domed botanical foliage card preserving crisp 0..1 UVs for Alpha-Cutout cards!"""
    verts = []
    uvs = []
    faces = []
    for iy in range(3):
        v = iy / 2.0
        for ix in range(3):
            u = ix / 2.0
            x = (u - 0.5) * w
            z = (v - 0.5) * h
            y = arch * (1.0 - ((u - 0.5) * 2.0) ** 2 * 0.5 - ((v - 0.5) * 2.0) ** 2 * 0.5)
            verts.append([x, y, z])
            uvs.append([u, v])
    for iy in range(2):
        for ix in range(2):
            a = iy * 3 + ix
            b, c, d = a + 1, a + 3, a + 4
            faces.append([a, c, b])
            faces.append([b, c, d])
    m = trimesh.Trimesh(vertices=np.asarray(verts), faces=np.asarray(faces), process=False)
    m.visual = trimesh.visual.TextureVisuals(uv=np.asarray(uvs, dtype=np.float32))
    safe_normals(m)
    return m


def save_scene(parts: list[trimesh.Trimesh], filename: str, preserve_uv: bool = False) -> None:
    grouped: dict[int, tuple[PBRMaterial, list[trimesh.Trimesh]]] = {}
    for m in parts:
        mat = m.visual.material
        key = id(mat)
        if key not in grouped:
            grouped[key] = (mat, [])
        grouped[key][1].append(m)

    scene = trimesh.Scene()
    total_tris = 0
    for idx, (_key, (mat, meshes)) in enumerate(grouped.items()):
        merged = trimesh.util.concatenate(meshes) if len(meshes) > 1 else meshes[0]
        if preserve_uv and hasattr(merged.visual, "uv") and merged.visual.uv is not None:
            merged.visual = trimesh.visual.TextureVisuals(uv=merged.visual.uv, material=mat)
        else:
            verts = merged.vertices
            uv = np.column_stack([verts[:, 0] * 0.35 + verts[:, 2] * 0.15, verts[:, 1] * 0.35 + verts[:, 2] * 0.35])
            merged.visual = trimesh.visual.TextureVisuals(uv=uv, material=mat)
        scene.add_geometry(merged, node_name=f"s_{idx}")
        total_tris += len(merged.faces)

    dst = OUT_ROOT / filename
    dst.parent.mkdir(parents=True, exist_ok=True)
    scene.export(dst)
    print(f"[GLB] {filename:34s} -> {total_tris:6d} tris ({len(grouped)} surfaces)")


# ==============================================================================
# A. HH3D CARD-CANOPY TREES (ZERO COTTON-CANDY BLOBS!)
# ==============================================================================
def forge_peach_tree_v2() -> None:
    bark = make_pbr((0.28, 0.16, 0.13, 1.0), roughness=0.86)
    card_mat = make_pbr((1.0, 0.94, 0.96, 1.0), roughness=0.58)
    rng = np.random.default_rng(77112)

    trunk_parts: list[trimesh.Trimesh] = []
    canopy_parts: list[trimesh.Trimesh] = []

    ts = np.linspace(0.0, 1.0, 16)
    tpts = np.array([[0.72 * math.sin(t * 2.5), t * 4.6, 0.42 * math.cos(t * 2.0) - 0.42] for t in ts])
    trads = np.array([0.56 * ((1.0 - t) ** 0.72) + 0.15 for t in ts])
    trunk_parts.append(paint(sweep_tube(tpts, trads, radial_segs=14), bark))

    for ri in range(5):
        ang = ri * (math.tau / 5.0) + 0.25
        rpts = np.array([[0.22 * math.cos(ang), 0.5, 0.22 * math.sin(ang)], [0.85 * math.cos(ang), 0.16, 0.85 * math.sin(ang)], [1.35 * math.cos(ang), -0.08, 1.35 * math.sin(ang)]])
        trunk_parts.append(paint(sweep_tube(rpts, np.array([0.24, 0.15, 0.05]), radial_segs=8), bark))

    branches = [
        (0.60, 2.9, 0.0, 3.6, 4.7, 1.4),
        (0.45, 3.3, 0.2, -3.1, 5.1, 1.8),
        (0.30, 3.7, -0.3, -2.9, 5.5, -2.3),
        (0.42, 3.6, -0.2, 2.9, 5.4, -2.2),
        (0.35, 4.2, 0.0, 0.4, 6.7, 0.5),
        (0.50, 2.7, 0.1, 1.5, 4.2, 3.3),
        (0.25, 3.9, 0.1, -1.8, 6.2, -0.4),
    ]
    for sx, sy, sz, ex, ey, ez in branches:
        bs = np.linspace(0.0, 1.0, 10)
        bpts = np.array([[sx + (ex - sx) * t + 0.25 * math.sin(t * math.pi), sy + (ey - sy) * (t ** 0.82) + 0.42 * math.sin(t * math.pi), sz + (ez - sz) * t] for t in bs])
        trunk_parts.append(paint(sweep_tube(bpts, np.array([0.20 * (1.0 - 0.72 * t) for t in bs]), radial_segs=10), bark))

        # 5 Crisscrossed angled translucent blossom cards per branch tip = lush airy blossom boughs!
        for ci in range(5):
            off = rng.normal(0.0, 0.85, size=3)
            off[1] *= 0.45
            sz_c = float(rng.uniform(2.5, 3.6))
            card = make_curved_foliage_card(sz_c, sz_c, arch=0.45)
            card.visual.material = card_mat
            rot = (float(rng.uniform(-34.0, 34.0)), float(rng.uniform(0.0, 360.0)), float(rng.uniform(-28.0, 28.0)))
            canopy_parts.append(xform(card, pos=(ex + off[0], ey + off[1], ez + off[2]), rot_xyz=rot))

    save_scene(trunk_parts, "peach_tree_trunk.glb")
    save_scene(canopy_parts, "peach_tree_canopy.glb", preserve_uv=True)


def forge_cliff_pine_v2() -> None:
    bark = make_pbr((0.26, 0.18, 0.14, 1.0), roughness=0.88)
    card_mat = make_pbr((0.92, 1.0, 0.94, 1.0), roughness=0.64)
    rng = np.random.default_rng(88223)

    trunk_parts: list[trimesh.Trimesh] = []
    canopy_parts: list[trimesh.Trimesh] = []

    ts = np.linspace(0.0, 1.0, 16)
    tpts = np.array([[1.25 * math.sin(t * 2.9), t * 6.4, 0.65 * math.cos(t * 2.1) - 0.65] for t in ts])
    trads = np.array([0.48 * ((1.0 - t) ** 0.78) + 0.11 for t in ts])
    trunk_parts.append(paint(sweep_tube(tpts, trads, radial_segs=12), bark))

    # Sweeping horizontal Nghenh Khach Tung boughs with flat layered scroll-painting pine cloud cards!
    boughs = [
        (0.95, 3.2, 0.1, 4.2, 3.8, 1.1, 3.8),
        (0.75, 4.1, -0.2, -3.4, 4.5, 1.4, 3.5),
        (0.40, 4.9, -0.3, 3.1, 5.4, -2.0, 3.4),
        (0.20, 5.5, 0.1, -2.8, 5.9, -1.6, 3.2),
        (0.15, 6.2, -0.1, 1.1, 6.9, 0.8, 3.8),
        (0.65, 3.6, 0.3, 1.6, 4.0, 3.2, 3.1),
    ]
    for sx, sy, sz, ex, ey, ez, span in boughs:
        bs = np.linspace(0.0, 1.0, 9)
        bpts = np.array([[sx + (ex - sx) * t, sy + (ey - sy) * t + 0.25 * math.sin(t * math.pi), sz + (ez - sz) * t] for t in bs])
        trunk_parts.append(paint(sweep_tube(bpts, np.array([0.18 * (1.0 - 0.75 * t) for t in bs]), radial_segs=9), bark))

        for layer in range(4):
            off = rng.normal(0.0, 0.65, size=3)
            off[1] = (layer - 1.5) * 0.34
            card = make_curved_foliage_card(span * float(rng.uniform(0.85, 1.15)), span * 0.82, arch=0.32)
            card.visual.material = card_mat
            rot = (float(rng.uniform(-16.0, 16.0)), float(rng.uniform(0.0, 360.0)), float(rng.uniform(-14.0, 14.0)))
            canopy_parts.append(xform(card, pos=(ex + off[0], ey + off[1], ez + off[2]), rot_xyz=rot))

    save_scene(trunk_parts, "cliff_pine_trunk.glb")
    save_scene(canopy_parts, "cliff_pine_canopy.glb", preserve_uv=True)


# ==============================================================================
# B. SIGNATURE XIANXIA ENVIRONMENTAL STORYTELLING PROPS
# ==============================================================================
def forge_iron_chain_segment() -> None:
    """14m catenary sagging monumental ancient iron chain (Thiet Toa Lien Phong)."""
    iron = make_pbr((0.20, 0.19, 0.22, 1.0), metallic=0.82, roughness=0.46)
    parts = []
    length = 14.0
    n_links = 19
    for i in range(n_links):
        t = (i + 0.5) / n_links
        x = (t - 0.5) * length
        u = (t - 0.5) * 2.0  # -1..1
        y = -1.65 * (1.0 - u * u)  # Natural heavy catenary sag!
        slope_deg = math.degrees(math.atan(3.3 * u / (length * 0.5)))
        link = trimesh.creation.torus(major_radius=0.46, minor_radius=0.11, major_sections=16, minor_sections=8)
        link = xform(link, scale=(1.45, 0.82, 1.0))
        twist_x = 0.0 if i % 2 == 0 else 90.0
        parts.append(paint(xform(link, pos=(x, y, 0.0), rot_xyz=(twist_x, 0.0, slope_deg)), iron))
    save_scene(parts, "iron_chain_segment.glb")


def forge_sect_banner_pole() -> None:
    pole_red = make_pbr((0.58, 0.14, 0.12, 1.0), roughness=0.44)
    gold = make_pbr((0.90, 0.74, 0.30, 1.0), metallic=0.82, roughness=0.26)
    stone = make_pbr((0.66, 0.70, 0.68, 1.0), roughness=0.62)
    parts = [
        paint(lathe_profile([(0.46, 0.0), (0.42, 0.22), (0.28, 0.42), (0.16, 0.52)], segments=12), stone),
        paint(xform(trimesh.creation.cylinder(radius=0.085, height=5.8, sections=14), pos=(0.0, 3.35, 0.0)), pole_red),
        paint(xform(trimesh.creation.cylinder(radius=0.055, height=1.65, sections=10), pos=(0.68, 5.75, 0.0), rot_xyz=(0.0, 0.0, 90.0)), gold),
        paint(xform(lathe_profile([(0.12, 0.0), (0.22, 0.18), (0.14, 0.42), (0.02, 0.68)], segments=14), pos=(0.0, 6.22, 0.0)), gold),
    ]
    save_scene(parts, "sect_banner_pole.glb")


def forge_lantern_arch_string() -> None:
    """12m drooping street garland with 5 glowing crimson palace lanterns for Ancient Town!"""
    rope = make_pbr((0.26, 0.14, 0.10, 1.0), roughness=0.72)
    lantern_red = make_pbr((0.96, 0.20, 0.12, 1.0), roughness=0.35, emissive=(0.95, 0.24, 0.08))
    gold = make_pbr((0.92, 0.75, 0.30, 1.0), metallic=0.78, roughness=0.30)
    parts = []
    xs = np.linspace(-6.0, 6.0, 19)
    cpts = np.array([[x, 4.8 - 1.15 * (1.0 - (x / 6.0) ** 2), 0.0] for x in xs])
    parts.append(paint(sweep_tube(cpts, np.full(len(xs), 0.035), radial_segs=6), rope))
    lprof = [(0.05, 0.0), (0.16, 0.08), (0.28, 0.26), (0.29, 0.46), (0.18, 0.62), (0.06, 0.70)]
    for lx in (-4.0, -2.0, 0.0, 2.0, 4.0):
        ly = 4.8 - 1.15 * (1.0 - (lx / 6.0) ** 2) - 0.85
        parts.append(paint(xform(lathe_profile(lprof, segments=16), pos=(lx, ly, 0.0)), lantern_red))
        parts.append(paint(xform(trimesh.creation.cylinder(radius=0.09, height=0.06, sections=12), pos=(lx, ly + 0.70, 0.0)), gold))
        parts.append(paint(xform(trimesh.creation.cylinder(radius=0.07, height=0.08, sections=12), pos=(lx, ly - 0.04, 0.0)), gold))
    save_scene(parts, "lantern_arch_string.glb")


def forge_wooden_sampan_boat() -> None:
    wood = make_pbr((0.42, 0.24, 0.14, 1.0), roughness=0.65)
    awning = make_pbr((0.68, 0.56, 0.34, 1.0), roughness=0.74)
    lantern = make_pbr((1.0, 0.72, 0.28, 1.0), roughness=0.28, emissive=(0.95, 0.55, 0.14))
    parts = []
    # Curved hull loft along Z (-2.8..+2.8)
    secs = []
    for i in range(13):
        t = (i / 12.0) * 2.0 - 1.0  # -1..1
        z = t * 2.85
        w = 0.88 * max(0.08, 1.0 - t * t * 0.92)
        h_bot = 0.28 * (t * t)
        h_rim = 0.56 + 0.42 * (t * t)
        secs.append(np.array([[-w, h_rim, z], [-w * 0.65, h_bot, z], [0.0, h_bot - 0.06, z], [w * 0.65, h_bot, z], [w, h_rim, z], [w * 0.72, h_rim - 0.08, z], [-w * 0.72, h_rim - 0.08, z]]))
    parts.append(paint(loft_sections(secs, close_caps=True), wood))
    # Arched woven bamboo canopy over center
    aw_secs = []
    for iz in range(8):
        z = -0.95 + iz * (1.90 / 7.0)
        ring = []
        for ia in range(11):
            a = math.pi * ia / 10.0
            ring.append([math.cos(a) * 0.82, 0.58 + math.sin(a) * 0.92, z])
        for ia in range(10, -1, -1):
            a = math.pi * ia / 10.0
            ring.append([math.cos(a) * 0.76, 0.54 + math.sin(a) * 0.86, z])
        aw_secs.append(np.asarray(ring))
    parts.append(paint(loft_sections(aw_secs, close_caps=False), awning))
    # Glowing bow lantern hanging off prow pole
    parts.append(paint(xform(trimesh.creation.cylinder(radius=0.03, height=1.25, sections=8), pos=(0.0, 1.05, 2.35), rot_xyz=(28.0, 0.0, 0.0)), wood))
    parts.append(paint(xform(lathe_profile([(0.04, 0.0), (0.16, 0.14), (0.15, 0.30), (0.04, 0.42)], segments=12), pos=(0.0, 1.15, 2.75)), lantern))
    save_scene(parts, "wooden_sampan_boat.glb")


def forge_incense_brazier() -> None:
    bronze = make_pbr((0.44, 0.34, 0.20, 1.0), metallic=0.76, roughness=0.40)
    ember = make_pbr((1.0, 0.45, 0.14, 1.0), roughness=0.35, emissive=(1.0, 0.40, 0.10))
    parts = [
        paint(lathe_profile([(0.62, 0.42), (0.86, 0.65), (0.94, 0.98), (0.82, 1.24), (0.96, 1.32), (0.78, 1.34)], segments=24), bronze),
        paint(xform(trimesh.creation.cylinder(radius=0.72, height=0.10, sections=20), pos=(0.0, 1.26, 0.0)), ember),
    ]
    for i in range(3):
        a = i * math.tau / 3.0
        leg = trimesh.creation.cylinder(radius=0.14, height=0.62, sections=12)
        parts.append(paint(xform(leg, pos=(0.56 * math.cos(a), 0.30, 0.56 * math.sin(a))), bronze))
    for sx in (-1.0, 1.0):
        ear = trimesh.creation.torus(major_radius=0.24, minor_radius=0.06, major_sections=14, minor_sections=8)
        parts.append(paint(xform(ear, pos=(sx * 0.94, 1.24, 0.0)), bronze))
    save_scene(parts, "incense_brazier_3d.glb")


def forge_jade_balustrade_rail() -> None:
    jade = make_pbr((0.78, 0.82, 0.78, 1.0), roughness=0.52)
    parts = [
        paint(xform(trimesh.creation.box([6.0, 0.20, 0.28]), pos=(0.0, 0.10, 0.0)), jade),
        paint(xform(trimesh.creation.box([6.0, 0.14, 0.22]), pos=(0.0, 0.98, 0.0)), jade),
        paint(xform(trimesh.creation.box([5.6, 0.52, 0.10]), pos=(0.0, 0.54, 0.0)), jade),
    ]
    for px in (-2.9, 0.0, 2.9):
        parts.append(paint(xform(trimesh.creation.box([0.28, 1.25, 0.28]), pos=(px, 0.62, 0.0)), jade))
        bud = lathe_profile([(0.13, 0.0), (0.16, 0.10), (0.12, 0.24), (0.02, 0.34)], segments=12)
        parts.append(paint(xform(bud, pos=(px, 1.24, 0.0)), jade))
    save_scene(parts, "jade_balustrade_rail.glb")


def forge_cosmic_palace_ruin() -> None:
    """Monumental shattered ancient celestial palace ruins floating on cosmic continents!"""
    obsidian = make_pbr((0.14, 0.15, 0.24, 1.0), metallic=0.35, roughness=0.48)
    gold = make_pbr((0.90, 0.74, 0.30, 1.0), metallic=0.84, roughness=0.28, emissive=(0.18, 0.14, 0.04))
    cyan_glow = make_pbr((0.36, 0.86, 1.0, 1.0), roughness=0.18, emissive=(0.40, 0.86, 1.0))
    parts = []

    # Broken stepped celestial terrace + stairs floating upward into the void
    parts.append(paint(xform(trimesh.creation.box([10.5, 0.75, 7.2]), pos=(0.0, 0.35, 0.0)), obsidian))
    for i in range(6):
        step = trimesh.creation.box([4.2 - i * 0.22, 0.28, 0.65])
        parts.append(paint(xform(step, pos=(0.0, 0.8 + i * 0.55, 3.6 + i * 0.85), rot_xyz=(0.0, i * 2.5, 0.0)), obsidian))

    # 4 Monumental Fluted Celestial Pillars (2 intact supporting a cracked lintel, 2 snapped diagonally!)
    pillar_defs = [(-4.2, -2.4, 8.8, 0.0), (4.2, -2.4, 8.6, 0.0), (-4.2, 2.2, 5.4, 14.0), (4.2, 2.2, 4.1, -18.0)]
    for px, pz, ph, tilt in pillar_defs:
        p = lathe_profile([(0.82, 0.0), (0.76, 0.55), (0.56, 0.90), (0.50, ph - 0.5), (0.64, ph)], segments=16)
        parts.append(paint(xform(p, pos=(px, 0.65, pz), rot_xyz=(0.0, 0.0, tilt)), obsidian))
        band = trimesh.creation.torus(major_radius=0.58, minor_radius=0.07, major_sections=16, minor_sections=8)
        parts.append(paint(xform(band, pos=(px, 0.65 + ph * 0.52, pz), rot_xyz=(90.0, 0.0, tilt)), gold))

    # Snapped monumental celestial lintel beam + broken bronze astronomical halo crowning the ruin!
    parts.append(paint(xform(trimesh.creation.box([10.4, 0.95, 1.35]), pos=(0.0, 9.5, -2.4), rot_xyz=(0.0, 0.0, -3.5)), obsidian))
    parts.append(paint(xform(trimesh.creation.box([10.6, 0.18, 1.48]), pos=(0.0, 10.0, -2.4), rot_xyz=(0.0, 0.0, -3.5)), gold))
    halo = trimesh.creation.torus(major_radius=3.2, minor_radius=0.16, major_sections=32, minor_sections=10)
    parts.append(paint(xform(halo, pos=(0.0, 11.4, -2.4), rot_xyz=(18.0, 10.0, 0.0)), gold))
    # Hovering Astral Core Crystal suspended inside the broken temple!
    core = lathe_profile([(0.02, 0.0), (0.68, 1.25), (0.02, 2.50)], segments=8)
    parts.append(paint(xform(core, pos=(0.0, 4.2, -1.6)), cyan_glow))
    save_scene(parts, "cosmic_palace_ruin.glb")


def forge_shattered_planet_ring() -> None:
    """Distant colossal fractured planet with tilted golden-sapphire debris rings for Outer Space parallax!"""
    crust = make_pbr((0.16, 0.14, 0.26, 1.0), roughness=0.72)
    core_glow = make_pbr((0.92, 0.48, 0.22, 1.0), roughness=0.25, emissive=(0.95, 0.42, 0.18))
    ring_mat = make_pbr((0.52, 0.70, 0.98, 1.0), metallic=0.25, roughness=0.45, emissive=(0.24, 0.42, 0.78))
    parts = []
    # Main fractured planet sphere + glowing magma core visible through cracks
    p1 = trimesh.creation.icosphere(subdivisions=3, radius=18.0)
    v = p1.vertices.copy()
    v *= (1.0 + 0.07 * np.sin(v[:, 0] * 0.35) * np.cos(v[:, 1] * 0.35))[:, None]
    p1.vertices = v
    safe_normals(p1)
    parts.append(paint(p1, crust))
    parts.append(paint(xform(trimesh.creation.icosphere(subdivisions=2, radius=15.5), pos=(3.5, 2.0, 2.5)), core_glow))
    # Detached floating continent chunk drifting away from the shattered hemisphere!
    chunk = trimesh.creation.icosphere(subdivisions=2, radius=6.4)
    parts.append(paint(xform(chunk, pos=(23.0, 11.0, 8.0), scale=(1.2, 0.75, 0.9)), crust))
    # Twin Concentric Tilted Planetary Rings!
    r1 = trimesh.creation.torus(major_radius=30.0, minor_radius=1.1, major_sections=48, minor_sections=8)
    r2 = trimesh.creation.torus(major_radius=36.0, minor_radius=0.65, major_sections=48, minor_sections=8)
    parts.append(paint(xform(r1, rot_xyz=(72.0, 18.0, 12.0), scale=(1.0, 1.0, 0.18)), ring_mat))
    parts.append(paint(xform(r2, rot_xyz=(72.0, 18.0, 12.0), scale=(1.0, 1.0, 0.14)), ring_mat))
    save_scene(parts, "shattered_planet_ring.glb")


def forge_spirit_vein_shrine() -> None:
    """Glowing Linh Mach Tranh Doat shrine marking dynamic exploration encounters!"""
    jade = make_pbr((0.68, 0.76, 0.74, 1.0), roughness=0.45)
    crystal = make_pbr((0.35, 1.0, 0.85, 1.0), roughness=0.14, emissive=(0.30, 1.0, 0.82))
    gold = make_pbr((0.94, 0.78, 0.30, 1.0), metallic=0.82, roughness=0.25)
    parts = [
        paint(lathe_profile([(1.75, 0.0), (1.55, 0.35), (1.15, 0.65), (0.85, 0.72)], segments=8), jade),
        paint(xform(lathe_profile([(0.02, 0.0), (0.55, 1.15), (0.48, 2.35), (0.02, 3.65)], segments=6), pos=(0.0, 1.15, 0.0)), crystal),
        paint(xform(trimesh.creation.torus(major_radius=1.15, minor_radius=0.06, major_sections=24, minor_sections=8), pos=(0.0, 2.65, 0.0), rot_xyz=(68.0, 0.0, 18.0)), gold),
        paint(xform(trimesh.creation.torus(major_radius=1.42, minor_radius=0.05, major_sections=24, minor_sections=8), pos=(0.0, 2.65, 0.0), rot_xyz=(-62.0, 35.0, 0.0)), crystal),
    ]
    save_scene(parts, "spirit_vein_shrine.glb")


# ==============================================================================
# C. 4 ZONE-SPECIFIC HIGH-POLY 3D ENEMY MODELS
# ==============================================================================
def forge_enemy_bamboo_wolf() -> None:
    """Truc Lam Yeu Lang (Quadruped Jade-Shadow Spirit Wolf for Truc Hai Co Tran)."""
    fur_dark = make_pbr((0.14, 0.22, 0.18, 1.0), roughness=0.72)
    fur_jade = make_pbr((0.24, 0.56, 0.34, 1.0), roughness=0.58, emissive=(0.06, 0.20, 0.10))
    eye_gold = make_pbr((1.0, 0.82, 0.20, 1.0), roughness=0.15, emissive=(1.0, 0.75, 0.12))
    parts = []
    # Lithe arched wolf spine body along Z (-0.9..+0.9)
    bpts = np.array([[0.0, 0.68, -0.85], [0.0, 0.82, -0.25], [0.0, 0.90, 0.35], [0.0, 1.05, 0.82], [0.0, 0.98, 1.18]])
    brads = np.array([0.22, 0.30, 0.38, 0.28, 0.14])
    parts.append(paint(sweep_tube(bpts, brads, radial_segs=14, sx=0.88, sy=1.08), fur_dark))
    # Pointed wolf ears + fierce glowing amber eyes + jagged jade dorsal mane spikes
    for sx in (-0.16, 0.16):
        ear = lathe_profile([(0.09, 0.0), (0.06, 0.18), (0.01, 0.36)], segments=8)
        parts.append(paint(xform(ear, pos=(sx, 1.18, 0.84), rot_xyz=(-16.0, 0.0, sx * -45.0)), fur_dark))
        parts.append(paint(xform(trimesh.creation.icosphere(subdivisions=1, radius=0.055), pos=(sx * 0.85, 1.08, 1.02)), eye_gold))
    for si in range(5):
        sp = lathe_profile([(0.12, 0.0), (0.08, 0.24), (0.01, 0.52)], segments=8)
        parts.append(paint(xform(sp, pos=(0.0, 1.05 - si * 0.04, 0.55 - si * 0.26), rot_xyz=(-38.0, 0.0, 0.0)), fur_jade))
    # 4 Athletic Wolf Legs
    for lx, lz in [(-0.26, 0.55), (0.26, 0.55), (-0.24, -0.68), (0.24, -0.68)]:
        lpts = np.array([[lx, 0.72, lz], [lx * 1.08, 0.38, lz - 0.08], [lx, 0.04, lz + 0.06]])
        parts.append(paint(sweep_tube(lpts, np.array([0.13, 0.09, 0.07]), radial_segs=10), fur_dark))
    # Sweeping jade-flame spirit tail
    tpts = np.array([[0.0, 0.72, -0.85], [0.0, 0.96, -1.28], [0.0, 1.24, -1.68]])
    parts.append(paint(sweep_tube(tpts, np.array([0.14, 0.18, 0.04]), radial_segs=10), fur_jade))
    save_scene(parts, "enemy_bamboo_wolf.glb")


def forge_enemy_blood_sword_spirit() -> None:
    """Huyet Sat Kiem Linh (Sentient floating blood-silver sword wraith for Thai Co Kiem Mo!)."""
    blade_dark = make_pbr((0.20, 0.16, 0.22, 1.0), metallic=0.82, roughness=0.30)
    crimson_glow = make_pbr((1.0, 0.20, 0.30, 1.0), roughness=0.14, emissive=(1.0, 0.18, 0.28))
    silver_glow = make_pbr((0.78, 0.92, 1.0, 1.0), roughness=0.16, emissive=(0.65, 0.88, 1.0))
    parts = []
    # Central floating 3.4m haunted ancient sword (vertical, point downward toward prey!)
    secs = []
    for i in range(14):
        u = i / 13.0
        y = 0.2 + u * 2.5
        hw = 0.26 * (u ** 0.55) if u < 0.2 else 0.26 * (1.0 - (u - 0.2) * 0.18)
        secs.append(np.array([[-hw, y, 0.0], [0.0, y, 0.09], [hw, y, 0.0], [0.0, y, -0.09]]))
    parts.append(paint(loft_sections(secs), blade_dark))
    parts.append(paint(xform(trimesh.creation.box([0.92, 0.14, 0.18]), pos=(0.0, 2.75, 0.0)), crimson_glow))
    parts.append(paint(xform(trimesh.creation.cylinder(radius=0.07, height=0.68, sections=10), pos=(0.0, 3.12, 0.0)), blade_dark))
    # 2 Tilted Orbiting Crimson Blood-Intent Halo Rings + 4 Smaller Orbiting Flying Sword Shards!
    r1 = trimesh.creation.torus(major_radius=0.95, minor_radius=0.045, major_sections=28, minor_sections=8)
    r2 = trimesh.creation.torus(major_radius=1.22, minor_radius=0.035, major_sections=28, minor_sections=8)
    parts.append(paint(xform(r1, pos=(0.0, 1.65, 0.0), rot_xyz=(58.0, 20.0, 0.0)), crimson_glow))
    parts.append(paint(xform(r2, pos=(0.0, 1.65, 0.0), rot_xyz=(-48.0, -30.0, 0.0)), silver_glow))
    for i in range(4):
        a = i * math.pi / 2.0
        sh = lathe_profile([(0.01, 0.0), (0.09, 0.45), (0.04, 1.10), (0.01, 1.30)], segments=6)
        parts.append(paint(xform(sh, pos=(0.88 * math.cos(a), 1.05, 0.88 * math.sin(a)), rot_xyz=(12.0, math.degrees(a), 0.0)), crimson_glow))
    save_scene(parts, "enemy_blood_sword_spirit.glb")


def forge_enemy_void_star_wyrm() -> None:
    """Hu Khong Tinh Mang (Cosmic Serpent Leviathan soaring freely across Outer Space!)."""
    scale_obs = make_pbr((0.12, 0.12, 0.24, 1.0), metallic=0.58, roughness=0.34)
    fin_cyan = make_pbr((0.35, 0.88, 1.0, 1.0), roughness=0.16, emissive=(0.35, 0.88, 1.0))
    core_viol = make_pbr((0.76, 0.34, 1.0, 1.0), roughness=0.16, emissive=(0.76, 0.30, 1.0))
    parts = []
    # Undulating S-curve cosmic dragon-serpent body (length ~4.2m)
    ts = np.linspace(0.0, 1.0, 22)
    spts = np.array([[0.55 * math.sin(t * math.pi * 2.2), 0.95 + 0.32 * math.cos(t * math.pi * 2.0), (0.5 - t) * 4.2] for t in ts])
    srads = np.array([0.42 * math.sin(t * math.pi) ** 0.55 + 0.08 for t in ts])
    parts.append(paint(sweep_tube(spts, srads, radial_segs=14), scale_obs))
    # Armored twin crescent horns + glowing astral dorsal wing-fins along torso!
    for sx in (-1.0, 1.0):
        hpts = np.array([[sx * 0.16, 1.25, 1.85], [sx * 0.48, 1.55, 1.45], [sx * 0.68, 1.88, 0.95]])
        parts.append(paint(sweep_tube(hpts, np.array([0.10, 0.07, 0.02]), radial_segs=8), core_viol))
        # Sweeping cosmic energy side-wings
        wpts = np.array([[sx * 0.28, 1.05, 0.95], [sx * 1.45, 1.28, 0.25], [sx * 2.15, 0.95, -0.85]])
        parts.append(paint(sweep_tube(wpts, np.array([0.16, 0.12, 0.03]), radial_segs=8, sx=1.8, sy=0.35), fin_cyan))
    # Glowing star-core pearls orbiting the spine
    for i in range(6):
        idx = 3 + i * 3
        p = spts[idx]
        parts.append(paint(xform(trimesh.creation.icosphere(subdivisions=1, radius=0.16), pos=(p[0], p[1] + 0.42, p[2])), core_viol if i % 2 == 0 else fin_cyan))
    save_scene(parts, "enemy_void_star_wyrm.glb")


def forge_enemy_ancient_god_colossus() -> None:
    """Co Than Tan Anh / Vuc Ngoai Tinh Hoang Boss (Towering Ancient God Silhouette w/ 6 Star Orbs!)."""
    armor = make_pbr((0.18, 0.16, 0.26, 1.0), metallic=0.72, roughness=0.34)
    gold = make_pbr((0.94, 0.76, 0.30, 1.0), metallic=0.88, roughness=0.22, emissive=(0.32, 0.22, 0.05))
    star_core = make_pbr((0.52, 0.86, 1.0, 1.0), roughness=0.12, emissive=(0.55, 0.88, 1.0))
    parts = []
    # Towering sculpted armored bust & broad pauldrons floating above an astral mist base
    torso = lathe_profile([(0.32, 0.55), (0.62, 1.45), (0.86, 2.35), (0.58, 2.75), (0.28, 2.95)], segments=16)
    parts.append(paint(torso, armor))
    head = lathe_profile([(0.24, 3.00), (0.36, 3.25), (0.34, 3.65), (0.14, 3.85)], segments=16)
    parts.append(paint(head, armor))
    # Ancient God Golden Crown & Broad Armored Shoulder Pauldrons
    crown = trimesh.creation.torus(major_radius=0.40, minor_radius=0.07, major_sections=20, minor_sections=8)
    parts.append(paint(xform(crown, pos=(0.0, 3.62, 0.0), rot_xyz=(90.0, 0.0, 0.0)), gold))
    for sx in (-1.0, 1.0):
        pauldron = trimesh.creation.icosphere(subdivisions=2, radius=0.58)
        parts.append(paint(xform(pauldron, pos=(sx * 1.05, 2.48, 0.0), scale=(1.15, 0.78, 0.92)), gold))
        arm = sweep_tube(np.array([[sx * 1.15, 2.35, 0.0], [sx * 1.48, 1.55, 0.25], [sx * 1.28, 0.95, 0.65]]), np.array([0.24, 0.20, 0.16]), radial_segs=10)
        parts.append(paint(arm, armor))
    # Monumental Ancient God Golden Halo + 6 Rotating Divine Star-Orbs behind shoulders!
    halo = trimesh.creation.torus(major_radius=2.15, minor_radius=0.09, major_sections=36, minor_sections=10)
    parts.append(paint(xform(halo, pos=(0.0, 2.55, -0.65)), gold))
    for i in range(6):
        a = math.radians(-30.0 + i * 48.0)
        ox = 2.15 * math.cos(a)
        oy = 2.55 + 2.15 * math.sin(a)
        parts.append(paint(xform(trimesh.creation.icosphere(subdivisions=2, radius=0.26), pos=(ox, oy, -0.65)), star_core))
    # Glowing Divine Chest Star Core
    parts.append(paint(xform(trimesh.creation.icosphere(subdivisions=2, radius=0.34), pos=(0.0, 2.18, 0.62)), star_core))
    save_scene(parts, "enemy_ancient_god_colossus.glb")


def main() -> None:
    print("=== Forging HH3D World Overhaul Pack (Foliage V2, Signature Props & 4 Zone Enemies) ===")
    forge_peach_tree_v2()
    forge_cliff_pine_v2()
    forge_iron_chain_segment()
    forge_sect_banner_pole()
    forge_lantern_arch_string()
    forge_wooden_sampan_boat()
    forge_incense_brazier()
    forge_jade_balustrade_rail()
    forge_cosmic_palace_ruin()
    forge_shattered_planet_ring()
    forge_spirit_vein_shrine()
    forge_enemy_bamboo_wolf()
    forge_enemy_blood_sword_spirit()
    forge_enemy_void_star_wyrm()
    forge_enemy_ancient_god_colossus()
    print("=== Done! All 17 overhaul GLB files written to", OUT_ROOT, "===")


if __name__ == "__main__":
    main()
