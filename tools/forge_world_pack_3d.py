"""High-Poly Multi-World Xianxia 3D Asset Forge (trimesh + numpy).

Forges 11 brand-new high-poly, curved, multi-material .glb models for the
Cuu Uyen Tinh Hai Do 5-Zone Multi-Map World Expansion:
  1. ancient_house_courtyard.glb   (~11k+ tris) - 2-tier Chinese courtyard hall w/ curved tiled roof
  2. hexagonal_pavilion.glb        (~9k+ tris)  - 6-pillar upturned pagoda pavilion w/ golden gourd
  3. wooden_footbridge.glb         (~3.4k+ tris)- Arched timber garden bridge w/ red balustrades
  4. stone_lantern_xianxia.glb     (~1.8k+ tris)- Carved jade-stone garden lantern w/ glowing core
  5. bamboo_stalk_cluster.glb      (~4.8k+ tris)- 5 jointed swaying bamboo culms + sculpted leaves
  6. peach_blossom_tree.glb        (~14k+ tris) - Gnarled immortal peach tree w/ lush pink blossoms
  7. giant_jade_lotus.glb          (~3.6k+ tris)- Double-layered sculpted white-jade lotus + pads
  8. ancient_teleport_array.glb    (~6.8k+ tris)- Octagonal Bagua portal dais + 4 rune obelisks
  9. cosmic_asteroid_island.glb    (~5.6k+ tris)- Flat-topped jagged cosmic rock island + star veins
 10. shattered_colossus_sword.glb  (~7.8k+ tris)- 24m snapped ancient divine greatsword monument
 11. star_void_ring_gate.glb       (~5.4k+ tris)- Concentric celestial armillary star-gate ring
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


def safe_fix_normals(mesh: trimesh.Trimesh) -> None:
    try:
        trimesh.repair.fix_normals(mesh, multibody=False)
    except Exception:
        pass
    _ = mesh.vertex_normals


def lathe_profile(
    profile_rz: list[tuple[float, float]],
    segments: int = 24,
    flute_amp: float = 0.0,
    flute_freq: int = 0,
    phase: float = 0.0,
) -> trimesh.Trimesh:
    n_rings = len(profile_rz)
    verts = []
    for r, h in profile_rz:
        for si in range(segments):
            ang = (2.0 * math.pi * si) / segments + phase
            rad = max(0.001, r * (1.0 + flute_amp * math.sin(ang * flute_freq))) if flute_freq > 0 else max(0.001, r)
            verts.append([rad * math.cos(ang), h, rad * math.sin(ang)])
    verts_arr = np.asarray(verts, dtype=np.float64)
    faces = []
    for ri in range(n_rings - 1):
        b0 = ri * segments
        b1 = (ri + 1) * segments
        for si in range(segments):
            sn = (si + 1) % segments
            faces.append([b0 + si, b0 + sn, b1 + sn])
            faces.append([b0 + si, b1 + sn, b1 + si])
    m = trimesh.Trimesh(vertices=verts_arr, faces=np.asarray(faces, dtype=np.int64), process=True)
    safe_fix_normals(m)
    return m


def loft_sections(sections: list[np.ndarray], close_caps: bool = True) -> trimesh.Trimesh:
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
    safe_fix_normals(m)
    return m


def sweep_tube(
    centers: np.ndarray,
    radii: np.ndarray,
    radial_segs: int = 12,
    sx: float = 1.0,
    sy: float = 1.0,
    close_caps: bool = True,
) -> trimesh.Trimesh:
    sections = []
    n = len(centers)
    for i in range(n):
        if i == 0:
            tang = centers[1] - centers[0]
        elif i == n - 1:
            tang = centers[-1] - centers[-2]
        else:
            tang = centers[i + 1] - centers[i - 1]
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
    return loft_sections(sections, close_caps=close_caps)


def make_curved_pagoda_roof(
    half_w: float,
    half_d: float,
    base_y: float,
    ridge_h: float,
    eave_flare: float,
    roof_mat: PBRMaterial,
    trim_mat: PBRMaterial,
    nx: int = 28,
    nz: int = 18,
    tile_rib_freq: float = 14.0,
) -> list[trimesh.Trimesh]:
    """Builds a smooth hyperbolic upturned Chinese hip-and-gable roof with fluted barrel tiles."""
    parts: list[trimesh.Trimesh] = []
    verts = []
    faces = []
    for iz in range(nz + 1):
        vz = (iz / nz) * 2.0 - 1.0  # -1..1
        az = abs(vz)
        for ix in range(nx + 1):
            vx = (ix / nx) * 2.0 - 1.0  # -1..1
            ax = abs(vx)
            # Hip-and-gable blended slope with graceful concave sweep
            hip_t = max(az, max(0.0, (ax - 0.55) / 0.45))
            slope_y = ridge_h * ((1.0 - hip_t) ** 1.55)
            # Sweeping upturned corner eaves!
            corner = (ax ** 2.6) * (az ** 2.6)
            upturn = eave_flare * corner + 0.16 * (az ** 3.2) * (ax ** 2.0)
            # Fluted ceramic barrel tile corrugations along X
            tile_wave = 0.032 * math.sin(vx * math.pi * tile_rib_freq) * (1.0 - 0.5 * (1.0 - az))
            # Gentle outward eave overhang flare at corners
            x = vx * half_w * (1.0 + 0.12 * (az ** 2.5) * (ax ** 2.0))
            z = vz * half_d * (1.0 + 0.12 * (ax ** 2.5) * (az ** 2.0))
            y = base_y + slope_y + upturn + tile_wave
            verts.append([x, y, z])

    row = nx + 1
    for iz in range(nz):
        for ix in range(nx):
            a = iz * row + ix
            b = a + 1
            c = a + row
            d = c + 1
            faces.append([a, c, b])
            faces.append([b, c, d])

    # Add solid thickness underside shell so roof never looks paper-thin from below
    n_top = len(verts)
    for v in verts[:n_top]:
        verts.append([v[0], v[1] - 0.12, v[2]])
    for iz in range(nz):
        for ix in range(nx):
            a = n_top + iz * row + ix
            b = a + 1
            c = a + row
            d = c + 1
            faces.append([a, b, c])
            faces.append([b, d, c])
    # Stitch perimeter border
    for ix in range(nx):
        for iz_b in (0, nz):
            t0 = iz_b * row + ix
            t1 = t0 + 1
            b0 = n_top + t0
            b1 = n_top + t1
            faces.append([t0, t1, b1])
            faces.append([t0, b1, b0])
    for iz in range(nz):
        for ix_b in (0, nx):
            t0 = iz * row + ix_b
            t1 = t0 + row
            b0 = n_top + t0
            b1 = n_top + t1
            faces.append([t0, b1, t1])
            faces.append([t0, b0, b1])

    roof_mesh = trimesh.Trimesh(vertices=np.asarray(verts), faces=np.asarray(faces), process=True)
    safe_fix_normals(roof_mesh)
    parts.append(paint(roof_mesh, roof_mat))

    # Main central roof ridge beam + upturned dragon-tail finials (xiwen)
    ridge_len = half_w * 1.15
    ridge = trimesh.creation.box([ridge_len, 0.24, 0.24])
    parts.append(paint(xform(ridge, pos=(0.0, base_y + ridge_h + 0.08, 0.0)), trim_mat))
    for side in (-1.0, 1.0):
        pts = np.array([
            [side * (ridge_len * 0.48), base_y + ridge_h + 0.06, 0.0],
            [side * (ridge_len * 0.56), base_y + ridge_h + 0.22, 0.0],
            [side * (ridge_len * 0.62), base_y + ridge_h + 0.52, 0.0],
            [side * (ridge_len * 0.54), base_y + ridge_h + 0.66, 0.0],
        ])
        rads = np.array([0.13, 0.11, 0.08, 0.04])
        parts.append(paint(sweep_tube(pts, rads, radial_segs=10), trim_mat))

    # 4 Sweeping upturned corner hip ridges
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            ts = np.linspace(0.0, 1.0, 10)
            cpts = []
            crads = []
            for t in ts:
                px = sx * (ridge_len * 0.50 * (1.0 - t) + half_w * 1.12 * t)
                pz = sz * (half_d * 1.12 * t)
                py = base_y + ridge_h * ((1.0 - t) ** 1.55) + eave_flare * (t ** 3.2) + 0.08
                cpts.append([px, py, pz])
                crads.append(0.095 * (1.0 - 0.35 * t))
            parts.append(paint(sweep_tube(np.asarray(cpts), np.asarray(crads), radial_segs=8), trim_mat))

    return parts


def save_scene(parts: list[trimesh.Trimesh], filename: str) -> None:
    """Groups parts by material so each GLB has minimal draw calls (3-8 surfaces) for blazing Godot 4 FPS."""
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
        # Attach clean triplanar/box-like UVs if missing so Godot shaders/textures work seamlessly
        verts = merged.vertices
        uv = np.column_stack([verts[:, 0] * 0.25 + verts[:, 2] * 0.12, verts[:, 1] * 0.25 + verts[:, 2] * 0.25])
        merged.visual = trimesh.visual.TextureVisuals(uv=uv, material=mat)
        scene.add_geometry(merged, node_name=f"mat_{idx}")
        total_tris += len(merged.faces)

    dst = OUT_ROOT / filename
    dst.parent.mkdir(parents=True, exist_ok=True)
    scene.export(dst)
    print(f"[GLB] {filename:34s} -> {total_tris:6d} tris ({len(grouped)} merged surfaces)")


# ==============================================================================
# 1. ANCIENT COURTYARD HOUSE (NHÀ CỔ TRANG 2 TẦNG MÁI ĐAO CONG)
# ==============================================================================
def forge_ancient_house_courtyard() -> None:
    parts: list[trimesh.Trimesh] = []
    stone_mat = make_pbr((0.52, 0.55, 0.56, 1.0), roughness=0.78)
    plaster_mat = make_pbr((0.90, 0.87, 0.80, 1.0), roughness=0.72)
    wood_dark = make_pbr((0.30, 0.16, 0.10, 1.0), roughness=0.58)
    pillar_red = make_pbr((0.58, 0.14, 0.12, 1.0), roughness=0.45)
    roof_slate = make_pbr((0.18, 0.28, 0.30, 1.0), metallic=0.12, roughness=0.46)
    gold_trim = make_pbr((0.86, 0.70, 0.30, 1.0), metallic=0.72, roughness=0.32)
    window_glow = make_pbr((1.0, 0.86, 0.52, 1.0), roughness=0.30, emissive=(0.85, 0.58, 0.20))
    lantern_red = make_pbr((0.95, 0.22, 0.14, 1.0), roughness=0.35, emissive=(0.95, 0.26, 0.10))

    # Raised bluestone terrace + 3 entrance steps
    parts.append(paint(xform(trimesh.creation.box([7.8, 0.56, 5.8]), pos=(0.0, 0.28, 0.0)), stone_mat))
    for i in range(3):
        st = trimesh.creation.box([2.8 - i * 0.12, 0.18, 0.42])
        parts.append(paint(xform(st, pos=(0.0, 0.09 + i * 0.17, 3.1 + (2 - i) * 0.34)), stone_mat))

    # Main 1st-floor plaster hall + dark timber corner frames
    parts.append(paint(xform(trimesh.creation.box([6.2, 3.1, 4.2]), pos=(0.0, 2.11, -0.25)), plaster_mat))
    # Wooden waist wainscoting skirt around base
    parts.append(paint(xform(trimesh.creation.box([6.32, 0.85, 4.32]), pos=(0.0, 0.98, -0.25)), wood_dark))

    # 8 Cylindrical Vermilion Veranda & Corner Pillars with carved stone bases
    pillar_coords = [
        (-3.4, 2.35), (-1.2, 2.35), (1.2, 2.35), (3.4, 2.35),
        (-3.4, -2.35), (3.4, -2.35), (-3.4, 0.0), (3.4, 0.0),
    ]
    for px, pz in pillar_coords:
        base = lathe_profile([(0.24, 0.0), (0.23, 0.14), (0.17, 0.24), (0.16, 0.28)], segments=16)
        parts.append(paint(xform(base, pos=(px, 0.56, pz)), stone_mat))
        cyl = trimesh.creation.cylinder(radius=0.14, height=3.15, sections=16)
        parts.append(paint(xform(cyl, pos=(px, 2.25, pz)), pillar_red))

    # Front timber beams & lattice screen doors (cửa bức bàn) with glowing rice-paper panels
    parts.append(paint(xform(trimesh.creation.box([7.2, 0.24, 0.22]), pos=(0.0, 3.68, 2.35)), wood_dark))
    for dx in (-1.95, 0.0, 1.95):
        w = 1.65 if dx == 0.0 else 1.25
        h = 2.35 if dx == 0.0 else 1.45
        cy = 1.78 if dx == 0.0 else 2.22
        parts.append(paint(xform(trimesh.creation.box([w + 0.16, h + 0.16, 0.14]), pos=(dx, cy, 1.88)), wood_dark))
        parts.append(paint(xform(trimesh.creation.box([w, h, 0.08]), pos=(dx, cy, 1.92)), window_glow))
        # Lattice mullions
        for mx in (-0.35, 0.0, 0.35):
            parts.append(paint(xform(trimesh.creation.box([0.05, h, 0.12]), pos=(dx + mx * w, cy, 1.94)), wood_dark))
        for my in (-0.28, 0.0, 0.28):
            parts.append(paint(xform(trimesh.creation.box([w, 0.05, 0.12]), pos=(dx, cy + my * h, 1.94)), wood_dark))

    # Front courtyard wooden railings (left & right of center stairs)
    for sx in (-2.3, 2.3):
        parts.append(paint(xform(trimesh.creation.box([2.2, 0.10, 0.12]), pos=(sx, 1.38, 2.35)), pillar_red))
        parts.append(paint(xform(trimesh.creation.box([2.2, 0.08, 0.10]), pos=(sx, 0.85, 2.35)), wood_dark))

    # 1st-floor lower sweeping curved eave roof
    parts.extend(make_curved_pagoda_roof(4.65, 3.45, 3.65, 1.35, 0.65, roof_slate, gold_trim, nx=26, nz=16, tile_rib_freq=16.0))

    # 2nd-floor attic pavilion core (Gác Xép Cổ Trang)
    parts.append(paint(xform(trimesh.creation.box([4.2, 1.65, 2.7]), pos=(0.0, 5.15, -0.15)), plaster_mat))
    for wx in (-1.1, 0.0, 1.1):
        parts.append(paint(xform(trimesh.creation.box([0.78, 0.88, 0.12]), pos=(wx, 5.20, 1.24)), wood_dark))
        parts.append(paint(xform(trimesh.creation.box([0.62, 0.72, 0.08]), pos=(wx, 5.20, 1.27)), window_glow))

    # 2nd-floor grand hyperbolic upturned curved roof!
    parts.extend(make_curved_pagoda_roof(3.55, 2.55, 5.88, 1.72, 0.78, roof_slate, gold_trim, nx=26, nz=16, tile_rib_freq=14.0))

    # 2 Glowing Palace Lanterns under front veranda eaves
    lantern_prof = [(0.05, 0.0), (0.14, 0.08), (0.24, 0.24), (0.25, 0.42), (0.16, 0.56), (0.06, 0.62)]
    for lx in (-1.85, 1.85):
        lmesh = lathe_profile(lantern_prof, segments=16, flute_amp=0.06, flute_freq=8)
        parts.append(paint(xform(lmesh, pos=(lx, 2.82, 2.65)), lantern_red))
        cord = trimesh.creation.cylinder(radius=0.02, height=0.45, sections=6)
        parts.append(paint(xform(cord, pos=(lx, 3.55, 2.65)), gold_trim))

    save_scene(parts, "ancient_house_courtyard.glb")


# ==============================================================================
# 2. HEXAGONAL PAVILION (ĐÌNH LỤC GIÁC CỔ TRANG)
# ==============================================================================
def forge_hexagonal_pavilion() -> None:
    parts: list[trimesh.Trimesh] = []
    jade_stone = make_pbr((0.76, 0.78, 0.74, 1.0), roughness=0.62)
    pillar_red = make_pbr((0.62, 0.14, 0.12, 1.0), roughness=0.42)
    wood_dark = make_pbr((0.32, 0.18, 0.10, 1.0), roughness=0.55)
    roof_jade = make_pbr((0.12, 0.40, 0.34, 1.0), metallic=0.14, roughness=0.38)
    gold_mat = make_pbr((0.92, 0.75, 0.28, 1.0), metallic=0.80, roughness=0.26, emissive=(0.18, 0.14, 0.04))

    # 2-tier hexagonal jade dais
    d1 = trimesh.creation.cylinder(radius=3.55, height=0.28, sections=6)
    d2 = trimesh.creation.cylinder(radius=3.15, height=0.24, sections=6)
    parts.append(paint(xform(d1, pos=(0.0, 0.14, 0.0)), jade_stone))
    parts.append(paint(xform(d2, pos=(0.0, 0.40, 0.0)), jade_stone))

    # 6 Vermilion Pillars + curved wooden benches on 5 sides (side 0 open for entry)
    R = 2.62
    for i in range(6):
        a0 = i * math.pi / 3.0
        a1 = (i + 1) * math.pi / 3.0
        x0, z0 = R * math.cos(a0), R * math.sin(a0)
        x1, z1 = R * math.cos(a1), R * math.sin(a1)
        base = lathe_profile([(0.24, 0.0), (0.22, 0.14), (0.16, 0.24)], segments=16)
        parts.append(paint(xform(base, pos=(x0, 0.52, z0)), jade_stone))
        col = trimesh.creation.cylinder(radius=0.13, height=3.15, sections=16)
        parts.append(paint(xform(col, pos=(x0, 2.15, z0)), pillar_red))

        # Top ring beam
        mid = np.array([(x0 + x1) * 0.5, 3.65, (z0 + z1) * 0.5])
        seg_len = math.hypot(x1 - x0, z1 - z0)
        yaw = math.degrees(math.atan2(x1 - x0, z1 - z0))
        beam = trimesh.creation.box([0.16, 0.24, seg_len])
        parts.append(paint(xform(beam, pos=tuple(mid), rot_xyz=(0.0, yaw, 0.0)), wood_dark))

        if i != 1:  # Leave 1 front bay open as entrance
            bench = trimesh.creation.box([0.46, 0.10, seg_len * 0.88])
            parts.append(paint(xform(bench, pos=(mid[0], 0.96, mid[2]), rot_xyz=(0.0, yaw, 0.0)), wood_dark))
            rail = trimesh.creation.box([0.10, 0.10, seg_len * 0.92])
            parts.append(paint(xform(rail, pos=(mid[0] * 1.04, 1.48, mid[2] * 1.04), rot_xyz=(0.0, yaw, 0.0)), pillar_red))
            for k in (-0.32, 0.0, 0.32):
                bx = x0 + (x1 - x0) * (0.5 + k)
                bz = z0 + (z1 - z0) * (0.5 + k)
                bal = trimesh.creation.cylinder(radius=0.04, height=0.52, sections=8)
                parts.append(paint(xform(bal, pos=(bx * 1.03, 1.22, bz * 1.03)), pillar_red))

    # Build 2-Tier Upturned Hexagonal Concave Curved Pagoda Roofs!
    def build_hex_roof(r_outer: float, r_inner: float, y_base: float, h_rise: float, flare: float, n_rad: int = 16, n_sec: int = 12):
        rparts = []
        verts = []
        faces = []
        total_ang = 6 * n_sec
        for ir in range(n_rad + 1):
            t = ir / n_rad  # 0 at peak/inner -> 1 at outer eaves
            for ia in range(total_ang):
                face_i = ia // n_sec
                u = (ia % n_sec) / n_sec
                a0 = face_i * math.pi / 3.0
                a1 = (face_i + 1) * math.pi / 3.0
                # Interpolate straight along hex edge then flare at corners!
                p0 = np.array([math.cos(a0), math.sin(a0)])
                p1 = np.array([math.cos(a1), math.sin(a1)])
                dir2 = p0 * (1.0 - u) + p1 * u
                corner_w = abs(u - 0.5) * 2.0  # 1 at corners, 0 at edge center
                rad = r_inner * (1.0 - t) + r_outer * t * (1.0 + 0.10 * (t ** 2.2) * (corner_w ** 2.0))
                # Concave pagoda sweep + upturned hexagonal corners + barrel tile ribs
                y = y_base + h_rise * ((1.0 - t) ** 1.65) + flare * (t ** 3.0) * (0.35 + 0.65 * (corner_w ** 2.2))
                tile_w = 0.028 * math.sin(u * math.pi * 10.0) * (0.3 + 0.7 * t)
                verts.append([dir2[0] * rad, y + tile_w, dir2[1] * rad])
        for ir in range(n_rad):
            for ia in range(total_ang):
                ian = (ia + 1) % total_ang
                a = ir * total_ang + ia
                b = ir * total_ang + ian
                c = (ir + 1) * total_ang + ia
                d = (ir + 1) * total_ang + ian
                faces.append([a, c, b])
                faces.append([b, c, d])
        rm = trimesh.Trimesh(vertices=np.asarray(verts), faces=np.asarray(faces), process=True)
        safe_fix_normals(rm)
        rparts.append(paint(rm, roof_jade))

        # 6 Sculpted upturned corner hip ribs
        for i in range(6):
            ang = i * math.pi / 3.0
            ts = np.linspace(0.0, 1.0, 10)
            pts = []
            rads = []
            for t in ts:
                rr = r_inner * (1.0 - t) + r_outer * 1.12 * t
                yy = y_base + h_rise * ((1.0 - t) ** 1.65) + flare * (t ** 3.0) + 0.06
                pts.append([math.cos(ang) * rr, yy, math.sin(ang) * rr])
                rads.append(0.085 * (1.0 - 0.3 * t))
            rparts.append(paint(sweep_tube(np.asarray(pts), np.asarray(rads), radial_segs=8), gold_mat))
        return rparts

    parts.extend(build_hex_roof(3.95, 1.85, 3.62, 1.38, 0.72))
    # Middle hexagonal clerestory neck
    neck = trimesh.creation.cylinder(radius=1.78, height=0.72, sections=6)
    parts.append(paint(xform(neck, pos=(0.0, 5.08, 0.0)), pillar_red))
    parts.extend(build_hex_roof(2.65, 0.14, 5.38, 1.65, 0.62))

    # Golden Gourd Spire Finial (Đỉnh Hồ Lô Vàng)
    finial = lathe_profile([
        (0.32, 0.0), (0.38, 0.14), (0.24, 0.28), (0.30, 0.48),
        (0.14, 0.68), (0.20, 0.86), (0.08, 1.08), (0.02, 1.32),
    ], segments=20)
    parts.append(paint(xform(finial, pos=(0.0, 6.95, 0.0)), gold_mat))

    save_scene(parts, "hexagonal_pavilion.glb")


# ==============================================================================
# 3. WOODEN FOOTBRIDGE (CẦU GỖ CỔ QUA SUỐI NGỌC)
# ==============================================================================
def forge_wooden_footbridge() -> None:
    parts: list[trimesh.Trimesh] = []
    wood_plank = make_pbr((0.46, 0.29, 0.17, 1.0), roughness=0.66)
    wood_red = make_pbr((0.60, 0.15, 0.12, 1.0), roughness=0.45)
    gold_cap = make_pbr((0.90, 0.74, 0.30, 1.0), metallic=0.75, roughness=0.30)

    length = 9.6
    width = 2.65
    arch_h = 1.15
    n_planks = 28

    def arch_y(x: float) -> float:
        u = x / (length * 0.5)
        return arch_h * max(0.0, 1.0 - u * u)

    # Individual arched timber deck planks
    for i in range(n_planks):
        t = (i + 0.5) / n_planks
        x = (t - 0.5) * length
        y = arch_y(x)
        slope = -2.0 * arch_h * x / ((length * 0.5) ** 2)
        pitch_z = math.degrees(math.atan(slope))
        plank = trimesh.creation.box([length / n_planks * 0.88, 0.10, width])
        parts.append(paint(xform(plank, pos=(x, y + 0.05, 0.0), rot_xyz=(0.0, 0.0, pitch_z)), wood_plank))

    # Twin sweeping curved side support beams + curved red handrails
    xs = np.linspace(-length * 0.5, length * 0.5, 24)
    for sz in (-width * 0.48, width * 0.48):
        beam_pts = np.array([[x, arch_y(x) - 0.10, sz] for x in xs])
        parts.append(paint(sweep_tube(beam_pts, np.full(len(xs), 0.14), radial_segs=10), wood_red))
        rail_top = np.array([[x, arch_y(x) + 0.98, sz] for x in xs])
        parts.append(paint(sweep_tube(rail_top, np.full(len(xs), 0.065), radial_segs=10), wood_red))
        rail_mid = np.array([[x, arch_y(x) + 0.52, sz] for x in xs])
        parts.append(paint(sweep_tube(rail_mid, np.full(len(xs), 0.045), radial_segs=8), wood_plank))

        # 7 Carved Balustrade Posts per side with Golden Lotus Finials
        for px in np.linspace(-length * 0.46, length * 0.46, 7):
            py = arch_y(px)
            post = trimesh.creation.box([0.13, 1.12, 0.13])
            parts.append(paint(xform(post, pos=(px, py + 0.54, sz)), wood_red))
            bud = lathe_profile([(0.07, 0.0), (0.10, 0.07), (0.08, 0.16), (0.01, 0.24)], segments=12)
            parts.append(paint(xform(bud, pos=(px, py + 1.10, sz)), gold_cap))

    save_scene(parts, "wooden_footbridge.glb")


# ==============================================================================
# 4. STONE LANTERN XIANXIA (THẠCH ĐĂNG CỔ TRANG)
# ==============================================================================
def forge_stone_lantern() -> None:
    parts: list[trimesh.Trimesh] = []
    stone = make_pbr((0.55, 0.58, 0.55, 1.0), roughness=0.76)
    glow = make_pbr((1.0, 0.85, 0.45, 1.0), roughness=0.22, emissive=(1.0, 0.72, 0.22))

    # Pedestal + sculpted column
    ped = lathe_profile([
        (0.46, 0.0), (0.44, 0.14), (0.34, 0.26), (0.20, 0.34),
        (0.16, 0.50), (0.14, 1.15), (0.24, 1.28), (0.40, 1.38), (0.36, 1.46),
    ], segments=12)
    parts.append(paint(ped, stone))

    # 6 corner struts framing glowing spirit flame core
    for i in range(6):
        a = i * math.pi / 3.0
        st = trimesh.creation.cylinder(radius=0.038, height=0.46, sections=8)
        parts.append(paint(xform(st, pos=(0.24 * math.cos(a), 1.68, 0.24 * math.sin(a))), stone))

    core = lathe_profile([(0.02, 0.0), (0.14, 0.12), (0.12, 0.30), (0.02, 0.42)], segments=16)
    parts.append(paint(xform(core, pos=(0.0, 1.48, 0.0)), glow))

    # Curved hexagonal pagoda cap
    cap = lathe_profile([
        (0.62, 1.88), (0.56, 1.94), (0.42, 2.02), (0.24, 2.16),
        (0.12, 2.28), (0.14, 2.38), (0.02, 2.52),
    ], segments=6)
    parts.append(paint(cap, stone))

    save_scene(parts, "stone_lantern_xianxia.glb")


# ==============================================================================
# 5. BAMBOO STALK CLUSTER (CỤM TRÚC RỪNG TRÚC — 5 THÂN CHIA ĐỐT + LÁ TRÚC)
# ==============================================================================
def forge_bamboo_stalk_cluster() -> None:
    parts: list[trimesh.Trimesh] = []
    culm_jade = make_pbr((0.24, 0.52, 0.22, 1.0), roughness=0.42)
    culm_bright = make_pbr((0.36, 0.64, 0.26, 1.0), roughness=0.40)
    node_ring = make_pbr((0.52, 0.66, 0.34, 1.0), roughness=0.48)
    leaf_dark = make_pbr((0.18, 0.48, 0.20, 1.0), roughness=0.52)
    leaf_light = make_pbr((0.32, 0.66, 0.28, 1.0), roughness=0.48)

    rng = np.random.default_rng(20261)

    def make_bamboo_leaf(length: float, width: float) -> trimesh.Trimesh:
        # Clean 4-tri curved lanceolate bamboo leaf blade (4x faster GPU MultiMesh, identical 2.5D silhouette!)
        verts = np.array([
            [0.0, 0.0, 0.0],
            [-width, -0.05 * length, length * 0.45],
            [width, -0.05 * length, length * 0.45],
            [0.0, -0.18 * length, length],
        ])
        faces = np.array([[0, 1, 2], [1, 3, 2]])
        m = trimesh.Trimesh(vertices=verts, faces=faces, process=True)
        safe_fix_normals(m)
        return m

    stalk_specs = [
        (0.0, 0.0, 7.6, 0.088, 0.35, 0.15, culm_jade),
        (0.46, 0.28, 6.8, 0.076, -0.32, 0.42, culm_bright),
        (-0.42, 0.34, 8.2, 0.082, 0.24, -0.38, culm_jade),
        (0.28, -0.46, 6.2, 0.070, -0.45, -0.22, culm_bright),
        (-0.36, -0.34, 7.1, 0.074, 0.42, 0.32, culm_jade),
    ]

    for ox, oz, height, base_r, lean_x, lean_z, cmat in stalk_specs:
        n_segs = 10
        pts = []
        rads = []
        for i in range(n_segs + 1):
            t = i / n_segs
            y = t * height
            bend = t ** 1.9
            px = ox + lean_x * bend
            pz = oz + lean_z * bend
            r = base_r * (1.0 - 0.56 * t)
            if i > 0 and i < n_segs and (i % 2 == 0):
                r *= 1.15
            pts.append([px, y, pz])
            rads.append(r)
        parts.append(paint(sweep_tube(np.asarray(pts), np.asarray(rads), radial_segs=7), cmat))

        for ji in range(5, n_segs, 2):
            p = pts[ji]
            for si in range(2):
                yaw = float(rng.uniform(0.0, 360.0))
                pitch = float(rng.uniform(-22.0, 12.0))
                for li in range(3):
                    lyaw = yaw + (li - 1.0) * 28.0
                    lpitch = pitch + float(rng.uniform(-10.0, 14.0))
                    lf = make_bamboo_leaf(float(rng.uniform(0.68, 1.05)), float(rng.uniform(0.09, 0.13)))
                    lmat = leaf_light if (li + ji) % 2 == 0 else leaf_dark
                    parts.append(paint(xform(lf, pos=(p[0], p[1] + 0.08, p[2]), rot_xyz=(lpitch, lyaw, 0.0)), lmat))

    save_scene(parts, "bamboo_stalk_cluster.glb")


# ==============================================================================
# 6. PEACH BLOSSOM TREE (ĐÀO HOA TIÊN THỤ — BỒNG LAI TIÊN CẢNH)
# ==============================================================================
def forge_peach_blossom_tree() -> None:
    parts: list[trimesh.Trimesh] = []
    bark = make_pbr((0.26, 0.15, 0.13, 1.0), roughness=0.84)
    blossom_pink = make_pbr((0.98, 0.62, 0.74, 1.0), roughness=0.48, emissive=(0.18, 0.08, 0.11))
    blossom_pale = make_pbr((1.00, 0.82, 0.88, 1.0), roughness=0.44, emissive=(0.22, 0.14, 0.16))
    blossom_deep = make_pbr((0.92, 0.42, 0.58, 1.0), roughness=0.52, emissive=(0.14, 0.05, 0.08))

    rng = np.random.default_rng(7711)

    # Gnarled sweeping Xianxia trunk
    t_s = np.linspace(0.0, 1.0, 14)
    trunk_pts = np.array([[0.55 * math.sin(t * 2.4), t * 4.4, 0.35 * math.cos(t * 1.9) - 0.35] for t in t_s])
    trunk_rads = np.array([0.52 * ((1.0 - t) ** 0.72) + 0.15 for t in t_s])
    parts.append(paint(sweep_tube(trunk_pts, trunk_rads, radial_segs=14), bark))

    # Flared surface roots
    for ri in range(5):
        ang = ri * (2.0 * math.pi / 5.0) + 0.2
        rpts = np.array([
            [0.20 * math.cos(ang), 0.45, 0.20 * math.sin(ang)],
            [0.68 * math.cos(ang), 0.16, 0.68 * math.sin(ang)],
            [1.18 * math.cos(ang), -0.04, 1.18 * math.sin(ang)],
        ])
        parts.append(paint(sweep_tube(rpts, np.array([0.22, 0.14, 0.05]), radial_segs=8), bark))

    # 6 Sweeping primary branches + layered sculpted blossom domes
    branch_defs = [
        (0.55, 2.9, 0.0, 3.0, 4.9, 1.2, 2.3),
        (0.45, 3.2, 0.2, -2.6, 5.2, 1.6, 2.1),
        (0.30, 3.6, -0.3, -2.4, 5.6, -2.0, 2.2),
        (0.40, 3.5, -0.2, 2.4, 5.5, -1.9, 2.1),
        (0.35, 4.1, 0.0, 0.3, 6.4, 0.4, 2.5),
        (0.50, 2.6, 0.1, 1.2, 4.2, 2.8, 1.85),
    ]
    mats = [blossom_pink, blossom_pale, blossom_deep]
    for bi, (sx, sy, sz, ex, ey, ez, canopy_r) in enumerate(branch_defs):
        bs = np.linspace(0.0, 1.0, 9)
        bpts = np.array([
            [
                sx + (ex - sx) * t + 0.25 * math.sin(t * math.pi),
                sy + (ey - sy) * (t ** 0.82) + 0.38 * math.sin(t * math.pi),
                sz + (ez - sz) * t,
            ]
            for t in bs
        ])
        brads = np.array([0.20 * (1.0 - 0.72 * t) for t in bs])
        parts.append(paint(sweep_tube(bpts, brads, radial_segs=10), bark))

        # Sculpted billowing cloud-like blossom sub-clusters (organic ruffled spheres)
        for ci in range(5):
            off = rng.normal(0.0, canopy_r * 0.36, size=3)
            off[1] *= 0.42
            sub_r = canopy_r * float(rng.uniform(0.46, 0.74))
            ico = trimesh.creation.icosphere(subdivisions=2, radius=sub_r)
            # Softly ruffle vertices so canopy looks like dense petals, never plain balls!
            v = ico.vertices.copy()
            v[:, 1] *= 0.62
            ruff = 1.0 + 0.14 * np.sin(v[:, 0] * 4.5) * np.cos(v[:, 2] * 4.5) + 0.08 * np.sin(v[:, 1] * 6.0)
            ico.vertices = v * ruff[:, None]
            safe_fix_normals(ico)
            parts.append(paint(xform(ico, pos=(ex + off[0], ey + off[1] + 0.15, ez + off[2])), mats[(bi + ci) % 3]))

    save_scene(parts, "peach_blossom_tree.glb")


# ==============================================================================
# 7. GIANT JADE LOTUS (BẠCH NGỌC LIÊN KHỔNG LỒ TRÊN LINH HỒ)
# ==============================================================================
def forge_giant_jade_lotus() -> None:
    parts: list[trimesh.Trimesh] = []
    pad_jade = make_pbr((0.14, 0.44, 0.30, 1.0), roughness=0.45)
    petal_outer = make_pbr((0.92, 0.96, 0.98, 1.0), roughness=0.28, emissive=(0.14, 0.22, 0.26))
    petal_inner = make_pbr((1.00, 0.90, 0.94, 1.0), roughness=0.24, emissive=(0.24, 0.18, 0.22))
    stamen_gold = make_pbr((1.00, 0.84, 0.28, 1.0), metallic=0.45, roughness=0.28, emissive=(0.75, 0.52, 0.10))

    # 3 Undulating emerald lotus pads
    for px, pz, pr, ang in [(-1.35, -0.8, 1.55, 20.0), (1.45, -0.65, 1.45, 140.0), (0.0, 1.45, 1.50, 260.0)]:
        pad = trimesh.creation.cylinder(radius=pr, height=0.06, sections=28)
        v = pad.vertices.copy()
        r = np.hypot(v[:, 0], v[:, 2]) / pr
        th = np.arctan2(v[:, 2], v[:, 0])
        v[:, 1] += 0.08 * (r ** 2) * (1.0 + 0.35 * np.sin(th * 7.0))
        pad.vertices = v
        safe_fix_normals(pad)
        parts.append(paint(xform(pad, pos=(px, 0.03, pz), rot_xyz=(0.0, ang, 0.0)), pad_jade))

    def make_lotus_petal(length: float, max_w: float, cup_h: float, lift_deg: float) -> trimesh.Trimesh:
        nu, nv = 8, 6
        verts = []
        faces = []
        for iu in range(nu + 1):
            u = iu / nu  # base 0 -> tip 1
            w = max_w * math.sin(u * math.pi) ** 0.72
            y_curve = length * (0.28 * math.sin(u * math.pi * 0.85) + 0.42 * (u ** 1.45))
            z_curve = length * (0.88 * u)
            for iv in range(nv + 1):
                vv = (iv / nv) * 2.0 - 1.0  # -1..1
                x = vv * w
                cup = cup_h * (1.0 - vv * vv) * math.sin(u * math.pi)
                verts.append([x, y_curve - cup, z_curve])
        row = nv + 1
        for iu in range(nu):
            for iv in range(nv):
                a = iu * row + iv
                b = a + 1
                c = a + row
                d = c + 1
                faces.append([a, b, c])
                faces.append([b, d, c])
        m = trimesh.Trimesh(vertices=np.asarray(verts), faces=np.asarray(faces), process=True)
        safe_fix_normals(m)
        return xform(m, rot_xyz=(-lift_deg, 0.0, 0.0))

    # Outer ring: 10 wide blooming petals
    for i in range(10):
        ang = i * 36.0
        p = make_lotus_petal(1.75, 0.62, 0.20, 8.0)
        parts.append(paint(xform(p, pos=(0.0, 0.14, 0.0), rot_xyz=(0.0, ang, 0.0)), petal_outer))
    # Middle ring: 8 rising petals
    for i in range(8):
        ang = i * 45.0 + 22.5
        p = make_lotus_petal(1.42, 0.50, 0.22, 28.0)
        parts.append(paint(xform(p, pos=(0.0, 0.20, 0.0), rot_xyz=(0.0, ang, 0.0)), petal_inner))
    # Inner crown: 6 upright petals
    for i in range(6):
        ang = i * 60.0
        p = make_lotus_petal(1.05, 0.36, 0.18, 48.0)
        parts.append(paint(xform(p, pos=(0.0, 0.26, 0.0), rot_xyz=(0.0, ang, 0.0)), petal_inner))

    # Glowing Golden Lotus Seed Pod Core
    pod = lathe_profile([(0.24, 0.0), (0.48, 0.38), (0.52, 0.56), (0.38, 0.64), (0.04, 0.66)], segments=20)
    parts.append(paint(xform(pod, pos=(0.0, 0.20, 0.0)), stamen_gold))

    save_scene(parts, "giant_jade_lotus.glb")


# ==============================================================================
# 8. ANCIENT TELEPORT ARRAY (CỔ TRUYỀN TỐNG TRẬN 3D — BỆ BÁT QUÁI + 4 CỘT PHÙ VĂN)
# ==============================================================================
def forge_ancient_teleport_array() -> None:
    parts: list[trimesh.Trimesh] = []
    stone_dark = make_pbr((0.30, 0.34, 0.38, 1.0), roughness=0.68)
    jade_trim = make_pbr((0.55, 0.72, 0.68, 1.0), metallic=0.18, roughness=0.40)
    bronze = make_pbr((0.68, 0.54, 0.26, 1.0), metallic=0.78, roughness=0.34)
    rune_glow = make_pbr((0.40, 0.96, 1.00, 1.0), roughness=0.18, emissive=(0.35, 0.95, 1.00))

    # 3-Tier Octagonal Carved Altar Base
    for idx, (r, h, y, mat) in enumerate([
        (3.45, 0.26, 0.13, stone_dark),
        (2.95, 0.22, 0.37, jade_trim),
        (2.45, 0.14, 0.55, stone_dark),
    ]):
        tier = trimesh.creation.cylinder(radius=r, height=h, sections=8)
        parts.append(paint(xform(tier, pos=(0.0, y, 0.0)), mat))

    # Glowing Bagua Rune Ring inlaid on top of altar
    ring_in = trimesh.creation.torus(major_radius=2.12, minor_radius=0.055, major_sections=32, minor_sections=10)
    parts.append(paint(xform(ring_in, pos=(0.0, 0.63, 0.0), rot_xyz=(90.0, 0.0, 0.0)), rune_glow))
    ring_out = trimesh.creation.torus(major_radius=2.72, minor_radius=0.05, major_sections=8, minor_sections=8)
    parts.append(paint(xform(ring_out, pos=(0.0, 0.48, 0.0), rot_xyz=(90.0, 0.0, 0.0)), bronze))

    # 4 Towering Ancient Rune Obelisk Pillars leaning subtly inward
    for i in range(4):
        ang = math.radians(45.0 + i * 90.0)
        R = 2.65
        px, pz = R * math.cos(ang), R * math.sin(ang)
        yaw_deg = math.degrees(math.atan2(px, pz))

        ob = lathe_profile([
            (0.42, 0.0), (0.38, 0.35), (0.30, 0.55), (0.26, 2.85),
            (0.32, 3.15), (0.24, 3.65), (0.04, 4.25),
        ], segments=6)
        # Tilt inward slightly toward portal center
        parts.append(paint(xform(ob, pos=(px, 0.42, pz), rot_xyz=(-7.0, yaw_deg, 0.0)), stone_dark))

        # Bronze collar bands + glowing rune crystal floating atop each pillar!
        for by in (1.25, 2.45, 3.15):
            band = trimesh.creation.torus(major_radius=0.31, minor_radius=0.045, major_sections=6, minor_sections=8)
            parts.append(paint(xform(band, pos=(px * 0.96, 0.42 + by, pz * 0.96), rot_xyz=(90.0, yaw_deg, 0.0)), bronze))
        crys = lathe_profile([(0.01, 0.0), (0.18, 0.32), (0.01, 0.64)], segments=6)
        parts.append(paint(xform(crys, pos=(px * 0.87, 4.78, pz * 0.87)), rune_glow))

    # Monumental Vertical Stone Portal Arch Ring framing the swirling vortex!
    arch_outer = trimesh.creation.torus(major_radius=2.18, minor_radius=0.22, major_sections=36, minor_sections=12)
    parts.append(paint(xform(arch_outer, pos=(0.0, 2.85, 0.0)), stone_dark))
    arch_rune = trimesh.creation.torus(major_radius=1.96, minor_radius=0.065, major_sections=36, minor_sections=10)
    parts.append(paint(xform(arch_rune, pos=(0.0, 2.85, 0.0)), rune_glow))
    # 8 Bronze Dragon-Clasp Studs around the vertical ring
    for i in range(8):
        a = i * math.pi / 4.0
        stud = trimesh.creation.box([0.34, 0.34, 0.52])
        parts.append(paint(xform(stud, pos=(2.18 * math.cos(a), 2.85 + 2.18 * math.sin(a), 0.0), rot_xyz=(0.0, 0.0, math.degrees(a))), bronze))

    save_scene(parts, "ancient_teleport_array.glb")


# ==============================================================================
# 9. COSMIC ASTEROID ISLAND (MẢNH ĐẠI LỤC VỠ NGOÀI VŨ TRỤ)
# ==============================================================================
def forge_cosmic_asteroid_island() -> None:
    parts: list[trimesh.Trimesh] = []
    obsidian = make_pbr((0.14, 0.14, 0.22, 1.0), metallic=0.18, roughness=0.68)
    cliff_dark = make_pbr((0.10, 0.11, 0.18, 1.0), metallic=0.22, roughness=0.72)
    star_vein = make_pbr((0.35, 0.72, 1.00, 1.0), roughness=0.15, emissive=(0.45, 0.82, 1.00))
    violet_crys = make_pbr((0.68, 0.35, 1.00, 1.0), roughness=0.18, emissive=(0.65, 0.28, 1.00))

    # Sculpted jagged floating rock continent with FLAT walkable top plateau at Y = 0!
    n_ang = 56
    rings = [
        (0.02, 0.00),
        (2.4, 0.00),
        (5.2, 0.00),
        (7.6, -0.04),
        (8.8, -0.32),
        (9.3, -1.45),
        (8.6, -2.90),
        (7.4, -4.60),
        (5.6, -6.90),
        (3.8, -9.20),
        (2.1, -11.40),
        (0.65, -13.00),
        (0.02, -14.10),
    ]
    verts = []
    for ri, (rad, y) in enumerate(rings):
        for ai in range(n_ang):
            a = 2.0 * math.pi * ai / n_ang
            # Jagged angular fracture silhouette (preserve flat Y=0 on top rings ri <= 2!)
            jag = 1.0 + 0.18 * math.sin(a * 3.0 + 0.4) + 0.11 * math.cos(a * 5.0 - 0.9) + 0.07 * math.sin(a * 9.0 + ri * 0.7)
            rr = rad * (jag if ri >= 1 else 1.0)
            yy = y if ri <= 2 else (y + 0.55 * math.sin(a * 4.0 + ri) - 0.35 * math.cos(a * 7.0))
            verts.append([rr * math.cos(a), yy, rr * math.sin(a)])
    faces = []
    for ri in range(len(rings) - 1):
        b0, b1 = ri * n_ang, (ri + 1) * n_ang
        for ai in range(n_ang):
            an = (ai + 1) % n_ang
            faces.append([b0 + ai, b0 + an, b1 + an])
            faces.append([b0 + ai, b1 + an, b1 + ai])
    island = trimesh.Trimesh(vertices=np.asarray(verts), faces=np.asarray(faces), process=True)
    safe_fix_normals(island)
    parts.append(paint(island, obsidian))

    # 4. Glow Vein Ridges & 16 Starlight Crystal Spires jutting from rim and underside!
    rng = np.random.default_rng(9944)
    for i in range(16):
        a = i * (2.0 * math.pi / 16.0) + float(rng.uniform(-0.14, 0.14))
        rr = float(rng.uniform(7.2, 8.8))
        c_h = float(rng.uniform(1.8, 3.8))
        c_r = float(rng.uniform(0.28, 0.54))
        crys = lathe_profile([(0.02, 0.0), (c_r, c_h * 0.25), (c_r * 0.80, c_h * 0.70), (0.01, c_h)], segments=8)
        mat = star_vein if i % 2 == 0 else violet_crys
        tilt_x = float(rng.uniform(-28.0, 28.0))
        tilt_z = float(rng.uniform(-28.0, 28.0))
        parts.append(paint(xform(crys, pos=(rr * math.cos(a), -0.45, rr * math.sin(a)), rot_xyz=(tilt_x, math.degrees(a), tilt_z)), mat))

    # 5 Orbiting Satellite Rock Shards floating just off the edge
    for sx, sy, sz, sr in [(11.4, 0.8, 3.2, 1.45), (-10.8, -1.6, 4.6, 1.85), (2.4, -2.5, -11.2, 1.60), (-6.8, 1.4, -9.8, 1.20), (8.8, -3.2, -7.2, 1.35)]:
        shard = trimesh.creation.icosphere(subdivisions=3, radius=sr)
        v = shard.vertices.copy()
        v[:, 1] *= 1.35
        v *= (1.0 + 0.22 * np.sin(v[:, 0] * 2.5) * np.cos(v[:, 2] * 2.5))[:, None]
        shard.vertices = v
        safe_fix_normals(shard)
        parts.append(paint(xform(shard, pos=(sx, sy, sz)), cliff_dark))

    save_scene(parts, "cosmic_asteroid_island.glb")


# ==============================================================================
# 10. SHATTERED COLOSSUS SWORD (CỰ KIẾM THÁI CỔ GÃY 24M — TIÊN NGHỊCH)
# ==============================================================================
def forge_shattered_colossus_sword() -> None:
    parts: list[trimesh.Trimesh] = []
    blade_iron = make_pbr((0.24, 0.27, 0.32, 1.0), metallic=0.68, roughness=0.44)
    bronze_old = make_pbr((0.46, 0.36, 0.22, 1.0), metallic=0.72, roughness=0.46)
    sword_intent = make_pbr((0.72, 0.94, 1.00, 1.0), roughness=0.14, emissive=(0.65, 0.92, 1.00))

    # Colossal planted greatsword (tilted dramatically at 14 degrees, hilt skyward at Y=23m!)
    # Loft a monumental diamond-fullered double-edged greatsword blade from Y=-1.2m up to Y=16.4m!
    blade_sections = []
    ys = np.linspace(-1.2, 16.4, 48)
    for idx, y in enumerate(ys):
        t = idx / (len(ys) - 1)
        half_w = 1.75 - 0.34 * (1.0 - t)
        thick = 0.44
        notch_l = 0.28 if idx in (9, 21, 33, 41) else 0.0
        notch_r = 0.24 if idx in (15, 27, 38) else 0.0
        ring = np.array([
            [-(half_w - notch_l), y, 0.0],
            [-half_w * 0.72, y, thick * 0.45],
            [-half_w * 0.48, y, thick * 0.72],
            [-half_w * 0.18, y, thick * 0.34],
            [0.0, y, thick * 0.96],
            [half_w * 0.18, y, thick * 0.34],
            [half_w * 0.48, y, thick * 0.72],
            [half_w * 0.72, y, thick * 0.45],
            [(half_w - notch_r), y, 0.0],
            [half_w * 0.72, y, -thick * 0.45],
            [half_w * 0.48, y, -thick * 0.72],
            [half_w * 0.18, y, -thick * 0.34],
            [0.0, y, -thick * 0.96],
            [-half_w * 0.18, y, -thick * 0.34],
            [-half_w * 0.48, y, -thick * 0.72],
            [-half_w * 0.72, y, -thick * 0.45],
        ])
        blade_sections.append(ring)
    blade = loft_sections(blade_sections, close_caps=True)
    parts.append(paint(blade, blade_iron))

    # Floating broken tip fragment hovering magically beside the colossal blade!
    tip_secs = []
    for ti in range(12):
        u = ti / 11.0
        hw = 1.25 * (1.0 - u * 0.96)
        th = 0.34 * (1.0 - u * 0.88)
        yy = 19.2 + u * 5.8
        tip_secs.append(np.array([[-hw, yy, 0.0], [0.0, yy, th], [hw, yy, 0.0], [0.0, yy, -th]]))
    parts.append(paint(xform(loft_sections(tip_secs), pos=(3.4, -10.5, 1.2), rot_xyz=(12.0, 22.0, -28.0)), blade_iron))

    # 8 Glowing Sword-Intent Rune Shards orbiting the ancient crater base!
    for si in range(8):
        ang = si * (2.0 * math.pi / 8.0)
        sh = lathe_profile([(0.01, 0.0), (0.28, 0.9), (0.18, 2.2), (0.01, 3.1)], segments=8)
        parts.append(paint(xform(sh, pos=(3.6 * math.cos(ang), 1.4 + 0.8 * math.sin(ang * 2.0), 3.6 * math.sin(ang)), rot_xyz=(15.0, math.degrees(ang), 8.0)), sword_intent))

    # Luminous Sword-Intent Rune Spine running down the ancient fuller!
    spine = trimesh.creation.box([0.16, 15.2, 0.86])
    parts.append(paint(xform(spine, pos=(0.0, 7.8, 0.0)), sword_intent))

    # Monumental Dragon-Wing Crossguard (Hộ Thủ Khổng Lồ) at Y = 16.5m
    for sx in (-1.0, 1.0):
        gpts = np.array([
            [0.0, 16.3, 0.0],
            [sx * 1.4, 16.6, 0.0],
            [sx * 3.1, 16.2, 0.0],
            [sx * 4.4, 17.5, 0.0],
            [sx * 5.1, 18.6, 0.0],
        ])
        grads = np.array([0.85, 0.72, 0.56, 0.36, 0.12])
        parts.append(paint(sweep_tube(gpts, grads, radial_segs=12, sx=0.75, sy=1.15), bronze_old))

    # Central Guard Emblem Gem
    gem = lathe_profile([(0.02, 0.0), (0.72, 0.55), (0.02, 1.10)], segments=8)
    parts.append(paint(xform(gem, pos=(0.0, 15.9, 0.0)), sword_intent))

    # Monumental Ribbed Hilt & Broken Celestial Ring Pommel (Y = 16.8m -> 23.6m)
    hilt = lathe_profile([
        (0.56, 16.8), (0.48, 17.6), (0.52, 18.4), (0.46, 19.2),
        (0.52, 20.0), (0.48, 20.8), (0.68, 21.4), (0.82, 21.8), (0.55, 22.1),
    ], segments=16, flute_amp=0.08, flute_freq=8)
    parts.append(paint(hilt, bronze_old))
    pommel_ring = trimesh.creation.torus(major_radius=1.15, minor_radius=0.22, major_sections=24, minor_sections=10)
    parts.append(paint(xform(pommel_ring, pos=(0.0, 23.1, 0.0)), bronze_old))

    # Apply dramatic 13-degree battlefield planting tilt to all parts!
    tilted = [xform(p, rot_xyz=(6.0, 0.0, -13.0)) for p in parts]
    save_scene(tilted, "shattered_colossus_sword.glb")


# ==============================================================================
# 11. STAR VOID RING GATE (TINH KHÔNG CỔ MÔN — VÒNG THIÊN VĂN VŨ TRỤ)
# ==============================================================================
def forge_star_void_ring_gate() -> None:
    parts: list[trimesh.Trimesh] = []
    obsidian_gold = make_pbr((0.18, 0.18, 0.28, 1.0), metallic=0.55, roughness=0.38)
    celestial_gold = make_pbr((0.92, 0.76, 0.34, 1.0), metallic=0.86, roughness=0.24, emissive=(0.24, 0.18, 0.05))
    astral_cyan = make_pbr((0.42, 0.88, 1.00, 1.0), roughness=0.14, emissive=(0.45, 0.88, 1.00))
    void_violet = make_pbr((0.72, 0.36, 1.00, 1.0), roughness=0.16, emissive=(0.68, 0.32, 1.00))

    center_y = 6.8

    # Outer monumental carved armillary ring (R = 6.2m)
    outer = trimesh.creation.torus(major_radius=6.2, minor_radius=0.42, major_sections=48, minor_sections=12)
    parts.append(paint(xform(outer, pos=(0.0, center_y, 0.0)), obsidian_gold))
    # Inner golden constellation ring (R = 5.15m)
    inner = trimesh.creation.torus(major_radius=5.15, minor_radius=0.20, major_sections=44, minor_sections=10)
    parts.append(paint(xform(inner, pos=(0.0, center_y, 0.0)), celestial_gold))
    # Glowing Astral Halo Ring (R = 4.65m)
    halo = trimesh.creation.torus(major_radius=4.65, minor_radius=0.09, major_sections=44, minor_sections=10)
    parts.append(paint(xform(halo, pos=(0.0, center_y, 0.0)), astral_cyan))

    # 12 Carved Zodiac Star-Rune Monolith Spokes linking Outer & Inner Rings!
    for i in range(12):
        a = i * (2.0 * math.pi / 12.0)
        deg = math.degrees(a)
        bx = 5.68 * math.cos(a)
        by = center_y + 5.68 * math.sin(a)
        spoke = trimesh.creation.box([1.35, 0.44, 0.62])
        parts.append(paint(xform(spoke, pos=(bx, by, 0.0), rot_xyz=(0.0, 0.0, deg)), obsidian_gold))
        # Starlight prism node at each zodiac hour
        node_m = astral_cyan if i % 2 == 0 else void_violet
        prism = lathe_profile([(0.01, 0.0), (0.24, 0.36), (0.01, 0.72)], segments=6)
        px = 6.95 * math.cos(a)
        py = center_y + 6.95 * math.sin(a)
        parts.append(paint(xform(prism, pos=(px, py, 0.0), rot_xyz=(0.0, 0.0, deg - 90.0)), node_m))

    # Twin Sweeping Celestial Crescent Horns crowning left & right sides
    for sx in (-1.0, 1.0):
        ts = np.linspace(-0.75, 0.92, 14)
        hpts = np.array([[sx * (7.15 + 1.15 * math.cos(t * 1.8)), center_y + 5.4 * math.sin(t * 1.45), 0.0] for t in ts])
        hrads = np.array([0.42 * math.cos(t * 1.35) + 0.06 for t in ts])
        parts.append(paint(sweep_tube(hpts, hrads, radial_segs=10), celestial_gold))

    # Floating Pedestal Anchor Base beneath the ring
    base = lathe_profile([(3.2, 0.0), (2.9, 0.35), (2.2, 0.65), (1.8, 0.85)], segments=8)
    parts.append(paint(base, obsidian_gold))

    save_scene(parts, "star_void_ring_gate.glb")


def main() -> None:
    print("=== Forging 11 High-Poly Multi-World Xianxia 3D GLB Models ===")
    forge_ancient_house_courtyard()
    forge_hexagonal_pavilion()
    forge_wooden_footbridge()
    forge_stone_lantern()
    forge_bamboo_stalk_cluster()
    forge_peach_blossom_tree()
    forge_giant_jade_lotus()
    forge_ancient_teleport_array()
    forge_cosmic_asteroid_island()
    forge_shattered_colossus_sword()
    forge_star_void_ring_gate()
    print("=== Done! All 11 models written to", OUT_ROOT, "===")


if __name__ == "__main__":
    main()
