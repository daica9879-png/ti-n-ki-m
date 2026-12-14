"""Export intact Tripo bodies. Run with python3 tools/fit_athletes.py MALE_DIR FEMALE_DIR OUTPUT_DIR."""
import io
import json
from pathlib import Path
import struct
import subprocess
import sys
import tempfile


def export(folder, target):
    import bpy
    from mathutils import Matrix
    bpy.ops.wm.read_factory_settings(use_empty=True)
    source, = folder.glob("*.fbx")
    bpy.ops.import_scene.fbx(filepath=str(source))
    obj, = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    rig = obj.find_armature()
    obj.name = "BodyMesh"
    obj.data.name = "BodyMesh"
    # Only change units. Keep joint locations, local axes, fingers and skin.
    scale = Matrix.Scale(1.88, 4)
    for item in (obj, rig):
        item.data.transform(scale)
        item.location *= 1.88
    aliases = {'Spine1':'Chest', 'Spine2':'UpperChest'}
    for side in ['Left', 'Right']:
        for old, new in [('UpLeg','UpperLeg'), ('Leg','LowerLeg'), ('ToeBase','Toes'),
                         ('Arm','UpperArm'), ('ForeArm','LowerArm')]:
            aliases[side+old] = side+new
    for bone in rig.data.bones:
        key = bone.name.split(':')[-1]
        bone.name = aliases.get(key, key)
    # The male FBX has unweighted vertices on the head.
    for v in obj.data.vertices:
        if not any(g.weight > 0 for g in v.groups):
            assert v.co.z > 1.62
            obj.vertex_groups['Head'].add([v.index], 1.0, 'REPLACE')
    assert all(g.name in rig.data.bones for g in obj.vertex_groups)
    bpy.ops.export_scene.gltf(filepath=str(target), export_format='GLB', export_animations=False,
                              export_materials='NONE', export_texcoords=True, export_skins=True,
                              export_influence_nb=8)


def embed(folder, source, target):
    from PIL import Image
    color, = folder.glob('*.fbm/*BaseColor.jpg')
    normal, = folder.glob('*.fbm/*Normal_Bake.jpg')
    rough = next(folder.glob('*.fbm/*roughness.jpg'), None)
    if rough:
        metal, = folder.glob('*.fbm/*metallic.jpg')
        g, b = [Image.open(p).convert('L') for p in (rough, metal)]
        packed = Image.merge('RGB', (Image.new('L', g.size, 255), g, b))
    else:
        packed = Image.new('RGB', (8, 8), (255, 160, 0))
    buf = io.BytesIO()
    packed.save(buf, 'JPEG', quality=92, subsampling=0)
    raw = source.read_bytes()
    size, = struct.unpack_from('<I', raw, 12)
    doc = json.loads(raw[20:20+size])
    data = bytearray(raw[28+size:])
    prim, = doc['meshes'][0]['primitives']
    assert {'TEXCOORD_0','JOINTS_0','WEIGHTS_0'} <= prim['attributes'].keys()
    prim['material'] = 0
    doc['images'], doc['textures'] = [], []
    for blob in (color.read_bytes(), buf.getvalue(), normal.read_bytes()):
        doc['textures'].append(dict(source=len(doc['images'])))
        doc['images'].append(dict(bufferView=len(doc['bufferViews']), mimeType='image/jpeg'))
        doc['bufferViews'].append(dict(buffer=0, byteOffset=len(data), byteLength=len(blob)))
        data.extend(blob)
        data.extend(bytes(-len(data)%4))
    doc['materials'] = [dict(name=target.stem, normalTexture=dict(index=2, scale=.36),
        pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), baseColorFactor=[.69,.69,.69,1],
                                  metallicRoughnessTexture=dict(index=1), metallicFactor=.55))]
    doc['buffers'][0]['byteLength'] = len(data)
    js = json.dumps(doc, separators=(',', ':')).encode()
    js += b' '*(-len(js)%4)
    target.write_bytes(struct.pack('<4sIII4s', b'glTF', 2, len(js)+len(data)+28, len(js), b'JSON')
                       + js + struct.pack('<I4s', len(data), b'BIN\0') + data)


if __name__ == '__main__':
    if '--' in sys.argv:
        export(*map(Path, sys.argv[-2:]))
    else:
        man, woman, out = map(Path, sys.argv[1:])
        with tempfile.TemporaryDirectory() as tmp:
            for folder, key in [(man, 'base_nam'), (woman, 'base_nu')]:
                cache = Path(tmp)/'mesh.glb'
                subprocess.run(['blender', '-b', '--python-exit-code', '1', '-P', __file__,
                                '--', folder.resolve(), cache], check=True)
                embed(folder, cache, out/(key+'.glb'))
