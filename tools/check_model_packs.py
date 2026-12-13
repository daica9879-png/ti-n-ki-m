"""Check embedded textures, mesh UVs and accessory names before shipping a pack."""
import io
import json
from pathlib import Path
import struct
import re
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
PARTS = {
    "bell_house": {"eaves", "bell"},
    "waterwheel": {"wheel"},
    "phoenix_forge": {"plume", "ember"},
    "anvil": {"hammer", "ingots"},
    "pier": {"pilings", "mooring"},
    "soul_ferry": {"canopy", "oar", "lamps"},
    **{key+"_lamp": {"cage", "wick"} for key in ("jade", "fire", "spirit")}
}

LAKE = {
    "moon_roof": {"finial"} | {f"{part}_{i}" for part in ("tile", "hip") for i in range(6)},
    "vermilion_frame": {f"pillar_{i}" for i in range(6)} | {f"rail_{i}" for i in (1,2,4,5)},
    "old_pine": {"body"} | {f"bud_{i}" for i in range(1,41)},
    **{key: {"body"} for key in ("plinth","sedge","leaf_spray","schist_0","schist_1","schist_2")}
}

def verify(file):
    raw = file.read_bytes()
    magic, version, length, n, chunk = struct.unpack_from("<4sIII4s", raw)
    if (magic,version,length,chunk)!=(b"glTF",2,len(raw),b"JSON") or length >= 8000000:
        raise ValueError("invalid GLB header or excessive file size")
    gltf = json.loads(raw[20:20+n])
    nodes = {p["name"] for p in gltf["nodes"] if "mesh" in p}
    if file.parent.name=="lake" and LAKE[file.stem] - nodes:
        raise ValueError(f"missing garden parts {LAKE[file.stem] - nodes}")
    if file.parent.name=="crossings":
        missing = (PARTS[file.stem] | {"body"}) - nodes
        if missing:
            raise ValueError(f"missing accessory {missing}")
    for mesh in gltf["meshes"]:
        for p in mesh["primitives"]:
            uv = gltf["accessors"][p["attributes"]["TEXCOORD_0"]]
            if any(a>=b for a,b in zip(uv["min"],uv["max"])):
                raise ValueError("degenerate UVs")
    for mat in gltf["materials"]:
        pbr = mat["pbrMetallicRoughness"]
        slots = [pbr["baseColorTexture"],mat["normalTexture"],pbr["metallicRoughnessTexture"],mat["emissiveTexture"]]
        images = [gltf["textures"][slot["index"]]["source"] for slot in slots]
        if len(set(images))!=4:
            raise ValueError("expected four independent PBR maps")
        for index,layer in zip(images,("albedo","normal","roughness","emissive")):
            view = gltf["bufferViews"][gltf["images"][index]["bufferView"]]
            start = 28+n+view.get("byteOffset",0)
            source = ROOT/"assets/textures/pbr_details"/(mat["name"]+"_"+layer+".png")
            with Image.open(io.BytesIO(raw[start:start+view["byteLength"]])) as embedded, Image.open(source) as original:
                pixels = embedded.getchannel("G") if layer=="roughness" else embedded
                if pixels.size!=(512,512) or pixels.tobytes()!=original.tobytes():
                    raise ValueError(f"incorrect embedded {layer}")

if __name__=="__main__":
    decor = json.loads((ROOT/"data/decor.json").read_text(encoding="utf8"))
    expected = {v for kit in decor["crossings"].values() for v in kit.values()}
    if expected!=set(PARTS):
        raise ValueError("incomplete crossing manifest")
    catalog = (ROOT/"world/data/model_catalog.gd").read_text(encoding="utf8")
    inventories = {
        "beasts": set(re.findall(r'res://assets/models/beasts/(\w+)\.glb', catalog)),
        "details": {Path(cfg["file"]).stem for cfg in decor["micro"].values()},
        "crossings": expected,
        "lake": set(LAKE)
    }
    for folder, registered in inventories.items():
        files = sorted((ROOT/"assets/models"/folder).glob("*.glb"))
        difference = {f.stem for f in files} ^ registered
        if difference or not files:
            raise ValueError(f"{folder}: missing or unregistered models {difference}")
        for file in files:
            try:
                verify(file)
            except Exception as exc:
                raise ValueError(f"{file}: {exc}") from exc
        print(folder,len(files),"verified")
