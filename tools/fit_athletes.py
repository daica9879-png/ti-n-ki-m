"""Convert the two Tripo FBX exports to interchangeable Godot bodies.
python3 tools/fit_athletes.py MALE_FOLDER FEMALE_FOLDER OUTPUT_FOLDER
Requires Blender 4.3, NumPy, Pillow and SciPy.
"""
import io
import json
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np


def extract(folder, target, neck):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    source, = folder.glob("*.fbx")
    bpy.ops.import_scene.fbx(filepath=str(source))
    obj, = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    mesh = obj.data
    # Insert an actual horizontal loop, avoiding a jagged row of collapsed faces.
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.bisect_plane(bm, geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                           plane_co=(0,0,neck/1.88), plane_no=(0,0,1), dist=1e-6)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    mesh.calc_loop_triangles()
    uv = mesh.uv_layers.active.data
    weights = np.zeros((len(mesh.vertices), len(obj.vertex_groups)), 'f')
    for vert in mesh.vertices:
        for g in vert.groups:
            weights[vert.index, g.group] = g.weight
    # Preserve UV splits without duplicating every triangle corner.
    corners = [(mesh.loops[i].vertex_index, *uv[i].uv) for t in mesh.loop_triangles for i in t.loops]
    keys, tri = np.unique(corners, axis=0, return_inverse=True)
    ids = keys[:, 0].astype(int)
    pos = np.array([obj.matrix_world @ v.co for v in mesh.vertices], 'f')
    pos = pos[:, [0, 2, 1]] * [1.88, 1.88, -1.88]
    np.savez(target, v=pos[ids], uv=keys[:, 1:].astype('f'), tri=tri.reshape(-1, 3),
             weights=weights[ids], groups=[g.name.split(':')[-1] for g in obj.vertex_groups])


if __name__ == '__main__' and '--' in sys.argv:
    extract(Path(sys.argv[-3]), Path(sys.argv[-2]), float(sys.argv[-1]))


def textures(folder, male):
    from PIL import Image
    color, = folder.glob('*.fbm/*BaseColor.jpg')
    normal, = folder.glob('*.fbm/*Normal_Bake.jpg')
    if male:
        rough, = folder.glob('*.fbm/*roughness.jpg')
        metal, = folder.glob('*.fbm/*metallic.jpg')
        g, b = [Image.open(p).convert('L') for p in (rough, metal)]
        packed = Image.merge('RGB', (Image.new('L', g.size, 255), g, b))
    else:
        packed = Image.new('RGB', (8, 8), (255, 160, 0))
    buf = io.BytesIO()
    packed.save(buf, 'JPEG', quality=92, subsampling=0)
    return [color.read_bytes(), buf.getvalue(), normal.read_bytes()]


def fit(folder, target, data, male):
    from scipy.spatial import cKDTree
    from split_cultivator import fade, write_parts
    template = Path(__file__).resolve().parents[1]/'assets/models/cultivators/kiem_tu.glb'
    raw = template.read_bytes()
    size, = struct.unpack_from('<I', raw, 12)
    doc = json.loads(raw[20:20+size])
    buf = doc['bufferViews'][doc['accessors'][0]['bufferView']]
    binds = np.frombuffer(raw, 'f', 31*16, size+28+buf['byteOffset']).reshape(31,16)
    names = [doc['nodes'][i]['name'] for i in doc['skins'][0]['joints']]
    v, tri, uv = data['v'], data['tri'], data['uv']
    uv[:, 1] = 1-uv[:, 1]
    influence = np.zeros((len(v), 31), 'f')
    mapping = {'Spine1':'Chest', 'Spine2':'UpperChest', 'Spine':'Spine', 'Hips':'Hips',
               'Head':'Head', 'Neck':'Neck'}
    for side in ['Left','Right']:
        for src, dst in [('UpLeg','UpperLeg'), ('Leg','LowerLeg'), ('ToeBase','Toes'),
                         ('Arm','UpperArm'), ('ForeArm','LowerArm'), ('Foot','Foot'),
                         ('Shoulder','Shoulder'), ('Hand','Hand')]:
            mapping[side+src] = side+dst
    for i, key in enumerate(data['groups']):
        if 'Hand' in key:
            key = key.split('Hand')[0]+'Hand'
        influence[:, names.index(mapping[key])] += data['weights'][:, i]
    ok = influence.sum(1) > .001
    influence[~ok] = influence[ok][cKDTree(v[ok]).query(v[~ok])[1]]
    x, y, z = v.T
    arms = influence[:, 8:15].sum(1)-influence[:, 11]
    # Bring the A pose wrists in line with the game grip sockets.
    x -= np.sign(x)*arms*np.interp(y, [.77,.97,1.2,1.44], [.15,.114,.033 if male else .014,0])
    z += np.interp(y, [0,.11,.55,1,1.44,1.60], [.04,.04,.012,0,.035,.035])
    neck = 1.566 if male else 1.554
    y[:] = np.interp(y, [0,.115,.55,1,1.44,neck,1.835], [0,.08,.46,.875,1.42,1.585,1.855])
    # Both halves share the same neck ring and blend weights as the robes.
    head = y[tri].mean(1) > 1.585
    ids = np.unique(v, axis=0, return_inverse=True)[1].ravel()
    seam = np.isin(ids, np.intersect1d(ids[tri[head]], ids[tri[~head]]))
    angle = np.arctan2(z-.003, x)
    t = fade(1-abs(y-1.585)/.048)*fade((.069-z)/.025)
    t[seam] = 1
    x += t*(.063*np.cos(angle)-x)
    z += t*(.013+.066*np.sin(angle)-z)
    y[seam] = 1.585
    influence[seam] = 0
    influence[seam, 6] = .85
    influence[seam, 4] = .15
    joints = np.argsort(-influence, axis=1)[:, :4].astype('B')
    weights = np.take_along_axis(influence, joints, axis=1)
    weights /= weights.sum(1, keepdims=True)
    normals = np.zeros_like(v)
    a, b, c = v[tri].transpose(1,0,2)
    np.add.at(normals, ids[tri], np.cross(b-a, c-a)[:, None, :])
    normals = normals[ids]
    normals /= np.maximum(1e-10, np.linalg.norm(normals, axis=1, keepdims=True))
    # Bare legs must follow knees rather than the secondary cloth joints.
    lower = y[tri].mean(1) < .86
    mat = doc['materials'][0]
    mat['name'] = target.stem
    mat['pbrMetallicRoughness']['baseColorFactor'] = [.69,.69,.69,1]
    mat['normalTexture']['scale'] = .36
    for im, tag in zip(doc['images'], ['color','rm','normal']):
        im.update(name=target.stem+'_'+tag+'.jpg', mimeType='image/jpeg')
    write_parts(target, doc, binds, textures(folder, male), v.astype('f'), normals.astype('f'),
                uv, joints, weights, tri, head, lower)


if __name__ == '__main__' and '--' not in sys.argv:
    man, woman, out = map(Path, sys.argv[1:])
    with tempfile.TemporaryDirectory() as tmp:
        for folder, key in [(man, 'base_nam'), (woman, 'base_nu')]:
            cache = Path(tmp)/'mesh.npz'
            subprocess.run(['blender', '-b', '--python-exit-code', '1', '-P', __file__,
                            '--', folder.resolve(), cache, '1.566' if folder == man else '1.554'], check=True)
            with np.load(cache) as mesh:
                fit(folder, out/(key+'.glb'), mesh, folder == man)
