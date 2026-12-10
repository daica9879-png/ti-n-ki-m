// High-Polygon Rigged 3D Skeletal Cultivator .GLB Generator for Tiên Nghịch · Đạp Thiên Kỷ (Godot 4)
// Generates 6 distinct 10,000+ triangle glTF 2.0 rigged characters with 24-bone Skeleton3D, smooth LBS skinning,
// embedded Nano Banana silk brocade PBR texture, and 9 keyframed skeletal animations!
import fs from 'node:fs';
import path from 'node:path';

const OUT_DIR = path.resolve('c:/Users/Admin/antigraviti-mod/ma-kiem-luc-godot/assets/models/chars');
const SILK_TEX_PATH = path.resolve('c:/Users/Admin/antigraviti-mod/ma-kiem-luc-godot/assets/textures/pbr/xianxia_silk_albedo.jpg');

// 24-Bone Humanoid + Xianxia Rig Hierarchy (glTF 2.0: +Y Up, +Z Forward, +X Left)
const BONE_DEFS = [
  { name: 'Root',         parent: -1, pos: [0.00, 0.00,  0.00] }, // 0
  { name: 'Pelvis',       parent:  0, pos: [0.00, 0.96,  0.00] }, // 1
  { name: 'Spine',        parent:  1, pos: [0.00, 0.16,  0.00] }, // 2
  { name: 'Chest',        parent:  2, pos: [0.00, 0.24,  0.00] }, // 3
  { name: 'Neck',         parent:  3, pos: [0.00, 0.20,  0.00] }, // 4
  { name: 'Head',         parent:  4, pos: [0.00, 0.10,  0.00] }, // 5
  { name: 'HairTail',     parent:  5, pos: [0.00, 0.05, -0.11] }, // 6
  { name: 'Shoulder_L',   parent:  3, pos: [0.15, 0.14,  0.00] }, // 7
  { name: 'UpperArm_L',   parent:  7, pos: [0.08, -0.02, 0.00] }, // 8
  { name: 'Forearm_L',    parent:  8, pos: [0.00, -0.28, 0.00] }, // 9
  { name: 'Hand_L',       parent:  9, pos: [0.00, -0.25, 0.00] }, // 10
  { name: 'Shoulder_R',   parent:  3, pos: [-0.15, 0.14, 0.00] }, // 11
  { name: 'UpperArm_R',   parent: 11, pos: [-0.08,-0.02, 0.00] }, // 12
  { name: 'Forearm_R',    parent: 12, pos: [0.00, -0.28, 0.00] }, // 13
  { name: 'Hand_R',       parent: 13, pos: [0.00, -0.25, 0.00] }, // 14
  { name: 'WeaponSocket', parent: 14, pos: [0.00, -0.04, 0.07] }, // 15
  { name: 'Thigh_L',      parent:  1, pos: [0.10, -0.04, 0.00] }, // 16
  { name: 'Shin_L',       parent: 16, pos: [0.00, -0.44, 0.00] }, // 17
  { name: 'Foot_L',       parent: 17, pos: [0.00, -0.44, 0.02] }, // 18
  { name: 'Thigh_R',      parent:  1, pos: [-0.10,-0.04, 0.00] }, // 19
  { name: 'Shin_R',       parent: 19, pos: [0.00, -0.44, 0.00] }, // 20
  { name: 'Foot_R',       parent: 20, pos: [0.00, -0.44, 0.02] }, // 21
  { name: 'BackRig',      parent:  3, pos: [0.00, 0.08, -0.15] }, // 22
  { name: 'RobeHem',      parent:  1, pos: [0.00, -0.18, 0.00] }, // 23
];

const B = Object.fromEntries(BONE_DEFS.map((b, i) => [b.name, i]));

function computeWorldPositions(scale = 1.0) {
  const world = [];
  for (let i = 0; i < BONE_DEFS.length; i++) {
    const b = BONE_DEFS[i];
    const lp = b.pos.map((v) => v * scale);
    if (b.parent === -1) world.push(lp);
    else {
      const p = world[b.parent];
      world.push([p[0] + lp[0], p[1] + lp[1], p[2] + lp[2]]);
    }
  }
  return world;
}

function hexToRgb(hex) {
  const h = hex.replace('#', '');
  const n = parseInt(h, 16);
  const srgb = [(n >> 16 & 255) / 255, (n >> 8 & 255) / 255, (n & 255) / 255];
  // sRGB to linear for glTF 2.0 PBR
  return srgb.map((c) => (c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4)));
}

function eulerXYZToQuat(rx, ry, rz) {
  const cx = Math.cos(rx * 0.5), sx = Math.sin(rx * 0.5);
  const cy = Math.cos(ry * 0.5), sy = Math.sin(ry * 0.5);
  const cz = Math.cos(rz * 0.5), sz = Math.sin(rz * 0.5);
  return [
    sx * cy * cz + cx * sy * sz,
    cx * sy * cz - sx * cy * sz,
    cx * cy * sz + sx * sy * cz,
    cx * cy * cz - sx * sy * sz,
  ];
}

function smoothstep(a, b, x) {
  const t = Math.max(0, Math.min(1, (x - a) / (b - a)));
  return t * t * (3 - 2 * t);
}

class MeshBucket {
  constructor(matIndex) {
    this.matIndex = matIndex;
    this.pos = [];
    this.nrm = [];
    this.uv = [];
    this.jnt = [];
    this.wgt = [];
    this.idx = [];
  }

  addVert(x, y, z, nx, ny, nz, u, v, j0, w0, j1 = 0, w1 = 0, j2 = 0, w2 = 0, j3 = 0, w3 = 0) {
    const len = Math.hypot(nx, ny, nz) || 1;
    const sum = w0 + w1 + w2 + w3 || 1;
    const id = this.pos.length / 3;
    this.pos.push(x, y, z);
    this.nrm.push(nx / len, ny / len, nz / len);
    this.uv.push(u, v);
    this.jnt.push(j0, j1, j2, j3);
    this.wgt.push(w0 / sum, w1 / sum, w2 / sum, w3 / sum);
    return id;
  }

  addTri(a, b, c) {
    // Guarantee mathematically outward CCW winding matching analytical vertex normal!
    const ax = this.pos[a * 3], ay = this.pos[a * 3 + 1], az = this.pos[a * 3 + 2];
    const bx = this.pos[b * 3] - ax, by = this.pos[b * 3 + 1] - ay, bz = this.pos[b * 3 + 2] - az;
    const cx = this.pos[c * 3] - ax, cy = this.pos[c * 3 + 1] - ay, cz = this.pos[c * 3 + 2] - az;
    const fnx = by * cz - bz * cy, fny = bz * cx - bx * cz, fnz = bx * cy - by * cx;
    const anx = this.nrm[a * 3] + this.nrm[b * 3] + this.nrm[c * 3];
    const any = this.nrm[a * 3 + 1] + this.nrm[b * 3 + 1] + this.nrm[c * 3 + 1];
    const anz = this.nrm[a * 3 + 2] + this.nrm[b * 3 + 2] + this.nrm[c * 3 + 2];
    if (fnx * anx + fny * any + fnz * anz < 0) {
      this.idx.push(a, c, b);
    } else {
      this.idx.push(a, b, c);
    }
  }

  addQuad(a, b, c, d) {
    this.addTri(a, b, c);
    this.addTri(a, c, d);
  }

  // Smooth lofted anatomical / robe / weapon tube along arbitrary 3D points with custom radial shaping
  addLoft(ringsData, radialSegs, closedEnds = true, uScale = 1.0, vScale = 1.0) {
    const ringCount = ringsData.length;
    const grid = [];
    for (let r = 0; r < ringCount; r++) {
      const rd = ringsData[r];
      const v = (r / Math.max(1, ringCount - 1)) * vScale;
      const row = [];
      for (let s = 0; s <= radialSegs; s++) {
        const uFrac = s / radialSegs;
        const ang = uFrac * Math.PI * 2;
        let rx = rd.rx, rz = rd.rz;
        if (rd.pleatAmp) {
          const pleat = 1.0 + Math.sin(ang * (rd.pleatFreq || 14)) * rd.pleatAmp;
          rx *= pleat;
          rz *= pleat;
        }
        const cx = Math.cos(ang);
        const sz = Math.sin(ang);
        const x = rd.x + cx * rx;
        const y = rd.y + (rd.yTilt ? sz * rd.yTilt : 0);
        const z = rd.z + sz * rz;
        // Approximate smooth outward normal
        let ny = 0;
        if (r > 0 && r < ringCount - 1) {
          const prev = ringsData[r - 1], next = ringsData[r + 1];
          const dr = ((next.rx + next.rz) - (prev.rx + prev.rz)) * 0.5;
          const dy = next.y - prev.y || 0.001;
          ny = -dr / dy * 0.45;
        }
        const nx = cx / Math.max(0.01, rx);
        const nz = sz / Math.max(0.01, rz);
        const [j0, w0, j1, w1, j2, w2] = rd.weights(ang);
        row.push(this.addVert(x, y, z, nx, ny, nz, uFrac * uScale, v, j0, w0, j1 || 0, w1 || 0, j2 || 0, w2 || 0));
      }
      grid.push(row);
    }

    for (let r = 0; r < ringCount - 1; r++) {
      for (let s = 0; s < radialSegs; s++) {
        const a = grid[r][s], b = grid[r][s + 1], c = grid[r + 1][s + 1], d = grid[r + 1][s];
        this.addQuad(a, b, c, d);
      }
    }

    if (closedEnds && ringCount >= 2) {
      const bot = ringsData[0];
      const [bj0, bw0, bj1, bw1] = bot.weights(0);
      const bc = this.addVert(bot.x, bot.y, bot.z, 0, -1, 0, 0.5, 0, bj0, bw0, bj1 || 0, bw1 || 0);
      for (let s = 0; s < radialSegs; s++) this.addTri(bc, grid[0][s + 1], grid[0][s]);

      const top = ringsData[ringCount - 1];
      const [tj0, tw0, tj1, tw1] = top.weights(0);
      const tc = this.addVert(top.x, top.y, top.z, 0, 1, 0, 0.5, 1, tj0, tw0, tj1 || 0, tw1 || 0);
      for (let s = 0; s < radialSegs; s++) this.addTri(tc, grid[ringCount - 1][s], grid[ringCount - 1][s + 1]);
    }
  }

  // Smooth lofted tube with anatomical planar UV projection (for Nano Banana chest/robe/face mapping!)
  addPlanarLoft(ringsData, radialSegs, closedEnds, xHalfSpan, yTop, yBot, vMin = 0.02, vMax = 0.98) {
    const ringCount = ringsData.length;
    const ySpan = Math.max(0.001, yTop - yBot);
    const grid = [];
    for (let r = 0; r < ringCount; r++) {
      const rd = ringsData[r];
      const row = [];
      for (let s = 0; s <= radialSegs; s++) {
        const uFrac = s / radialSegs;
        const ang = uFrac * Math.PI * 2;
        let rx = rd.rx, rz = rd.rz;
        if (rd.pleatAmp) {
          const pleat = 1.0 + Math.sin(ang * (rd.pleatFreq || 14)) * rd.pleatAmp;
          rx *= pleat;
          rz *= pleat;
        }
        const cx = Math.cos(ang);
        const sz = Math.sin(ang);
        const x = rd.x + cx * rx;
        const y = rd.y + (rd.yTilt ? sz * rd.yTilt : 0);
        const z = rd.z + sz * rz;
        let ny = 0;
        if (r > 0 && r < ringCount - 1) {
          const prev = ringsData[r - 1], next = ringsData[r + 1];
          const dr = ((next.rx + next.rz) - (prev.rx + prev.rz)) * 0.5;
          const dy = next.y - prev.y || 0.001;
          ny = -dr / dy * 0.45;
        }
        const nx = cx / Math.max(0.01, rx);
        const nz = sz / Math.max(0.01, rz);
        const u = Math.max(0.02, Math.min(0.98, 0.5 + x / Math.max(0.01, xHalfSpan * 2.0)));
        const vn = Math.max(0.0, Math.min(1.0, (yTop - y) / ySpan));
        const v = vMin + vn * (vMax - vMin);
        const [j0, w0, j1, w1, j2, w2] = rd.weights(ang);
        row.push(this.addVert(x, y, z, nx, ny, nz, u, v, j0, w0, j1 || 0, w1 || 0, j2 || 0, w2 || 0));
      }
      grid.push(row);
    }
    for (let r = 0; r < ringCount - 1; r++) {
      for (let s = 0; s < radialSegs; s++) {
        this.addQuad(grid[r][s], grid[r][s + 1], grid[r + 1][s + 1], grid[r + 1][s]);
      }
    }
    if (closedEnds && ringCount >= 2) {
      const bot = ringsData[0];
      const [bj0, bw0, bj1, bw1] = bot.weights(0);
      const bc = this.addVert(bot.x, bot.y, bot.z, 0, -1, 0, 0.5, vMax, bj0, bw0, bj1 || 0, bw1 || 0);
      for (let s = 0; s < radialSegs; s++) this.addTri(bc, grid[0][s + 1], grid[0][s]);
      const top = ringsData[ringCount - 1];
      const [tj0, tw0, tj1, tw1] = top.weights(0);
      const tc = this.addVert(top.x, top.y, top.z, 0, 1, 0, 0.5, vMin, tj0, tw0, tj1 || 0, tw1 || 0);
      for (let s = 0; s < radialSegs; s++) this.addTri(tc, grid[ringCount - 1][s], grid[ringCount - 1][s + 1]);
    }
  }

  // Front-hemisphere Anime Face Shell mapped 1:1 to Nano Banana face sub-rect (heroic anime head scale for crisp 2.5D readability!)
  addBananaFaceMask(headY, S, bone) {
    const rings = 14, segs = 16;
    const grid = [];
    const hs = 1.18;
    for (let r = 0; r <= rings; r++) {
      const t = 0.06 + (r / rings) * 0.88;
      const phi = t * Math.PI;
      const sp = Math.sin(phi), cp = Math.cos(phi);
      const chin = t < 0.28 ? 0.78 + (t / 0.28) * 0.22 : 1.0;
      const y = headY - cp * 0.140 * hs * S;
      const rx = Math.max(0.004, sp * 0.118 * hs * chin * S);
      const rz = Math.max(0.004, sp * 0.130 * hs * chin * S);
      const zOff = (t > 0.18 && t < 0.58 ? 0.018 : 0.008) * S;
      const row = [];
      for (let s = 0; s <= segs; s++) {
        // Sweep across front face from viewer-left (-X) to viewer-right (+X)
        const f = s / segs;
        const ang = (0.86 - f * 0.72) * Math.PI;
        const cx = Math.cos(ang), sz = Math.sin(ang);
        const x = cx * rx;
        const z = zOff + sz * rz;
        const u = Math.max(0.01, Math.min(0.99, 0.5 + x / (0.225 * hs * S)));
        const v = Math.max(0.01, Math.min(0.99, 0.5 - (y - headY) / (0.275 * hs * S)));
        row.push(this.addVert(x, y, z, cx, -cp * 0.25, sz, u, v, bone, 1));
      }
      grid.push(row);
    }
    for (let r = 0; r < rings; r++) {
      for (let s = 0; s < segs; s++) {
        this.addQuad(grid[r][s], grid[r][s + 1], grid[r + 1][s + 1], grid[r + 1][s]);
      }
    }
  }

  addSphere(cx, cy, cz, rx, ry, rz, segs, rings, bone, boneB = 0, wB = 0) {
    const grid = [];
    for (let j = 0; j <= rings; j++) {
      const v = j / rings;
      const phi = v * Math.PI;
      const sp = Math.sin(phi), cp = Math.cos(phi);
      const row = [];
      for (let i = 0; i <= segs; i++) {
        const u = i / segs;
        const th = u * Math.PI * 2;
        const nx = sp * Math.cos(th), ny = cp, nz = sp * Math.sin(th);
        row.push(this.addVert(cx + nx * rx, cy + ny * ry, cz + nz * rz, nx / rx, ny / ry, nz / rz, u, v, bone, 1 - wB, boneB, wB));
      }
      grid.push(row);
    }
    for (let j = 0; j < rings; j++) {
      for (let i = 0; i < segs; i++) {
        this.addQuad(grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]);
      }
    }
  }

  // Oriented subdivided box / blade / feather / crystal with smooth bevel-like subdivisions
  addSubdivBox(cx, cy, cz, sx, sy, sz, rotX, rotY, rotZ, bone, subX = 2, subY = 6, subZ = 2, taperTop = 1.0, boneB = 0, wB = 0) {
    const q = eulerXYZToQuat(rotX, rotY, rotZ);
    const rotVec = (vx, vy, vz) => {
      const qx = q[0], qy = q[1], qz = q[2], qw = q[3];
      const ix = qw * vx + qy * vz - qz * vy;
      const iy = qw * vy + qz * vx - qx * vz;
      const iz = qw * vz + qx * vy - qy * vx;
      const iw = -qx * vx - qy * vy - qz * vz;
      return [
        ix * qw + iw * -qx + iy * -qz - iz * -qy,
        iy * qw + iw * -qy + iz * -qx - ix * -qz,
        iz * qw + iw * -qz + ix * -qy - iy * -qx,
      ];
    };

    const addFace = (uSteps, vSteps, fnPos, fnNrm) => {
      const g = [];
      for (let iv = 0; iv <= vSteps; iv++) {
        const v = iv / vSteps;
        const row = [];
        for (let iu = 0; iu <= uSteps; iu++) {
          const u = iu / uSteps;
          const [lx, ly, lz] = fnPos(u, v);
          const taper = 1.0 + (taperTop - 1.0) * ((ly / Math.max(0.001, sy)) + 0.5);
          const [px, py, pz] = rotVec(lx * taper, ly, lz * taper);
          const [nx, ny, nz] = rotVec(...fnNrm(u, v));
          const wb = wB * Math.max(0, Math.min(1, (ly / Math.max(0.001, sy)) + 0.5));
          row.push(this.addVert(cx + px, cy + py, cz + pz, nx, ny, nz, u, v, bone, 1 - wb, boneB, wb));
        }
        g.push(row);
      }
      for (let iv = 0; iv < vSteps; iv++) {
        for (let iu = 0; iu < uSteps; iu++) {
          this.addQuad(g[iv][iu], g[iv][iu + 1], g[iv + 1][iu + 1], g[iv + 1][iu]);
        }
      }
    };

    const hx = sx * 0.5, hy = sy * 0.5, hz = sz * 0.5;
    addFace(subX, subY, (u, v) => [-hx + u * sx, -hy + v * sy, hz], () => [0, 0, 1]);
    addFace(subX, subY, (u, v) => [hx - u * sx, -hy + v * sy, -hz], () => [0, 0, -1]);
    addFace(subZ, subY, (u, v) => [hx, -hy + v * sy, hz - u * sz], () => [1, 0, 0]);
    addFace(subZ, subY, (u, v) => [-hx, -hy + v * sy, -hz + u * sz], () => [-1, 0, 0]);
    addFace(subX, subZ, (u, v) => [-hx + u * sx, hy, hz - v * sz], () => [0, 1, 0]);
    addFace(subX, subZ, (u, v) => [-hx + u * sx, -hy, -hz + v * sz], () => [0, -1, 0]);
  }

  // Sculpted Xianxia Sword (faceted diamond fuller blade + lotus guard + grip + pommel)
  addXianxiaSword(ox, oy, oz, rotX, rotY, rotZ, scale, bone, bladeBucket, guardBucket, glowBucket) {
    // Blade (diamond cross section, 16 length segments)
    const len = 1.28 * scale;
    const rings = [];
    for (let i = 0; i <= 14; i++) {
      const t = i / 14;
      const w = (t > 0.85 ? (1 - t) / 0.15 : 1.0 - t * 0.18) * 0.048 * scale;
      const th = (t > 0.85 ? (1 - t) / 0.15 : 1.0 - t * 0.25) * 0.016 * scale;
      rings.push({ t, y: (0.14 + t * len), w, th });
    }
    const q = eulerXYZToQuat(rotX, rotY, rotZ);
    const rv = (vx, vy, vz) => {
      const qx = q[0], qy = q[1], qz = q[2], qw = q[3];
      const ix = qw * vx + qy * vz - qz * vy, iy = qw * vy + qz * vx - qx * vz, iz = qw * vz + qx * vy - qy * vx, iw = -qx * vx - qy * vy - qz * vz;
      return [ix * qw + iw * -qx + iy * -qz - iz * -qy, iy * qw + iw * -qy + iz * -qx - ix * -qz, iz * qw + iw * -qz + ix * -qy - iy * -qx];
    };
    const pts = [];
    const diamond = [[1, 0], [0, 1], [-1, 0], [0, -1], [1, 0]];
    for (const r of rings) {
      const row = [];
      for (let k = 0; k <= 4; k++) {
        const [dx, dz] = diamond[k];
        const [px, py, pz] = rv(dx * r.w, r.y, dz * r.th);
        const [nx, ny, nz] = rv(dx, 0.05, dz);
        row.push(bladeBucket.addVert(ox + px, oy + py, oz + pz, nx, ny, nz, k / 4, r.t, bone, 1));
      }
      pts.push(row);
    }
    for (let i = 0; i < pts.length - 1; i++) {
      for (let k = 0; k < 4; k++) bladeBucket.addQuad(pts[i][k], pts[i][k + 1], pts[i + 1][k + 1], pts[i + 1][k]);
    }
    // Glowing core fuller strip
    const [gx, gy, gz] = rv(0, 0.14 + len * 0.48, 0);
    glowBucket.addSubdivBox(ox + gx, oy + gy, oz + gz, 0.024 * scale, len * 0.84, 0.022 * scale, rotX, rotY, rotZ, bone, 2, 8, 2, 0.2);
    // Sculpted Lotus Crossguard + Grip + Pommel
    const [cx, cy, cz] = rv(0, 0.13 * scale, 0);
    guardBucket.addSubdivBox(ox + cx, oy + cy, oz + cz, 0.26 * scale, 0.048 * scale, 0.075 * scale, rotX, rotY, rotZ, bone, 4, 2, 2, 1.0);
    const [hx, hy, hz] = rv(0, -0.02 * scale, 0);
    guardBucket.addSubdivBox(ox + hx, oy + hy, oz + hz, 0.036 * scale, 0.26 * scale, 0.036 * scale, rotX, rotY, rotZ, bone, 2, 4, 2, 1.0);
    const [px2, py2, pz2] = rv(0, -0.16 * scale, 0);
    glowBucket.addSphere(ox + px2, oy + py2, oz + pz2, 0.038 * scale, 0.038 * scale, 0.038 * scale, 10, 8, bone);
  }

  // Sculpted Torus / Halo Ring
  addTorus(cx, cy, cz, majorR, minorR, majorSegs, minorSegs, rotX, rotY, rotZ, bone) {
    const q = eulerXYZToQuat(rotX, rotY, rotZ);
    const rv = (vx, vy, vz) => {
      const qx = q[0], qy = q[1], qz = q[2], qw = q[3];
      const ix = qw * vx + qy * vz - qz * vy, iy = qw * vy + qz * vx - qx * vz, iz = qw * vz + qx * vy - qy * vx, iw = -qx * vx - qy * vy - qz * vz;
      return [ix * qw + iw * -qx + iy * -qz - iz * -qy, iy * qw + iw * -qy + iz * -qx - ix * -qz, iz * qw + iw * -qz + ix * -qy - iy * -qx];
    };
    const grid = [];
    for (let i = 0; i <= majorSegs; i++) {
      const u = i / majorSegs;
      const a = u * Math.PI * 2;
      const ca = Math.cos(a), sa = Math.sin(a);
      const row = [];
      for (let j = 0; j <= minorSegs; j++) {
        const v = j / minorSegs;
        const b = v * Math.PI * 2;
        const cb = Math.cos(b), sb = Math.sin(b);
        const lx = (majorR + minorR * cb) * ca;
        const ly = (majorR + minorR * cb) * sa;
        const lz = minorR * sb;
        const [px, py, pz] = rv(lx, ly, lz);
        const [nx, ny, nz] = rv(cb * ca, cb * sa, sb);
        row.push(this.addVert(cx + px, cy + py, cz + pz, nx, ny, nz, u * 4, v, bone, 1));
      }
      grid.push(row);
    }
    for (let i = 0; i < majorSegs; i++) {
      for (let j = 0; j < minorSegs; j++) {
        this.addQuad(grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]);
      }
    }
  }
}

const SECT_SPECS = [
  {
    id: 'kiem_ton', scale: 1.04, female: false, muscular: false,
    robe: '#dce8f8', robeInner: '#1e2c48', trim: '#ffd166', scarf: '#ff3b5c',
    skin: '#f4d3b8', hair: '#eef4ff', glow: '#ff3b5c', glow2: '#63e6ff', boot: '#182032',
  },
  {
    id: 'luyen_hon', scale: 1.05, female: false, muscular: false,
    robe: '#1b1429', robeInner: '#2e1547', trim: '#c77dff', scarf: '#9b3dff',
    skin: '#e8d4c8', hair: '#151220', glow: '#c77dff', glow2: '#ff3864', boot: '#110b1c',
  },
  {
    id: 'co_than', scale: 1.22, female: false, muscular: true,
    robe: '#4a2314', robeInner: '#2c120a', trim: '#ff9f1c', scarf: '#ff521b',
    skin: '#d49a6a', hair: '#181412', glow: '#ff9f1c', glow2: '#ffe066', boot: '#24140d',
  },
  {
    id: 'chu_tuoc', scale: 1.04, female: false, muscular: false,
    robe: '#8f1622', robeInner: '#400b14', trim: '#ffbe0b', scarf: '#ff5400',
    skin: '#f4d3b8', hair: '#1a141c', glow: '#ff5400', glow2: '#ffe066', boot: '#2e0d12',
  },
  {
    id: 'tuyet_vuc', scale: 0.96, female: true, muscular: false,
    robe: '#1a4c7a', robeInner: '#c8f0ff', trim: '#7ceeff', scarf: '#4de8ff',
    skin: '#fae3d8', hair: '#eef6ff', glow: '#4de8ff', glow2: '#ffffff', boot: '#132f4f',
  },
  {
    id: 'cam_che', scale: 1.04, female: false, muscular: false,
    robe: '#171c30', robeInner: '#281e45', trim: '#ffd166', scarf: '#a855f7',
    skin: '#f4d3b8', hair: '#151826', glow: '#ffd166', glow2: '#a855f7', boot: '#101424',
  },
  // 7 COMPLETELY UNIQUE HUB NPCs (each with distinct silhouette, headwear, weapon/tool & back regalia!)
  {
    id: 'npc_master', scale: 1.08, female: false, muscular: false,
    robe: '#251748', robeInner: '#3e2170', trim: '#ffd166', scarf: '#c77dff',
    skin: '#ecdcf5', hair: '#eef2ff', glow: '#c77dff', glow2: '#ffd166', boot: '#180f30',
  },
  {
    id: 'npc_blacksmith', scale: 1.18, female: false, muscular: true,
    robe: '#3b1912', robeInner: '#220e0a', trim: '#ff922b', scarf: '#ff4d24',
    skin: '#cfa07a', hair: '#1e1614', glow: '#ff6b1a', glow2: '#ffe066', boot: '#1d120e',
  },
  {
    id: 'npc_alchemist', scale: 0.96, female: true, muscular: false,
    robe: '#daf5e8', robeInner: '#1f6f54', trim: '#ffd166', scarf: '#45f0a2',
    skin: '#fbe4d6', hair: '#181c28', glow: '#45f0a2', glow2: '#ffe98a', boot: '#1b4738',
  },
  {
    id: 'npc_auctioneer', scale: 1.04, female: false, muscular: false,
    robe: '#1a3a2f', robeInner: '#402814', trim: '#ffd166', scarf: '#ffe066',
    skin: '#f4d5bc', hair: '#181822', glow: '#ffd166', glow2: '#45f0a2', boot: '#1c2b22',
  },
  {
    id: 'npc_banker', scale: 1.02, female: false, muscular: false,
    robe: '#6e1424', robeInner: '#2d0c18', trim: '#ffd166', scarf: '#ffbe0b',
    skin: '#f2d3b8', hair: '#1a1520', glow: '#ffbe0b', glow2: '#4de8ff', boot: '#2b0f16',
  },
  {
    id: 'npc_stable', scale: 1.08, female: false, muscular: true,
    robe: '#1f422c', robeInner: '#3d2817', trim: '#9ef080', scarf: '#45f0a2',
    skin: '#d9a97c', hair: '#261b14', glow: '#45f0a2', glow2: '#ffd166', boot: '#261c12',
  },
  {
    id: 'npc_merchant', scale: 1.01, female: false, muscular: false,
    robe: '#161326', robeInner: '#2a1638', trim: '#9d4edd', scarf: '#4de8ff',
    skin: '#dfd0c4', hair: '#100e18', glow: '#4de8ff', glow2: '#c77dff', boot: '#0e0c18',
  },
];

function buildSectCharacter(spec, silkImgBytes) {
  const S = spec.scale;
  const W = computeWorldPositions(S);
  const bW = (name) => W[B[name]];
  const bulk = spec.muscular ? 1.22 : (spec.female ? 0.88 : 1.0);

  // Materials: 0=Robe(planar Banana robe), 1=InnerRobe, 2=GoldTrim, 3=Scarf/Silk, 4=Skin, 5=Hair, 6=Boots/Armor, 7=GlowPrimary, 8=GlowSecondary, 9=BladeSteel, 10=BananaFace
  const materials = [
    { name: 'RobeSilk',    pbrMetallicRoughness: { baseColorFactor: [...hexToRgb(spec.robe), 1], metallicFactor: 0.12, roughnessFactor: 0.58, ...(silkImgBytes ? { baseColorTexture: { index: 0 } } : {}) }, doubleSided: true },
    { name: 'InnerRobe',   pbrMetallicRoughness: { baseColorFactor: [...hexToRgb(spec.robeInner), 1], metallicFactor: 0.15, roughnessFactor: 0.65 }, doubleSided: true },
    { name: 'GoldTrim',    pbrMetallicRoughness: { baseColorFactor: [...hexToRgb(spec.trim), 1], metallicFactor: 0.85, roughnessFactor: 0.25 }, emissiveFactor: hexToRgb(spec.trim).map((c) => c * 0.22) },
    { name: 'ScarfRibbon', pbrMetallicRoughness: { baseColorFactor: [...hexToRgb(spec.scarf), 1], metallicFactor: 0.1, roughnessFactor: 0.45 }, emissiveFactor: hexToRgb(spec.scarf).map((c) => c * 0.32), doubleSided: true },
    { name: 'Skin',        pbrMetallicRoughness: { baseColorFactor: [...hexToRgb(spec.skin), 1], metallicFactor: 0.0, roughnessFactor: 0.62 } },
    { name: 'Hair',        pbrMetallicRoughness: { baseColorFactor: [...hexToRgb(spec.hair), 1], metallicFactor: 0.18, roughnessFactor: 0.42 }, doubleSided: true },
    { name: 'ArmorBoot',   pbrMetallicRoughness: { baseColorFactor: [...hexToRgb(spec.boot), 1], metallicFactor: 0.55, roughnessFactor: 0.38 } },
    { name: 'GlowPrimary', pbrMetallicRoughness: { baseColorFactor: [...hexToRgb(spec.glow), 1], metallicFactor: 0.3, roughnessFactor: 0.18 }, emissiveFactor: hexToRgb(spec.glow).map((c) => Math.min(1, c * 1.4)), doubleSided: true },
    { name: 'GlowSecond',  pbrMetallicRoughness: { baseColorFactor: [...hexToRgb(spec.glow2), 1], metallicFactor: 0.3, roughnessFactor: 0.15 }, emissiveFactor: hexToRgb(spec.glow2).map((c) => Math.min(1, c * 1.4)), doubleSided: true },
    { name: 'SteelBlade',  pbrMetallicRoughness: { baseColorFactor: [0.85, 0.9, 0.98, 1], metallicFactor: 0.92, roughnessFactor: 0.18 } },
    { name: 'BananaFace',  pbrMetallicRoughness: { baseColorFactor: [...hexToRgb(spec.skin), 1], metallicFactor: 0.0, roughnessFactor: 0.55 }, doubleSided: true },
  ];

  const buckets = materials.map((_, i) => new MeshBucket(i));
  const [mRobe, mInner, mTrim, mScarf, mSkin, mHair, mBoot, mGlow, mGlow2, mBlade, mFace] = buckets;

  // 1. SCULPTED ANATOMICAL TORSO + LAYERED XIANXIA ROBE (Pelvis -> Spine -> Chest -> Neck)
  const pPelvis = bW('Pelvis'), pSpine = bW('Spine'), pChest = bW('Chest'), pNeck = bW('Neck'), pHead = bW('Head');
  const torsoRings = [];
  for (let i = 0; i <= 14; i++) {
    const t = i / 14;
    const y = pPelvis[1] - 0.04 * S + t * (pNeck[1] - pPelvis[1] + 0.06 * S);
    const waist = 1.0 - Math.sin(t * Math.PI) * (spec.female ? 0.28 : 0.14);
    const chestExp = smoothstep(0.35, 0.85, t) * (spec.muscular ? 0.36 : (spec.female ? 0.14 : 0.22));
    const neckTaper = 1.0 - smoothstep(0.84, 1.0, t) * 0.52;
    const rx = (0.165 * waist + 0.07 * chestExp) * bulk * neckTaper * S;
    const rz = (0.125 * waist + 0.05 * chestExp) * bulk * neckTaper * S;
    torsoRings.push({
      x: 0, y, z: 0, rx, rz,
      weights: () => {
        if (t < 0.35) { const w = t / 0.35; return [B.Pelvis, 1 - w, B.Spine, w]; }
        if (t < 0.78) { const w = (t - 0.35) / 0.43; return [B.Spine, 1 - w, B.Chest, w]; }
        const w = (t - 0.78) / 0.22; return [B.Chest, 1 - w, B.Neck, w];
      },
    });
  }
  mRobe.addPlanarLoft(torsoRings, 28, true, 0.24 * bulk * S, pNeck[1] + 0.04 * S, pPelvis[1] - 0.04 * S, 0.02, 0.62);

  // Crisp High Xianxia Collar Trim (only around neck/collarbone so the Nano Banana chestplate & embroidery stay 100% visible!)
  const lapelRings = [];
  for (let i = 0; i <= 4; i++) {
    const t = i / 4;
    const y = pNeck[1] - 0.08 * S + t * 0.085 * S;
    const rx = (0.145 - t * 0.04) * bulk * S;
    const rz = (0.115 - t * 0.03) * bulk * S;
    lapelRings.push({ x: 0, y, z: 0.008 * S, rx, rz, weights: () => [B.Chest, 1 - t, B.Neck, t] });
  }
  mTrim.addLoft(lapelRings, 20, false, 2, 1);

  // Ornate Sculpted Belt & Jade Waist Pendant
  const beltRings = [];
  for (let i = 0; i <= 5; i++) {
    const t = i / 5;
    const y = pPelvis[1] + (-0.02 + t * 0.13) * S;
    const bulge = 1.0 + Math.sin(t * Math.PI) * 0.14;
    beltRings.push({ x: 0, y, z: 0, rx: 0.185 * bulk * bulge * S, rz: 0.145 * bulk * bulge * S, weights: () => [B.Pelvis, 1 - t * 0.5, B.Spine, t * 0.5] });
  }
  mTrim.addLoft(beltRings, 24, true, 3, 1);
  mGlow.addSphere(0, pPelvis[1] + 0.04 * S, 0.165 * bulk * S, 0.048 * S, 0.056 * S, 0.028 * S, 12, 10, B.Pelvis);

  // 2. HIGH-POLY 16-PLEAT FLOWING XIANXIA ROBE SKIRT (Pelvis -> RobeHem + Thigh influence!)
  const skirtRings = [];
  for (let i = 0; i <= 14; i++) {
    const t = i / 14;
    const y = pPelvis[1] + 0.02 * S - t * 0.78 * S;
    const flare = 1.0 + Math.pow(t, 1.35) * (spec.female ? 1.35 : 0.95);
    skirtRings.push({
      x: 0, y, z: 0,
      rx: 0.18 * bulk * flare * S,
      rz: 0.145 * bulk * flare * S,
      pleatAmp: 0.055 * t,
      pleatFreq: 16,
      weights: (ang) => {
        const wHem = smoothstep(0.15, 0.95, t);
        const side = Math.cos(ang);
        const legBone = side >= 0 ? B.Thigh_L : B.Thigh_R;
        const wLeg = Math.abs(side) * 0.35 * wHem;
        return [B.Pelvis, 1 - wHem, B.RobeHem, wHem - wLeg, legBone, wLeg];
      },
    });
  }
  mRobe.addPlanarLoft(skirtRings, 36, false, 0.36 * bulk * S, pPelvis[1] + 0.02 * S, pPelvis[1] - 0.76 * S, 0.38, 0.98);

  // Gold embroidered lower robe border hem
  const hemRings = skirtRings.slice(12).map((r) => ({ ...r, rx: r.rx * 1.015, rz: r.rz * 1.015 }));
  mTrim.addLoft(hemRings, 36, false, 4.0, 0.4);

  // Hanging Front & Back Brocade Tabards
  mScarf.addSubdivBox(0, pPelvis[1] - 0.32 * S, 0.16 * bulk * S, 0.16 * S, 0.62 * S, 0.02 * S, -0.08, 0, 0, B.Pelvis, 3, 10, 1, 1.25, B.RobeHem, 0.75);
  mScarf.addSubdivBox(0, pPelvis[1] - 0.35 * S, -0.16 * bulk * S, 0.22 * S, 0.68 * S, 0.02 * S, 0.12, 0, 0, B.Pelvis, 3, 10, 1, 1.35, B.RobeHem, 0.8);

  // 3. SCULPTED HEAD, FACE, NANO BANANA ANIME FACE SHELL, HAIR & DAOIST TOPKNOT CROWN
  const headY = pHead[1] + 0.13 * S;
  const hs = 1.18;
  const headRings = [];
  for (let i = 0; i <= 14; i++) {
    const t = i / 14;
    const phi = t * Math.PI;
    const sp = Math.sin(phi), cp = Math.cos(phi);
    const chin = t < 0.28 ? 0.76 + (t / 0.28) * 0.24 : 1.0;
    headRings.push({
      x: 0, y: headY - cp * 0.135 * hs * S, z: (t > 0.2 && t < 0.55 ? 0.012 : 0) * S,
      rx: Math.max(0.004, sp * 0.112 * hs * chin * S),
      rz: Math.max(0.004, sp * 0.122 * hs * chin * S),
      weights: () => [B.Head, 1],
    });
  }
  mSkin.addLoft(headRings, 28, false, 1, 1);
  // Neck cylinder
  mSkin.addLoft([
    { x: 0, y: pNeck[1] - 0.04 * S, z: 0, rx: 0.062 * bulk * S, rz: 0.062 * bulk * S, weights: () => [B.Chest, 0.5, B.Neck, 0.5] },
    { x: 0, y: pHead[1] + 0.03 * S, z: 0, rx: 0.054 * bulk * S, rz: 0.054 * bulk * S, weights: () => [B.Neck, 0.4, B.Head, 0.6] },
  ], 16, true);
  // Sculpted Nano Banana Front-Planar Anime Face Shell (replaces goofy protruding eyeball spheres!)
  mFace.addBananaFaceMask(headY, S, B.Head);
  // Sculpted Hair Volume Cap (shifted slightly back so front anime face stays 100% crisp & unoccluded!) + Topknot Crown + Jade Hairpin
  mHair.addSphere(0, headY + 0.045 * hs * S, -0.028 * hs * S, 0.124 * hs * S, 0.128 * hs * S, 0.126 * hs * S, 24, 16, B.Head);
  mHair.addSphere(0, headY + 0.185 * hs * S, -0.025 * hs * S, 0.058 * hs * S, 0.068 * hs * S, 0.058 * hs * S, 16, 12, B.Head);
  mTrim.addTorus(0, headY + 0.165 * hs * S, -0.025 * hs * S, 0.058 * hs * S, 0.012 * S, 18, 8, Math.PI * 0.5, 0, 0, B.Head);
  mTrim.addSubdivBox(0, headY + 0.19 * hs * S, -0.025 * hs * S, 0.24 * S, 0.014 * S, 0.014 * S, 0, 0, 0.08, B.Head, 2, 1, 1);
  // Side framing hair locks + Long flowing back hair (skinned Head -> HairTail!)
  for (const sx of [-1, 1]) {
    mHair.addSubdivBox(sx * 0.118 * hs * S, headY - 0.11 * hs * S, 0.03 * S, 0.036 * S, 0.28 * S, 0.042 * S, 0.08, 0, sx * 0.12, B.Head, 2, 6, 2, 0.35);
  }
  const hairLen = spec.female ? 0.85 : 0.65;
  const hairRings = [];
  for (let i = 0; i <= 10; i++) {
    const t = i / 10;
    hairRings.push({
      x: 0,
      y: headY + 0.03 * S - t * hairLen * S,
      z: -0.115 * S - Math.sin(t * 1.4) * 0.09 * S,
      rx: (0.105 * (1.0 - t * 0.42)) * S,
      rz: (0.042 * (1.0 - t * 0.35)) * S,
      pleatAmp: 0.12, pleatFreq: 8,
      weights: () => [B.Head, 1 - smoothstep(0.1, 0.8, t), B.HairTail, smoothstep(0.1, 0.8, t)],
    });
  }
  mHair.addLoft(hairRings, 18, true, 2, 2);

  // 4. ARMS, LAYERED PAULDRONS, WIDE FLOWING XIANXIA SLEEVES & ARTICULATED HANDS
  for (const side of ['L', 'R']) {
    const sgn = side === 'L' ? 1 : -1;
    const bSh = B['Shoulder_' + side], bUp = B['UpperArm_' + side], bFo = B['Forearm_' + side], bHa = B['Hand_' + side];
    const pSh = W[bSh], pUp = W[bUp], pFo = W[bFo], pHa = W[bHa];

    // Layered Curved Shoulder Pauldron Armor
    mTrim.addSphere(pSh[0] + sgn * 0.04 * S, pSh[1] + 0.02 * S, 0, 0.115 * bulk * S, 0.075 * S, 0.125 * bulk * S, 16, 10, bSh);
    mInner.addSphere(pSh[0] + sgn * 0.055 * S, pSh[1] - 0.015 * S, 0, 0.105 * bulk * S, 0.062 * S, 0.115 * bulk * S, 16, 10, bSh);

    // UpperArm -> Forearm wide Xianxia sleeve
    const armRings = [];
    for (let i = 0; i <= 12; i++) {
      const t = i / 12;
      const y = pUp[1] + t * (pHa[1] - pUp[1]);
      const x = pUp[0] + sgn * 0.02 * S * t;
      const flare = spec.muscular ? (0.068 + Math.sin(t * Math.PI) * 0.022) : (0.064 + smoothstep(0.35, 0.92, t) * 0.075);
      armRings.push({
        x, y, z: 0, rx: flare * bulk * S, rz: (flare * (spec.muscular ? 1.0 : 1.18)) * bulk * S,
        weights: () => {
          if (t < 0.5) { const w = smoothstep(0.25, 0.55, t); return [bUp, 1 - w, bFo, w]; }
          const w = smoothstep(0.75, 1.0, t); return [bFo, 1 - w, bHa, w];
        },
      });
    }
    (spec.muscular ? mSkin : mRobe).addLoft(armRings, 18, true, 2, 2);

    // Armored Forearm Bracer + Hand + Thumb
    mTrim.addLoft([
      { x: pFo[0], y: pFo[1] - 0.06 * S, z: 0, rx: 0.062 * bulk * S, rz: 0.062 * bulk * S, weights: () => [bFo, 1] },
      { x: pHa[0], y: pHa[1] + 0.02 * S, z: 0, rx: 0.052 * bulk * S, rz: 0.052 * bulk * S, weights: () => [bFo, 0.4, bHa, 0.6] },
    ], 14, true);
    mSkin.addSphere(pHa[0], pHa[1] - 0.03 * S, 0.01 * S, 0.044 * bulk * S, 0.056 * S, 0.038 * bulk * S, 12, 10, bHa);
  }

  // 5. LEGS & SCULPTED XIANXIA ARMORED BOOTS
  for (const side of ['L', 'R']) {
    const bTh = B['Thigh_' + side], bSh = B['Shin_' + side], bFt = B['Foot_' + side];
    const pTh = W[bTh], pSh = W[bSh], pFt = W[bFt];
    const legRings = [];
    for (let i = 0; i <= 12; i++) {
      const t = i / 12;
      const y = pTh[1] + t * (pFt[1] - pTh[1]);
      const r = (0.088 * (1 - t * 0.35) + Math.sin(t * Math.PI) * 0.01) * bulk * S;
      legRings.push({
        x: pTh[0], y, z: t * 0.02 * S, rx: r, rz: r * 1.05,
        weights: () => {
          if (t < 0.5) { const w = smoothstep(0.3, 0.6, t); return [bTh, 1 - w, bSh, w]; }
          const w = smoothstep(0.8, 1.0, t); return [bSh, 1 - w, bFt, w];
        },
      });
    }
    mBoot.addLoft(legRings, 16, true, 1, 2);
    // Boot foot + golden shin trim
    mBoot.addSubdivBox(pFt[0], pFt[1] + 0.045 * S, pFt[2] + 0.06 * S, 0.11 * bulk * S, 0.085 * S, 0.24 * S, 0, 0, 0, bFt, 2, 2, 4, 0.85);
    mTrim.addTorus(pSh[0], pSh[1] - 0.08 * S, 0, 0.072 * bulk * S, 0.014 * S, 14, 6, Math.PI * 0.5, 0, 0, bSh);
  }

  // 6. FLOWING CELESTIAL SILK SCARF ARCHING OVER SHOULDERS (Chest -> BackRig)
  for (const sgn of [-1, 1]) {
    const scRings = [];
    for (let i = 0; i <= 12; i++) {
      const t = i / 12;
      const ang = t * Math.PI;
      const x = sgn * (0.16 + Math.sin(ang) * 0.24 + t * 0.12) * S;
      const y = pChest[1] + 0.14 * S + Math.sin(ang) * 0.16 * S - t * 0.62 * S;
      const z = -0.14 * S - Math.sin(t * 2.2) * 0.14 * S;
      scRings.push({ x, y, z, rx: 0.048 * S, rz: 0.014 * S, weights: () => [B.Chest, 1 - smoothstep(0.15, 0.7, t), B.BackRig, smoothstep(0.15, 0.7, t)] });
    }
    mScarf.addLoft(scRings, 10, true, 1, 3);
  }

  // 7. SECT-UNIQUE HIGH-POLY WEAPON (WeaponSocket) + BACK REGALIA (BackRig)
  const pWep = bW('WeaponSocket'), pBack = bW('BackRig');

  if (spec.id === 'kiem_ton') {
    // Held Xianxia Sword pointing forward (+Z) out of WeaponSocket
    mBlade.addXianxiaSword(pWep[0], pWep[1], pWep[2], Math.PI * 0.5, 0, 0, S * 1.08, B.WeaponSocket, mBlade, mTrim, mGlow);
    // Ancient Carved Sword Case (Kiếm Hạp) + 7 Radiating Spirit Flying Swords in Fan Halo on BackRig!
    mInner.addSubdivBox(pBack[0], pBack[1] + 0.04 * S, pBack[2] - 0.06 * S, 0.24 * S, 0.96 * S, 0.12 * S, 0, 0, 0.18, B.BackRig, 3, 8, 2);
    mTrim.addSubdivBox(pBack[0], pBack[1] + 0.44 * S, pBack[2] - 0.06 * S, 0.27 * S, 0.1 * S, 0.14 * S, 0, 0, 0.18, B.BackRig, 2, 2, 2);
    for (let k = -3; k <= 3; k++) {
      const a = k * 0.28;
      const fx = pBack[0] + Math.sin(a) * 0.62 * S;
      const fy = pBack[1] + 0.28 * S + Math.cos(a) * 0.34 * S;
      const fz = pBack[2] - 0.18 * S;
      mBlade.addXianxiaSword(fx, fy, fz, 0, 0, -a, S * 0.62, B.BackRig, mBlade, mTrim, k % 2 === 0 ? mGlow : mGlow2);
    }
  } else if (spec.id === 'luyen_hon') {
    // Towering Ten-Million Soul Banner Staff (Tôn Hồn Phiên) held cleanly to right flank so face stays 100% clear!
    mBoot.addSubdivBox(pWep[0] - 0.16 * S, pWep[1] + 0.45 * S, pWep[2] + 0.08 * S, 0.045 * S, 2.35 * S, 0.045 * S, 0.10, 0, -0.14, B.WeaponSocket, 2, 12, 2);
    mTrim.addSubdivBox(pWep[0] - 0.34 * S, pWep[1] + 1.48 * S, pWep[2] + 0.18 * S, 0.68 * S, 0.045 * S, 0.045 * S, 0, 0, 0, B.WeaponSocket, 4, 2, 2);
    mGlow.addSphere(pWep[0] - 0.28 * S, pWep[1] + 1.62 * S, pWep[2] + 0.20 * S, 0.13 * S, 0.15 * S, 0.13 * S, 16, 12, B.WeaponSocket);
    // Rippling Banner Cloth
    mInner.addSubdivBox(pWep[0] - 0.42 * S, pWep[1] + 0.92 * S, pWep[2] + 0.18 * S, 0.52 * S, 1.05 * S, 0.025 * S, 0.06, 0.15, 0, B.WeaponSocket, 4, 12, 1, 0.85);
    mGlow2.addSubdivBox(pWep[0] - 0.42 * S, pWep[1] + 0.92 * S, pWep[2] + 0.20 * S, 0.20 * S, 0.75 * S, 0.015 * S, 0.06, 0.15, 0, B.WeaponSocket, 2, 8, 1);
    // 4 Floating Spectral Soul Skulls + Halo behind BackRig
    mGlow.addTorus(pBack[0], pBack[1] + 0.22 * S, pBack[2] - 0.18 * S, 0.58 * S, 0.026 * S, 28, 10, 0, 0, 0, B.BackRig);
    for (let k = 0; k < 4; k++) {
      const a = (k / 4) * Math.PI * 2 + 0.4;
      mGlow.addSphere(pBack[0] + Math.cos(a) * 0.62 * S, pBack[1] + 0.22 * S + Math.sin(a) * 0.52 * S, pBack[2] - 0.18 * S, 0.095 * S, 0.11 * S, 0.095 * S, 14, 10, B.BackRig);
      mGlow2.addSphere(pBack[0] + Math.cos(a) * 0.62 * S, pBack[1] + 0.22 * S + Math.sin(a) * 0.52 * S, pBack[2] - 0.09 * S, 0.04 * S, 0.04 * S, 0.04 * S, 8, 6, B.BackRig);
    }
  } else if (spec.id === 'co_than') {
    // 3 Blazing Ancient God Forehead Star Crystals!
    for (const sx of [-0.042, 0, 0.042]) {
      mGlow2.addSphere(sx * S, headY + 0.048 * S, 0.125 * S, 0.022 * S, 0.022 * S, 0.015 * S, 10, 8, B.Head);
    }
    // Twin Massive Spiked Ancient God Gauntlets on BOTH Hands!
    for (const side of ['L', 'R']) {
      const bh = B['Hand_' + side], ph = W[bh];
      mBoot.addSubdivBox(ph[0], ph[1] - 0.02 * S, ph[2] + 0.02 * S, 0.22 * S, 0.28 * S, 0.22 * S, 0, 0, 0, bh, 3, 4, 3);
      mGlow.addTorus(ph[0], ph[1] + 0.04 * S, ph[2] + 0.02 * S, 0.14 * S, 0.024 * S, 18, 8, Math.PI * 0.5, 0, 0, bh);
      mGlow2.addSphere(ph[0], ph[1] - 0.06 * S, ph[2] + 0.12 * S, 0.065 * S, 0.065 * S, 0.065 * S, 12, 10, bh);
    }
    // Colossal Ancient God Star-Wheel Halo behind BackRig!
    mTrim.addTorus(pBack[0], pBack[1] + 0.28 * S, pBack[2] - 0.18 * S, 0.72 * S, 0.042 * S, 32, 10, 0, 0, 0, B.BackRig);
    mGlow.addTorus(pBack[0], pBack[1] + 0.28 * S, pBack[2] - 0.18 * S, 0.48 * S, 0.028 * S, 24, 8, 0, 0, 0, B.BackRig);
    for (let k = 0; k < 8; k++) {
      const a = (k / 8) * Math.PI * 2;
      mGlow2.addSubdivBox(pBack[0] + Math.cos(a) * 0.72 * S, pBack[1] + 0.28 * S + Math.sin(a) * 0.72 * S, pBack[2] - 0.18 * S, 0.06 * S, 0.24 * S, 0.04 * S, 0, 0, a - Math.PI * 0.5, B.BackRig, 2, 4, 1, 0.15);
    }
  } else if (spec.id === 'chu_tuoc') {
    // Blazing Vermilion Fire Seal + Concentric Flame Rings in WeaponSocket
    mGlow.addSphere(pWep[0], pWep[1] + 0.06 * S, pWep[2] + 0.12 * S, 0.11 * S, 0.11 * S, 0.11 * S, 16, 12, B.WeaponSocket);
    mGlow2.addTorus(pWep[0], pWep[1] + 0.06 * S, pWep[2] + 0.12 * S, 0.2 * S, 0.022 * S, 22, 8, 0.6, 0.4, 0, B.WeaponSocket);
    // Twin Massive Sculpted Feathered Vermilion Phoenix Flame Wings (14 curved feathers per wing!)
    for (const sgn of [-1, 1]) {
      // Main wing arch spar
      for (let f = 0; f < 14; f++) {
        const tf = f / 13;
        const spread = 0.24 + tf * 0.96;
        const yOff = 0.52 - Math.pow(tf - 0.25, 2) * 0.95;
        const fLen = (0.82 - tf * 0.36) * S;
        const rotZ = sgn * (-0.35 - tf * 1.15);
        const buck = f % 3 === 0 ? mGlow2 : mGlow;
        buck.addSubdivBox(
          pBack[0] + sgn * spread * S, pBack[1] + yOff * S, pBack[2] - (0.14 + tf * 0.18) * S,
          0.11 * S, fLen, 0.025 * S, 0.15, sgn * -0.25, rotZ, B.BackRig, 2, 6, 1, 0.15
        );
      }
    }
  } else if (spec.id === 'tuyet_vuc') {
    // Sculpted Glacial Crystal Frost Halberd in WeaponSocket
    mTrim.addSubdivBox(pWep[0], pWep[1] + 0.25 * S, pWep[2] + 0.12 * S, 0.036 * S, 2.05 * S, 0.036 * S, 0.25, 0, 0, B.WeaponSocket, 2, 10, 2);
    mGlow.addSubdivBox(pWep[0], pWep[1] + 1.32 * S, pWep[2] + 0.38 * S, 0.16 * S, 0.48 * S, 0.06 * S, 0.25, 0, 0, B.WeaponSocket, 3, 6, 2, 0.08);
    mGlow2.addSphere(pWep[0], pWep[1] + 1.08 * S, pWep[2] + 0.32 * S, 0.095 * S, 0.095 * S, 0.095 * S, 14, 10, B.WeaponSocket);
    // 6 Floating Hexagonal Glacial Ice Mirrors in Crescent Halo on BackRig!
    for (let k = 0; k < 6; k++) {
      const a = -1.25 + (k / 5) * 2.5;
      const mx = pBack[0] + Math.sin(a) * 0.78 * S;
      const my = pBack[1] + 0.22 * S + Math.cos(a) * 0.45 * S;
      const mz = pBack[2] - 0.18 * S;
      mGlow.addTorus(mx, my, mz, 0.16 * S, 0.022 * S, 6, 6, 0, 0, a, B.BackRig);
      mGlow2.addSubdivBox(mx, my, mz, 0.22 * S, 0.22 * S, 0.02 * S, 0, 0, a, B.BackRig, 2, 2, 1);
    }
  } else if (spec.id === 'cam_che') {
    // cam_che: Celestial Time-Clock Scepter in WeaponSocket + Colossal Bagua Wheel & 6 Talismans on BackRig!
    mBoot.addSubdivBox(pWep[0], pWep[1] + 0.2 * S, pWep[2] + 0.12 * S, 0.036 * S, 1.55 * S, 0.036 * S, 0.28, 0, 0, B.WeaponSocket, 2, 8, 2);
    mGlow.addTorus(pWep[0], pWep[1] + 0.98 * S, pWep[2] + 0.34 * S, 0.22 * S, 0.028 * S, 24, 8, 0.28, 0, 0, B.WeaponSocket);
    mGlow2.addSphere(pWep[0], pWep[1] + 0.98 * S, pWep[2] + 0.34 * S, 0.085 * S, 0.085 * S, 0.085 * S, 14, 10, B.WeaponSocket);
    // Colossal Bagua Halo Wheel
    mGlow.addTorus(pBack[0], pBack[1] + 0.26 * S, pBack[2] - 0.18 * S, 0.74 * S, 0.034 * S, 8, 8, 0, 0, 0, B.BackRig);
    mGlow2.addTorus(pBack[0], pBack[1] + 0.26 * S, pBack[2] - 0.18 * S, 0.52 * S, 0.022 * S, 28, 8, 0, 0, 0, B.BackRig);
    for (let k = 0; k < 6; k++) {
      const a = (k / 6) * Math.PI * 2;
      mGlow.addSubdivBox(pBack[0] + Math.cos(a) * 0.88 * S, pBack[1] + 0.26 * S + Math.sin(a) * 0.78 * S, pBack[2] - 0.14 * S, 0.11 * S, 0.28 * S, 0.018 * S, 0, 0, a * 0.25, B.BackRig, 2, 4, 1);
    }
  } else if (spec.id === 'npc_master') {
    // Tư Đồ Nam (Hồn Ảnh Lão Tổ): Tall Celestial Patriarch Crown + Floating Daoist Scroll + Twin Golden Soul Halos
    mTrim.addSubdivBox(0, headY + 0.24 * S, -0.01 * S, 0.09 * S, 0.22 * S, 0.09 * S, 0, 0, 0, B.Head, 2, 4, 2, 0.65);
    mGlow2.addTorus(0, headY + 0.26 * S, -0.01 * S, 0.11 * S, 0.014 * S, 18, 6, Math.PI * 0.5, 0, 0, B.Head);
    // Floating Glowing Jade Scroll held in hand
    mTrim.addSubdivBox(pWep[0], pWep[1] + 0.08 * S, pWep[2] + 0.16 * S, 0.34 * S, 0.42 * S, 0.024 * S, -0.35, 0.2, 0, B.WeaponSocket, 3, 5, 1);
    mGlow.addSubdivBox(pWep[0], pWep[1] + 0.08 * S, pWep[2] + 0.17 * S, 0.26 * S, 0.32 * S, 0.014 * S, -0.35, 0.2, 0, B.WeaponSocket, 2, 4, 1);
    // Double Concentric Elder Soul Halo on Back
    mGlow2.addTorus(pBack[0], pBack[1] + 0.32 * S, pBack[2] - 0.16 * S, 0.78 * S, 0.028 * S, 32, 8, 0, 0, 0, B.BackRig);
    mGlow.addTorus(pBack[0], pBack[1] + 0.32 * S, pBack[2] - 0.16 * S, 0.56 * S, 0.022 * S, 24, 8, 0, 0, 0, B.BackRig);
  } else if (spec.id === 'npc_blacksmith') {
    // Luyện Khí Tông Sư: Massive Molten Spirit Forging Hammer held outward on right flank so fierce face stays 100% clear!
    mBoot.addSubdivBox(pWep[0] - 0.18 * S, pWep[1] + 0.32 * S, pWep[2] + 0.08 * S, 0.055 * S, 1.38 * S, 0.055 * S, 0.15, 0, -0.22, B.WeaponSocket, 2, 8, 2);
    mBoot.addSubdivBox(pWep[0] - 0.34 * S, pWep[1] + 0.92 * S, pWep[2] + 0.20 * S, 0.46 * S, 0.28 * S, 0.28 * S, 0.15, 0, -0.22, B.WeaponSocket, 3, 3, 3);
    mGlow.addSubdivBox(pWep[0] - 0.34 * S, pWep[1] + 0.92 * S, pWep[2] + 0.20 * S, 0.50 * S, 0.12 * S, 0.30 * S, 0.15, 0, -0.22, B.WeaponSocket, 2, 2, 2);
    // Fiery Furnace Crucible Ring behind back
    mBoot.addTorus(pBack[0], pBack[1] + 0.22 * S, pBack[2] - 0.16 * S, 0.56 * S, 0.055 * S, 18, 8, 0, 0, 0, B.BackRig);
    mGlow.addSphere(pBack[0], pBack[1] + 0.22 * S, pBack[2] - 0.16 * S, 0.22 * S, 0.22 * S, 0.14 * S, 14, 10, B.BackRig);
  } else if (spec.id === 'npc_alchemist') {
    // Dược Tiên Lý Mộ Uyển: Glowing Jade Alchemy Gourd + Floating Emerald Spirit Lotus Ring!
    mGlow.addSphere(pWep[0], pWep[1] + 0.02 * S, pWep[2] + 0.18 * S, 0.16 * S, 0.20 * S, 0.16 * S, 14, 10, B.WeaponSocket);
    mGlow.addSphere(pWep[0], pWep[1] + 0.24 * S, pWep[2] + 0.18 * S, 0.11 * S, 0.13 * S, 0.11 * S, 12, 8, B.WeaponSocket);
    mTrim.addTorus(pWep[0], pWep[1] + 0.15 * S, pWep[2] + 0.18 * S, 0.11 * S, 0.02 * S, 16, 6, Math.PI * 0.5, 0, 0, B.WeaponSocket);
    for (let k = 0; k < 5; k++) {
      const a = (k / 5) * Math.PI * 2;
      mGlow2.addSphere(pBack[0] + Math.cos(a) * 0.62 * S, pBack[1] + 0.24 * S + Math.sin(a) * 0.48 * S, pBack[2] - 0.16 * S, 0.075 * S, 0.075 * S, 0.075 * S, 10, 8, B.BackRig);
    }
  } else if (spec.id === 'npc_auctioneer') {
    // Vạn Bảo Các Chủ: Winged Imperial Official Hat (Ô Sa Mão) + Glowing Jade Fan + 4 Orbiting Gold Ingots!
    mBoot.addSubdivBox(0, headY + 0.18 * S, -0.01 * S, 0.24 * S, 0.14 * S, 0.24 * S, 0, 0, 0, B.Head, 2, 2, 2, 0.85);
    mTrim.addSubdivBox(0, headY + 0.15 * S, -0.04 * S, 0.64 * S, 0.045 * S, 0.055 * S, 0, 0, 0, B.Head, 4, 2, 1);
    // Open Glowing Jade Folding Fan in hand
    for (let f = -3; f <= 3; f++) {
      mGlow.addSubdivBox(pWep[0] + f * 0.05 * S, pWep[1] + 0.18 * S, pWep[2] + 0.18 * S, 0.06 * S, 0.34 * S, 0.015 * S, -0.2, 0, -f * 0.18, B.WeaponSocket, 1, 3, 1, 1.35);
    }
    for (let k = 0; k < 4; k++) {
      const a = (k / 4) * Math.PI * 2 + 0.78;
      mTrim.addSubdivBox(pBack[0] + Math.cos(a) * 0.66 * S, pBack[1] + 0.24 * S + Math.sin(a) * 0.48 * S, pBack[2] - 0.14 * S, 0.20 * S, 0.11 * S, 0.12 * S, 0.2, a, 0, B.BackRig, 2, 2, 2, 1.3);
    }
  } else if (spec.id === 'npc_banker') {
    // Chu Tước Ngân Trang: Golden Spirit Abacus + Floating Spirit Stone Crystal Array!
    mTrim.addSubdivBox(pWep[0], pWep[1] + 0.10 * S, pWep[2] + 0.20 * S, 0.42 * S, 0.28 * S, 0.04 * S, -0.3, 0.15, 0, B.WeaponSocket, 3, 3, 1);
    mGlow2.addSubdivBox(pWep[0], pWep[1] + 0.10 * S, pWep[2] + 0.21 * S, 0.34 * S, 0.18 * S, 0.03 * S, -0.3, 0.15, 0, B.WeaponSocket, 4, 2, 1);
    // Floating Treasury Spirit Crystals behind back
    for (let k = -2; k <= 2; k++) {
      const a = k * 0.42;
      mGlow2.addSubdivBox(pBack[0] + Math.sin(a) * 0.68 * S, pBack[1] + 0.28 * S + Math.cos(a) * 0.34 * S, pBack[2] - 0.16 * S, 0.11 * S, 0.38 * S, 0.11 * S, 0, 0, -a, B.BackRig, 2, 4, 2, 0.12);
    }
  } else if (spec.id === 'npc_stable') {
    // Ngự Thú Chân Nhân: Horned Spirit-Beast Crown + Gnarled Emerald Beast-Orb Staff + Wild Fur Shoulders!
    for (const sx of [-1, 1]) {
      mTrim.addSubdivBox(sx * 0.15 * S, headY + 0.22 * S, 0.0, 0.045 * S, 0.32 * S, 0.045 * S, -0.15, 0, sx * -0.45, B.Head, 2, 5, 2, 0.15);
    }
    mBoot.addSubdivBox(pWep[0], pWep[1] + 0.42 * S, pWep[2] + 0.14 * S, 0.05 * S, 2.05 * S, 0.05 * S, 0.18, 0, 0, B.WeaponSocket, 2, 10, 2);
    mGlow.addSphere(pWep[0], pWep[1] + 1.48 * S, pWep[2] + 0.32 * S, 0.14 * S, 0.14 * S, 0.14 * S, 14, 10, B.WeaponSocket);
    mTrim.addTorus(pWep[0], pWep[1] + 1.48 * S, pWep[2] + 0.32 * S, 0.20 * S, 0.022 * S, 18, 6, 0.4, 0.3, 0, B.WeaponSocket);
  } else {
    // npc_merchant (Hắc Thị Thương Nhân): Wide Conical Bamboo/Shadow Hat (Đẩu Lạp!) + Hooked Ghost-Lantern Staff!
    const hatRings = [
      { x: 0, y: headY + 0.09 * S, z: 0, rx: 0.44 * S, rz: 0.44 * S, weights: () => [B.Head, 1] },
      { x: 0, y: headY + 0.19 * S, z: 0, rx: 0.24 * S, rz: 0.24 * S, weights: () => [B.Head, 1] },
      { x: 0, y: headY + 0.29 * S, z: 0, rx: 0.02 * S, rz: 0.02 * S, weights: () => [B.Head, 1] },
    ];
    mBoot.addLoft(hatRings, 24, true, 2, 1);
    mTrim.addTorus(0, headY + 0.10 * S, 0, 0.44 * S, 0.014 * S, 24, 6, Math.PI * 0.5, 0, 0, B.Head);
    // Hooked Ghost Lantern Staff
    mBoot.addSubdivBox(pWep[0], pWep[1] + 0.40 * S, pWep[2] + 0.16 * S, 0.04 * S, 1.92 * S, 0.04 * S, 0.2, 0, 0, B.WeaponSocket, 2, 8, 2);
    mTrim.addSubdivBox(pWep[0], pWep[1] + 1.32 * S, pWep[2] + 0.46 * S, 0.04 * S, 0.04 * S, 0.34 * S, 0, 0, 0, B.WeaponSocket, 2, 2, 3);
    mGlow.addSphere(pWep[0], pWep[1] + 1.14 * S, pWep[2] + 0.58 * S, 0.11 * S, 0.16 * S, 0.11 * S, 12, 8, B.WeaponSocket);
    mTrim.addTorus(pWep[0], pWep[1] + 1.14 * S, pWep[2] + 0.58 * S, 0.12 * S, 0.015 * S, 14, 6, Math.PI * 0.5, 0, 0, B.WeaponSocket);
  }

  return { materials, buckets, worldPos: W, scale: S };
}

// ============================================================================
// 9 CRISP SKELETAL ANIMATION CLIPS (Idle, Walk, Attack1/2/3, CastSkill, Dash, Meditate, Ride)
// ============================================================================
function buildAnimations(scale) {
  const mkClip = (name, duration, sampleCount, poseFn) => {
    const times = [];
    for (let i = 0; i < sampleCount; i++) times.push((i / (sampleCount - 1)) * duration);
    const tracks = new Map(); // `${boneIdx}_${path}` -> values[]
    for (let i = 0; i < sampleCount; i++) {
      const p = i / (sampleCount - 1);
      const pose = poseFn(p, p * Math.PI * 2);
      for (const [bName, tr] of Object.entries(pose)) {
        const bi = B[bName];
        if (bi === undefined) continue;
        if (tr.r) {
          const key = `${bi}_rotation`;
          if (!tracks.has(key)) tracks.set(key, { bone: bi, path: 'rotation', data: [] });
          tracks.get(key).data.push(...eulerXYZToQuat(tr.r[0], tr.r[1], tr.r[2]));
        }
        if (tr.t) {
          const key = `${bi}_translation`;
          if (!tracks.has(key)) tracks.set(key, { bone: bi, path: 'translation', data: [] });
          const base = BONE_DEFS[bi].pos;
          tracks.get(key).data.push((base[0] + tr.t[0]) * scale, (base[1] + tr.t[1]) * scale, (base[2] + tr.t[2]) * scale);
        }
      }
    }
    return { name, times, tracks: Array.from(tracks.values()) };
  };

  return [
    mkClip('Idle', 2.0, 17, (_, a) => ({
      Pelvis:     { t: [0, Math.sin(a) * 0.025, 0] },
      Spine:      { r: [Math.sin(a) * 0.03, 0, 0] },
      Chest:      { r: [Math.sin(a) * 0.04, 0, 0] },
      Head:       { r: [-Math.sin(a) * 0.03, Math.sin(a * 0.5) * 0.06, 0] },
      HairTail:   { r: [0.12 + Math.sin(a - 0.6) * 0.14, 0, Math.cos(a) * 0.06] },
      UpperArm_L: { r: [0.08, 0, 0.18 + Math.sin(a) * 0.05] },
      Forearm_L:  { r: [-0.25, 0, 0] },
      UpperArm_R: { r: [0.14, 0, -0.22 - Math.sin(a) * 0.05] },
      Forearm_R:  { r: [-0.35, 0, 0] },
      BackRig:    { r: [0, 0, Math.sin(a) * 0.04], t: [0, Math.sin(a - 0.5) * 0.04, 0] },
      RobeHem:    { r: [Math.sin(a - 0.8) * 0.05, 0, 0] },
    })),

    mkClip('Walk', 0.72, 17, (_, a) => {
      const s = Math.sin(a), c = Math.cos(a);
      return {
        Pelvis:     { t: [0, Math.abs(c) * 0.055 - 0.02, 0], r: [0.08, s * 0.1, 0] },
        Spine:      { r: [0.12, -s * 0.14, 0] },
        Chest:      { r: [0.06, -s * 0.12, 0] },
        Head:       { r: [-0.14, s * 0.12, 0] },
        HairTail:   { r: [0.42 + Math.abs(s) * 0.25, 0, s * 0.14] },
        Thigh_L:    { r: [-s * 0.68, 0, 0] },
        Shin_L:     { r: [Math.max(0, c) * 0.85 + 0.08, 0, 0] },
        Thigh_R:    { r: [s * 0.68, 0, 0] },
        Shin_R:     { r: [Math.max(0, -c) * 0.85 + 0.08, 0, 0] },
        UpperArm_L: { r: [s * 0.55, 0, 0.18] },
        Forearm_L:  { r: [-0.45 - Math.max(0, -s) * 0.3, 0, 0] },
        UpperArm_R: { r: [-s * 0.42 - 0.18, 0, -0.22] },
        Forearm_R:  { r: [-0.52, 0, 0] },
        BackRig:    { r: [0.18 + Math.abs(s) * 0.12, 0, 0] },
        RobeHem:    { r: [0.24 + Math.abs(s) * 0.18, 0, s * 0.08] },
      };
    }),

    // Sharp Right-to-Left Martial Sword Slash
    mkClip('Attack1', 0.42, 13, (p) => {
      const wind = p < 0.25 ? p / 0.25 : 1.0;
      const slash = p < 0.25 ? 0 : smoothstep(0.25, 0.62, p);
      const rec = smoothstep(0.7, 1.0, p);
      const twist = -0.65 * wind + 1.55 * slash - 0.9 * rec;
      return {
        Pelvis:     { r: [0.14 * (1 - rec), twist * 0.45, 0], t: [0, -0.06 * Math.sin(p * Math.PI), 0.12 * slash * (1 - rec)] },
        Spine:      { r: [0.18 * (1 - rec), twist * 0.55, 0] },
        Chest:      { r: [0.12 * (1 - rec), twist * 0.45, 0] },
        UpperArm_R: { r: [-1.15 * wind - 0.45 * slash + 1.6 * rec, 0.8 * slash - 0.8 * rec, -1.1 * wind + 1.85 * slash - 0.75 * rec] },
        Forearm_R:  { r: [-0.65 + 0.45 * slash, 0, 0] },
        WeaponSocket: { r: [0.55 * slash, 0, 0] },
        UpperArm_L: { r: [-0.45 * slash, 0, 0.65 * wind] },
        Forearm_L:  { r: [-0.8, 0, 0] },
        HairTail:   { r: [0.5 * slash, -twist * 0.4, 0] },
        BackRig:    { r: [0.15, -twist * 0.35, 0] },
      };
    }),

    // Sweeping Reverse Diagonal Uppercut Slash
    mkClip('Attack2', 0.42, 13, (p) => {
      const slash = smoothstep(0.18, 0.58, p);
      const rec = smoothstep(0.68, 1.0, p);
      const twist = 0.75 * (1 - slash) - 0.85 * slash + 0.85 * rec;
      return {
        Pelvis:     { r: [0.1, twist * 0.4, 0], t: [0, 0.05 * Math.sin(p * Math.PI), 0.1 * slash * (1 - rec)] },
        Spine:      { r: [-0.1 * slash, twist * 0.55, 0] },
        Chest:      { r: [-0.12 * slash, twist * 0.5, 0] },
        UpperArm_R: { r: [-0.3 - 1.65 * slash + 1.8 * rec, -0.7 * slash, 0.65 - 1.65 * slash + 0.8 * rec] },
        Forearm_R:  { r: [-0.45 * (1 - slash), 0, 0] },
        UpperArm_L: { r: [0.35 * slash, 0, 0.55] },
        HairTail:   { r: [0.45, twist * 0.4, 0] },
        BackRig:    { r: [0.2, twist * 0.3, 0] },
      };
    }),

    // Heroic Leaping Overhead Cleave Finisher
    mkClip('Attack3', 0.54, 15, (p) => {
      const rise = Math.sin(Math.min(1, p / 0.55) * Math.PI);
      const slam = smoothstep(0.38, 0.68, p);
      const rec = smoothstep(0.76, 1.0, p);
      return {
        Pelvis:     { t: [0, rise * 0.38 - 0.1 * slam * (1 - rec), 0.18 * slam * (1 - rec)], r: [-0.25 * rise + 0.45 * slam * (1 - rec), 0, 0] },
        Spine:      { r: [-0.22 * rise + 0.35 * slam * (1 - rec), 0, 0] },
        UpperArm_R: { r: [-2.6 * rise + 2.9 * slam * (1 - rec), 0, -0.25] },
        Forearm_R:  { r: [-0.45 * (1 - slam), 0, 0] },
        UpperArm_L: { r: [-2.2 * rise + 2.1 * slam * (1 - rec), 0, 0.35] },
        Thigh_L:    { r: [-0.55 * rise - 0.35 * slam * (1 - rec), 0, 0] },
        Shin_L:     { r: [0.8 * rise + 0.35 * slam * (1 - rec), 0, 0] },
        Thigh_R:    { r: [0.35 * rise, 0, 0] },
        HairTail:   { r: [0.75 * rise + 0.35 * slam, 0, 0] },
        BackRig:    { r: [-0.25 * rise + 0.35 * slam, 0, 0] },
      };
    }),

    // Martial Dao Hand-Seal Skill Cast
    mkClip('CastSkill', 0.65, 15, (p) => {
      const surge = Math.sin(p * Math.PI);
      return {
        Pelvis:     { t: [0, surge * 0.22, 0], r: [-0.14 * surge, 0, 0] },
        Spine:      { r: [-0.18 * surge, 0, 0] },
        Chest:      { r: [-0.14 * surge, 0, 0] },
        Head:       { r: [-0.18 * surge, 0, 0] },
        UpperArm_L: { r: [-1.45 * surge, 0.35 * surge, 0.55 * surge] },
        Forearm_L:  { r: [-0.65 * surge, 0, 0] },
        UpperArm_R: { r: [-2.15 * surge, -0.25 * surge, -0.45 * surge] },
        Forearm_R:  { r: [-0.25 * surge, 0, 0] },
        HairTail:   { r: [0.85 * surge, 0, 0] },
        BackRig:    { r: [-0.28 * surge, 0, 0], t: [0, 0.14 * surge, -0.08 * surge] },
        RobeHem:    { r: [0.35 * surge, 0, 0] },
      };
    }),

    // Súc Địa Thành Thốn / Aerodynamic Air-Step Dash
    mkClip('Dash', 0.45, 11, (p) => {
      const a = Math.sin(p * Math.PI);
      return {
        Pelvis:     { t: [0, 0.18 * a, 0], r: [0.48 * a, 0, 0] },
        Spine:      { r: [0.28 * a, 0, 0] },
        Head:       { r: [-0.45 * a, 0, 0] },
        Thigh_L:    { r: [-1.15 * a, 0, 0] },
        Shin_L:     { r: [1.35 * a, 0, 0] },
        Thigh_R:    { r: [0.65 * a, 0, 0] },
        Shin_R:     { r: [0.45 * a, 0, 0] },
        UpperArm_L: { r: [0.85 * a, 0, 0.35 * a] },
        UpperArm_R: { r: [0.75 * a, 0, -0.35 * a] },
        HairTail:   { r: [1.1 * a, 0, 0] },
        BackRig:    { r: [0.55 * a, 0, 0] },
        RobeHem:    { r: [0.75 * a, 0, 0] },
      };
    }),

    // Levitating Cross-Legged Lotus Meditation
    mkClip('Meditate', 2.0, 17, (_, a) => ({
      Pelvis:     { t: [0, 0.32 + Math.sin(a) * 0.08, 0] },
      Spine:      { r: [0.04, 0, 0] },
      Thigh_L:    { r: [-1.42, 0.55, 0.55] },
      Shin_L:     { r: [2.15, 0, -0.35] },
      Thigh_R:    { r: [-1.42, -0.55, -0.55] },
      Shin_R:     { r: [2.15, 0, 0.35] },
      UpperArm_L: { r: [-0.45, 0, 0.38] },
      Forearm_L:  { r: [-0.85, 0.35, 0] },
      UpperArm_R: { r: [-0.45, 0, -0.38] },
      Forearm_R:  { r: [-0.85, -0.35, 0] },
      BackRig:    { t: [0, Math.sin(a - 0.6) * 0.08, 0] },
      HairTail:   { r: [0.22 + Math.sin(a) * 0.1, 0, 0] },
    })),

    // Seated Riding Posture
    mkClip('Ride', 0.8, 13, (_, a) => ({
      Pelvis:     { t: [0, Math.sin(a) * 0.04, 0], r: [0.1, 0, 0] },
      Thigh_L:    { r: [-0.85, 0, 0.42] },
      Shin_L:     { r: [0.95, 0, 0] },
      Thigh_R:    { r: [-0.85, 0, -0.42] },
      Shin_R:     { r: [0.95, 0, 0] },
      UpperArm_L: { r: [-0.65, 0, 0.2] },
      Forearm_L:  { r: [-0.55, 0, 0] },
      UpperArm_R: { r: [-0.35, 0, -0.25] },
      Forearm_R:  { r: [-0.5, 0, 0] },
      HairTail:   { r: [0.55 + Math.sin(a) * 0.16, 0, 0] },
      BackRig:    { r: [0.22 + Math.sin(a) * 0.08, 0, 0] },
    })),
  ];
}

// ============================================================================
// STRICT GLTF 2.0 BINARY (.GLB) PACKER
// ============================================================================
function packGlb(spec, silkImgBytes) {
  const { materials, buckets, worldPos, scale } = buildSectCharacter(spec, silkImgBytes);
  const anims = buildAnimations(scale);

  const chunks = [];
  let byteOffset = 0;
  const bufferViews = [];
  const accessors = [];

  const pushBytes = (buf, target = undefined) => {
    const pad = (4 - (byteOffset % 4)) % 4;
    if (pad > 0) {
      chunks.push(Buffer.alloc(pad));
      byteOffset += pad;
    }
    const bvIdx = bufferViews.length;
    const bv = { buffer: 0, byteOffset, byteLength: buf.length };
    if (target !== undefined) bv.target = target;
    bufferViews.push(bv);
    chunks.push(buf);
    byteOffset += buf.length;
    return bvIdx;
  };

  const pushAccessor = (typedArr, componentType, type, target = undefined, computeBounds = false) => {
    const buf = Buffer.from(typedArr.buffer, typedArr.byteOffset, typedArr.byteLength);
    const bvIdx = pushBytes(buf, target);
    const numComp = type === 'SCALAR' ? 1 : type === 'VEC2' ? 2 : type === 'VEC3' ? 3 : type === 'VEC4' ? 4 : 16;
    const count = typedArr.length / numComp;
    const acc = { bufferView: bvIdx, componentType, count, type };
    if (computeBounds) {
      const mn = Array(numComp).fill(Infinity), mx = Array(numComp).fill(-Infinity);
      for (let i = 0; i < count; i++) {
        for (let k = 0; k < numComp; k++) {
          const v = typedArr[i * numComp + k];
          if (v < mn[k]) mn[k] = v;
          if (v > mx[k]) mx[k] = v;
        }
      }
      acc.min = mn;
      acc.max = mx;
    }
    const idx = accessors.length;
    accessors.push(acc);
    return idx;
  };

  // Optional embedded Nano Banana silk texture
  const images = [];
  const textures = [];
  const samplers = [];
  if (silkImgBytes) {
    const imgBv = pushBytes(silkImgBytes);
    images.push({ bufferView: imgBv, mimeType: 'image/jpeg' });
    samplers.push({ magFilter: 9729, minFilter: 9987, wrapS: 10497, wrapT: 10497 });
    textures.push({ sampler: 0, source: 0 });
  }

  // Build primitives for non-empty material buckets
  let totalTris = 0;
  let totalVerts = 0;
  const primitives = [];
  for (const b of buckets) {
    if (b.idx.length === 0) continue;
    totalTris += b.idx.length / 3;
    totalVerts += b.pos.length / 3;
    const posAcc = pushAccessor(new Float32Array(b.pos), 5126, 'VEC3', 34962, true);
    const nrmAcc = pushAccessor(new Float32Array(b.nrm), 5126, 'VEC3', 34962, false);
    const uvAcc  = pushAccessor(new Float32Array(b.uv),  5126, 'VEC2', 34962, false);
    const jntAcc = pushAccessor(new Uint16Array(b.jnt),  5123, 'VEC4', 34962, false);
    const wgtAcc = pushAccessor(new Float32Array(b.wgt), 5126, 'VEC4', 34962, false);
    const idxAcc = pushAccessor(new Uint32Array(b.idx),  5125, 'SCALAR', 34963, false);
    primitives.push({
      attributes: { POSITION: posAcc, NORMAL: nrmAcc, TEXCOORD_0: uvAcc, JOINTS_0: jntAcc, WEIGHTS_0: wgtAcc },
      indices: idxAcc,
      material: b.matIndex,
    });
  }

  // Inverse Bind Matrices (24 x MAT4 column-major)
  const ibm = new Float32Array(BONE_DEFS.length * 16);
  for (let i = 0; i < BONE_DEFS.length; i++) {
    const base = i * 16;
    ibm[base + 0] = 1; ibm[base + 5] = 1; ibm[base + 10] = 1; ibm[base + 15] = 1;
    ibm[base + 12] = -worldPos[i][0];
    ibm[base + 13] = -worldPos[i][1];
    ibm[base + 14] = -worldPos[i][2];
  }
  const ibmAcc = pushAccessor(ibm, 5126, 'MAT4', undefined, false);

  // Scene graph nodes: 0..23 are bones, 24 is SkinnedMesh node, 25 is CharacterRoot
  const nodes = [];
  for (let i = 0; i < BONE_DEFS.length; i++) {
    const bd = BONE_DEFS[i];
    const children = [];
    for (let j = 0; j < BONE_DEFS.length; j++) if (BONE_DEFS[j].parent === i) children.push(j);
    const nd = { name: bd.name, translation: bd.pos.map((v) => v * scale) };
    if (children.length > 0) nd.children = children;
    nodes.push(nd);
  }
  const meshNodeIdx = nodes.length;
  nodes.push({ name: `CultivatorMesh_${spec.id}`, mesh: 0, skin: 0 });
  const rootNodeIdx = nodes.length;
  nodes.push({ name: `Cultivator_${spec.id}`, children: [0, meshNodeIdx] });

  // glTF Animations
  const gltfAnims = [];
  for (const clip of anims) {
    const timeAcc = pushAccessor(new Float32Array(clip.times), 5126, 'SCALAR', undefined, true);
    const samplersArr = [];
    const channelsArr = [];
    for (const tr of clip.tracks) {
      const outAcc = pushAccessor(new Float32Array(tr.data), 5126, tr.path === 'rotation' ? 'VEC4' : 'VEC3', undefined, false);
      const sIdx = samplersArr.length;
      samplersArr.push({ input: timeAcc, interpolation: 'LINEAR', output: outAcc });
      channelsArr.push({ sampler: sIdx, target: { node: tr.bone, path: tr.path } });
    }
    gltfAnims.push({ name: clip.name, samplers: samplersArr, channels: channelsArr });
  }

  // Finalize BIN chunk (pad to 4 bytes)
  const binPad = (4 - (byteOffset % 4)) % 4;
  if (binPad > 0) { chunks.push(Buffer.alloc(binPad)); byteOffset += binPad; }
  const binBuffer = Buffer.concat(chunks);

  const gltf = {
    asset: { version: '2.0', generator: 'MaKiemLuc-HighPoly-RigBuilder-v4.2' },
    scene: 0,
    scenes: [{ name: 'MainScene', nodes: [rootNodeIdx] }],
    nodes,
    meshes: [{ name: `Mesh_${spec.id}`, primitives }],
    skins: [{ name: `Skeleton_${spec.id}`, inverseBindMatrices: ibmAcc, skeleton: 0, joints: BONE_DEFS.map((_, i) => i) }],
    materials,
    ...(images.length > 0 ? { images, samplers, textures } : {}),
    animations: gltfAnims,
    accessors,
    bufferViews,
    buffers: [{ byteLength: binBuffer.length }],
  };

  let jsonBuf = Buffer.from(JSON.stringify(gltf), 'utf8');
  const jsonPad = (4 - (jsonBuf.length % 4)) % 4;
  if (jsonPad > 0) jsonBuf = Buffer.concat([jsonBuf, Buffer.alloc(jsonPad, 0x20)]);

  const totalLength = 12 + 8 + jsonBuf.length + 8 + binBuffer.length;
  const header = Buffer.alloc(12);
  header.writeUInt32LE(0x46546c67, 0); // "glTF"
  header.writeUInt32LE(2, 4);
  header.writeUInt32LE(totalLength, 8);

  const jsonHdr = Buffer.alloc(8);
  jsonHdr.writeUInt32LE(jsonBuf.length, 0);
  jsonHdr.writeUInt32LE(0x4e4f534a, 4); // "JSON"

  const binHdr = Buffer.alloc(8);
  binHdr.writeUInt32LE(binBuffer.length, 0);
  binHdr.writeUInt32LE(0x004e4942, 4); // "BIN\0"

  return {
    glb: Buffer.concat([header, jsonHdr, jsonBuf, binHdr, binBuffer]),
    totalTris,
    totalVerts,
    animCount: gltfAnims.length,
    boneCount: BONE_DEFS.length,
  };
}

fs.mkdirSync(OUT_DIR, { recursive: true });
const silkBytes = fs.existsSync(SILK_TEX_PATH) ? fs.readFileSync(SILK_TEX_PATH) : null;
console.log(`Nano Banana silk PBR texture embedded: ${silkBytes ? `${silkBytes.length} bytes` : 'NONE (procedural color fallback)'}`);

for (const spec of SECT_SPECS) {
  const { glb, totalTris, totalVerts, animCount, boneCount } = packGlb(spec, silkBytes);
  const outPath = path.join(OUT_DIR, `char_${spec.id}.glb`);
  fs.writeFileSync(outPath, glb);
  console.log(`Built ${path.basename(outPath)} | ${(glb.length / 1024).toFixed(1)} KB | ${totalTris} tris | ${totalVerts} verts | ${boneCount} bones | ${animCount} anims`);
}
