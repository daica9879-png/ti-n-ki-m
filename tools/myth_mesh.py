"""Small glTF writer for joint-local meshes. Y up and +Z forward.
Parametric surfaces duplicate the seam; planar pieces have one UV chart per face.
"""
import io, json, math, struct
from pathlib import Path
import numpy as np
from PIL import Image
from bake_micro_pbr_textures import OUT

ROOT = OUT.parents[2]
V = np.asarray
PI = math.pi

class Sculpt:
    def __init__(self, skin):
        self.skin = skin
        self.parts = {}
        self.joint("body")

    def joint(self,name,p=(0,0,0)):
        self.key = name
        self.parts.setdefault(name,(V(p,float),[]))

    def surface(self,points,uv,indices,tint):
        pos,blocks = self.parts[self.key]
        p = V(points,float)-pos
        f = V(indices,int)
        normals = np.zeros_like(p)
        fn = np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])
        keep = np.linalg.norm(fn,axis=1)>1e-10
        f,fn = f[keep],fn[keep]
        for k in range(3):
            np.add.at(normals,f[:,k],fn)
        normals /= np.maximum(np.linalg.norm(normals,axis=1,keepdims=True),1e-9)
        valid,ix = np.unique(f.ravel(),return_inverse=True)
        rgb = V(list(bytes.fromhex(tint)))/255
        blocks.append((p[valid],normals[valid],V(uv)[valid],np.tile(rgb**2.2,(len(valid),1)),ix.reshape(-1,3)))

    def oval(self,c,r,tint="ffffff",n=12,m=7,tilt=0):
        verts,uv,faces = [],[],[]
        for j in range(m+1):
            lat = PI*(j/m-.5)
            for i in range(n+1):
                t = 2*PI*i/n
                x,y,z = V(r)*[math.cos(t)*math.cos(lat),math.sin(lat),math.sin(t)*math.cos(lat)]
                verts.append(V(c)+[x,y*math.cos(tilt)-z*math.sin(tilt),y*math.sin(tilt)+z*math.cos(tilt)])
                uv.append([i/n,1-j/m])
                if j<m and i<n:
                    a = j*(n+1)+i
                    faces.extend([[a,a+n+1,a+1],[a+1,a+n+1,a+n+2]])
        self.surface(verts,uv,faces,tint)

    def rod(self,a,b,r,s,tint="ffffff",n=9):
        axis = V(b)-V(a)
        axis = axis/np.linalg.norm(axis)
        u = np.cross(axis,[1,0,0] if abs(axis[0])<.8 else [0,1,0])
        u /= np.linalg.norm(u)
        v = np.cross(axis,u)
        ring = [math.cos(2*PI*i/n)*u+math.sin(2*PI*i/n)*v for i in range(n+1)]
        p = [V(c)+max(rad,.0001)*d for c,rad in [(a,r),(b,s)] for d in ring]
        faces = []
        for i in range(n):
            faces.extend([[i,i+1,i+n+1],[i+1,i+n+2,i+n+1]])
        self.surface(p,[(i/n,j) for j in (1,0) for i in range(n+1)],faces,tint)
        for j,c in enumerate([a,b]):
            idx = [[0,i+1,i+2] if j else [0,i+2,i+1] for i in range(n)]
            self.surface([c]+p[j*(n+1):(j+1)*(n+1)],[[.5,.5]]+[[.5+.5*d@u,.5+.5*d@v] for d in ring],idx,tint)

    def box(self,c,size,tint="ffffff"):
        for i in range(3):
            for side in [-1,1]:
                p = [V(c)+np.roll([side,u,v*side],i)*V(size)/2 for u,v in [(-1,-1),(1,-1),(1,1),(-1,1)]]
                self.surface(p,[[0,1],[1,1],[1,0],[0,0]],[[0,1,2],[0,2,3]],tint)

    def save(self,folder,name):
        path = ROOT/'assets/models'/folder/(name+'.glb')
        path.parent.mkdir(parents=True,exist_ok=True)
        data = bytearray()
        doc = dict(asset={'version':'2.0'},scene=0,scenes=[dict(nodes=[])],nodes=[],meshes=[],images=[],textures=[],accessors=[],bufferViews=[])
        def view(blob):
            doc['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=len(blob)))
            data.extend(blob)
            data.extend(bytes(-len(data)%4))
            return len(doc['bufferViews'])-1
        def acc(a):
            a = a.astype('<u2' if a.shape[1]==1 else '<f4')
            doc['accessors'].append(dict(bufferView=view(a.tobytes()),componentType=5123 if a.shape[1]==1 else 5126,
                type={1:'SCALAR',2:'VEC2',3:'VEC3'}[a.shape[1]],count=len(a),min=a.min(0).tolist(),max=a.max(0).tolist()))
            return len(doc['accessors'])-1
        for i,suffix in enumerate(['albedo','normal','roughness','emissive']):
            im = Image.open(OUT/f'{self.skin}_{suffix}.png')
            if i==2:
                im = Image.merge('RGB',(Image.new('L',im.size,255),im,Image.new('L',im.size,255)))
            stream = io.BytesIO()
            im.save(stream,format='PNG')
            doc['images'].append(dict(bufferView=view(stream.getvalue()),mimeType='image/png'))
            doc['textures'].append(dict(source=i))
        doc['materials']=[dict(name=self.skin,doubleSided=True,alphaMode='MASK' if self.skin.endswith('_card') else 'OPAQUE',
            pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicRoughnessTexture=dict(index=2),metallicFactor=.61 if self.skin in ('aged_bronze','forge_iron') else .07),
            normalTexture=dict(index=1,scale=.66),emissiveTexture=dict(index=3),emissiveFactor=[.74]*3)]
        foot = min((blk[0][:,1]+pivot[1]).min() for pivot,blocks in self.parts.values() for blk in blocks)
        total = 0
        for part,(pivot,blocks) in self.parts.items():
            if not blocks:
                continue
            i = len(doc['nodes'])
            doc['nodes'].append(dict(name=part,mesh=i,translation=(pivot-[0,foot,0]).tolist()))
            doc['scenes'][0]['nodes'].append(i)
            attrs = {k:acc(np.vstack(items)) for k,items in zip(['POSITION','NORMAL','TEXCOORD_0','COLOR_0'],zip(*blocks))}
            base = 0
            faces = []
            for block in blocks:
                faces.append(block[-1]+base)
                base += len(block[0])
            tri = np.vstack(faces)
            total += len(tri)
            doc['meshes'].append(dict(name=part,primitives=[dict(attributes=attrs,indices=acc(tri.reshape(-1,1)),material=0)]))
        doc['buffers']=[dict(byteLength=len(data))]
        js = json.dumps(doc,separators=(',',':')).encode()
        js += b' '*(-len(js)%4)
        path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(data),len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data)
        assert path.stat().st_size<8000000
        print(name,total,self.skin,path.stat().st_size,flush=True)
        return total
