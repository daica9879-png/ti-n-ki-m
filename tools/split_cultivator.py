"""Convert the fitted 23-joint GLBs from 7edd808 to separate head and outfit parts.
Run with Python + NumPy + SciPy, passing the original folder and output folder.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components

# Neck height, neck centre, bottom of the cloth region (above the boots).
PROFILES = {
    "kiem_tu": (1.593, .002, -.036, .145),
    "chuong_tu": (1.586, .0, -.012, .48),
    "khong_gian_tu": (1.591, .018, .018, .21),
    "phap_tu": (1.589, .006, -.033, .09),
    "dan_tran_tu": (1.565, .003, .028, .34),
    "the_tu_co_than": (1.597, .006, .015, .4),
    "the_tu_thien_loi": (1.608, .0, .034, .38),
}


def fade(x):
    x = np.clip(x, 0, 1)
    return x*x*(3-2*x)


def split(path, target):
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20+size])
    assert len(doc["skins"][0]["joints"]) == 23
    src = raw[28+size:]

    def view(i):
        b = doc["bufferViews"][i]
        return src[b["byteOffset"]:b["byteOffset"]+b["byteLength"]]

    def array(i):
        c = doc["accessors"][i]
        return np.frombuffer(view(c["bufferView"]), {5126:"f",5121:"B",5125:"I"}[c["componentType"]]).reshape(c["count"], -1).copy()

    ibm, v, normals, uv, joints, weights, indices = map(array, range(7))
    images = [view(im["bufferView"]) for im in doc["images"]]
    tri = indices.reshape(-1, 3)
    neck, cx, cz, bottom = PROFILES[path.stem]
    x, y, z = v.T
    # Cut below the chin. Keep separate ornaments on the shoulders, even
    # when they rise above the cut, by flooding from the crown across UV seams.
    _, ids = np.unique(v, axis=0, return_inverse=True)
    ids = ids.ravel()
    upper = (y[tri].mean(1) > neck) & (abs(x[tri].mean(1)-cx) < .144)
    if path.stem in ("kiem_tu", "chuong_tu"):
        upper &= z[tri].mean(1) > -.12
    edges = ids[tri[upper]]
    graph = csr_matrix((np.ones(edges.size), (edges.ravel(), np.roll(edges, 1, 1).ravel())), shape=(ids.max()+1,)*2)
    _, labels = connected_components(graph, directed=False)
    head = upper & np.isin(labels[ids[tri[:,0]]], np.unique(labels[ids[y > 1.73]]))
    # Fit both sides of the cut to the same elliptical seam. Preserve UVs.
    border = np.intersect1d(ids[tri[head]], ids[tri[~head]])
    seam = np.isin(ids, border)
    r = np.hypot(x-cx, z-cz)
    amount = fade(1-abs(y-neck)/.062)*fade((.15-r)/.046)
    amount[seam] = 1
    angle = np.arctan2(z-cz, x-cx)
    x += amount*(.063*np.cos(angle)-x)
    z += amount*(.013+.066*np.sin(angle)-z)
    y += amount*(1.585-neck)
    y[seam] = 1.585
    joints[seam] = [6,4,0,0]
    weights[seam] = [.85,.15,0,0]

    # Front and rear cloth on both sides, each with a separate hem pivot.
    skin = doc["skins"][0]
    nodes = doc["nodes"]
    binds = list(ibm)
    influence = np.zeros((len(v),31), "f")
    np.add.at(influence, (np.arange(len(v))[:,None], joints), weights)
    legs = influence[:,15:23].sum(axis=1)
    cloth = .76*fade((.94-y)/.27)*fade((y-bottom+.035)/.135)*legs
    cloth *= 1-.45*fade((abs(x)-.14)/.09)
    influence[:,15:23] *= (1-cloth/np.maximum(legs, 1e-6))[:,None]
    for front in [1,-1]:
        for side in [1,-1]:
            name = ("Front" if front==1 else "Back") + ("L" if side==1 else "R")
            idx = len(nodes)
            nodes[1]["children"].append(idx)
            pos = [.09*side, .90, .08*front]
            share = cloth*fade(.5+front*z/.14)*fade(.5+side*x/.25)
            for lower in [False, True]:
                joint = len(binds)
                skin["joints"].append(len(nodes))
                node = dict(name=("Hem" if lower else "Drape")+name)
                if lower:
                    pos[1] -= .34
                    node["translation"] = [0,-.34,0]
                else:
                    node["translation"] = [pos[0],0,pos[2]]
                    node["children"] = [idx+1]
                nodes.append(node)
                bind = np.eye(4,dtype="f")
                bind[3,:3] = -np.array(pos)
                binds.append(bind.ravel())
                blend = fade((.68-y)/.24)
                influence[:,joint] = share*(blend if lower else 1-blend)
    joints = np.argsort(-influence,axis=1)[:,:4].astype("B")
    weights = np.take_along_axis(influence,joints,axis=1)
    weights /= weights.sum(1,keepdims=True)
    assert np.isfinite(weights).all()

    skirt = (y[tri].mean(1)<.87) & (y[tri].mean(1)>bottom) & (legs[tri].mean(1)>.25)
    write_parts(target, doc, binds, images, v, normals, uv, joints, weights, tri, head, skirt)
    print(path.stem,head.sum(),skirt.sum(),len(border))


def write_parts(target, doc, binds, images, v, normals, uv, joints, weights, tri, head, skirt):
    nodes, skin = doc["nodes"], doc["skins"][0]
    add_nodes = len(doc["meshes"]) == 1
    data = bytearray()
    doc["accessors"], doc["bufferViews"], doc["meshes"] = [], [], []

    def add(buf):
        data.extend(bytes(-len(data)%4))
        doc["bufferViews"].append(dict(buffer=0,byteOffset=len(data),byteLength=len(buf)))
        data.extend(buf)
        return len(doc["bufferViews"])-1

    def acc(arr, typ, code=5126, **props):
        doc["accessors"].append(dict(bufferView=add(arr.tobytes()), count=len(arr), componentType=code, type=typ, **props))
        return len(doc["accessors"])-1

    skin["inverseBindMatrices"] = acc(np.array(binds),"MAT4")
    for name, mask in [("BodyMesh",~(head|skirt)),("HeadMesh",head),("HemMesh",skirt)]:
        subset, faces = np.unique(tri[mask],return_inverse=True)
        p = v[subset]
        attrs = dict(POSITION=acc(p,"VEC3",min=p.min(0).tolist(),max=p.max(0).tolist()),
                     NORMAL=acc(normals[subset],"VEC3"), TEXCOORD_0=acc(uv[subset],"VEC2"),
                     JOINTS_0=acc(joints[subset],"VEC4",5121), WEIGHTS_0=acc(weights[subset],"VEC4"))
        if name!="BodyMesh" and add_nodes:
            nodes[24]["children"].append(len(nodes))
            nodes.append(dict(name=name,mesh=len(doc["meshes"]),skin=0))
        doc["meshes"].append(dict(name=name,primitives=[dict(attributes=attrs,material=0,indices=acc(faces.ravel().astype("I"),"SCALAR",5125))]))
    for im, buf in zip(doc["images"],images):
        im["bufferView"] = add(buf)
    data.extend(bytes(-len(data)%4))
    doc["buffers"] = [dict(byteLength=len(data))]
    js = json.dumps(doc,separators=(",",":")).encode()
    js += b" "*(-len(js)%4)
    target.write_bytes(struct.pack("<4sIII4s",b"glTF",2,len(js)+len(data)+28,len(js),b"JSON")+js+struct.pack("<I4s",len(data),b"BIN\0")+data)


if __name__=="__main__":
    for key in PROFILES:
        split(Path(sys.argv[1])/(key+".glb"), Path(sys.argv[2])/(key+".glb"))
