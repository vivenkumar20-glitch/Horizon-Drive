"""Adapt the publicly distributed 911 Carrera 4S LOD1 for Greenvale.

Asset: Lionsharp Studios, CC BY-SA 4.0. LOD1: webtrackerxy.
See the game's Carrera attribution document for source and modifications.
The mesh itself is not remade: split the existing wheel surfaces and rear lamps,
straighten the posed front wheels, and align the vehicle to the game's axes.
"""
import hashlib
import json
import math
from pathlib import Path
import struct
import sys

import numpy as np

SOURCE = "2e3b1376c304285b3de1c59277ede0af4942daf6773bb801b7ec8d5ed0babde3"
AXES = np.array([-1.0, 1.0, -1.0], dtype=np.float32)


def read_source(path):
    blob = path.read_bytes()
    if hashlib.sha256(blob).hexdigest() != SOURCE or blob[:4] != b"glTF":
        raise ValueError("Unexpected Carrera source bytes")
    length = struct.unpack_from("<I", blob, 12)[0]
    return json.loads(blob[20:20 + length]), blob[28 + length:]


def read_accessor(doc, data, idx):
    desc = doc["accessors"][idx]
    view = doc["bufferViews"][desc["bufferView"]]
    dt = np.dtype({5126: "<f4", 5125: "<u4", 5123: "<u2"}[desc["componentType"]])
    count = {"SCALAR": 1, "VEC3": 3}[desc["type"]]
    offset = view.get("byteOffset", 0) + desc.get("byteOffset", 0)
    return np.ndarray((desc["count"], count), dtype=dt, buffer=data, offset=offset,
                      strides=(view.get("byteStride", count * dt.itemsize), dt.itemsize))


def islands(verts, faces):
    """Join duplicate positions from sharp-edge normal splits, then find islands."""
    _, ids = np.unique(np.rint(verts * 10000).astype("int32"), axis=0, return_inverse=True)
    parent = list(range(int(ids.max()) + 1))

    def root(k):
        while parent[k] != k:
            parent[k] = parent[parent[k]]
            k = parent[k]
        return k

    for row in ids[faces]:
        for v in row[1:]:
            parent[root(v)] = root(row[0])
    groups = {}
    for i, row in enumerate(ids[faces]):
        groups.setdefault(root(row[0]), []).append(i)
    return sorted((np.array(g) for g in groups.values()), key=len, reverse=True)


def glb_data(doc, blob):
    out = {"asset": {"version": "2.0",
                     "copyright": "Lionsharp Studios; LOD1 by webtrackerxy; adapted for Horizon Drive; CC BY-SA 4.0"},
           "scene": 0, "scenes": [{"nodes": [0, 1, 2, 3, 4, 5]}], "nodes": [], "meshes": [],
           "accessors": [], "bufferViews": [], "materials": doc["materials"]}
    lens_id = len(out["materials"])
    out["materials"].append({"name": "Carrera Brake Lenses",
                             "pbrMetallicRoughness": {"baseColorFactor": [0.32, 0.012, 0.018, 1],
                                                      "metallicFactor": 0.1, "roughnessFactor": 0.27}})
    groups = [[] for _ in range(6)]  # coachwork, four wheels, brake lenses
    data = bytearray()
    keys = [(-1, -1), (1, -1), (-1, 1), (1, 1)]
    centers = {(-1, -1): np.array([-0.768, 0.337, -1.251]),
               (1, -1): np.array([0.768, 0.337, -1.251]),
               (-1, 1): np.array([-0.769, 0.337, 1.216]),
               (1, 1): np.array([0.763, 0.337, 1.287])}
    pivots = {k: np.array([k[0] * 0.768, 0.337, -1.251 if k[1] < 0 else 1.251]) for k in keys}
    c, s = math.cos(math.radians(20)), math.sin(math.radians(20))
    # Source front wheels were posed 20 degrees. Rotate model-space x-z back to axle X.
    unyaw = np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])

    def accessor(arr, typ, component):
        buf_id = len(out["bufferViews"])
        while len(data) % 4:
            data.append(0)
        raw = arr.tobytes()
        out["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)})
        data.extend(raw)
        a = {"bufferView": buf_id, "componentType": component, "count": len(arr), "type": typ}
        if len(arr):
            a.update(min=arr.min(axis=0).reshape(-1).tolist(), max=arr.max(axis=0).reshape(-1).tolist())
        out["accessors"].append(a)
        return len(out["accessors"]) - 1

    for prim in doc["meshes"][0]["primitives"]:
        m = prim["material"]
        material = doc["materials"][m]["name"]
        v = read_accessor(doc, blob, prim["attributes"]["POSITION"])
        n = read_accessor(doc, blob, prim["attributes"]["NORMAL"])
        f = read_accessor(doc, blob, prim["indices"]).reshape(-1, 3)
        allocation = np.zeros(len(f), dtype=np.int8)
        if material == "rubber":
            mid = v[f].mean(axis=1)
            assert len(f) == 861
            for i, k in enumerate(keys, 1):
                allocation[(mid[:, 0] * k[0] > 0) & (mid[:, 2] * k[1] > 0)] = i
            assert np.all(allocation)
        if material in ("chrome", "dark"):
            for g in islands(v, f):
                pts = v[f[g]].reshape(-1, 3)
                mn, mx = pts.min(axis=0), pts.max(axis=0)
                mid = (mn + mx) * 0.5
                # Two existing 166-face rear lamp housings, originally given chrome.
                if material == "chrome" and len(g) == 166 and mx[2] < -1.7 and mn[1] > 0.63:
                    allocation[g] = 5
                    continue
                k = (1 if mid[0] > 0 else -1, 1 if mid[2] > 0 else -1)
                ctr = centers[k]
                if (mn[1] > 0.061 and mx[1] < 0.62 and min(abs(mn[0]), abs(mx[0])) > 0.52
                        and max(abs(mx[2] - ctr[2]), abs(mn[2] - ctr[2])) < 0.37 and abs(mid[2] - ctr[2]) < 0.30):
                    allocation[g] = 1 + keys.index(k)
        for part in range(6):
            sel = f[allocation == part]
            if len(sel) == 0:
                continue
            ids, inv = np.unique(sel.reshape(-1), return_inverse=True)
            pos, norm = v[ids].copy(), n[ids].copy()
            if 1 <= part <= 4:
                k = keys[part - 1]
                pos = pos - centers[k]
                if k[1] > 0:
                    pos = pos @ unyaw
                    norm = norm @ unyaw
            pos, norm = pos * AXES, norm * AXES
            groups[part].append({"attributes": {"POSITION": accessor(pos.astype("<f4"), "VEC3", 5126),
                                                 "NORMAL": accessor(norm.astype("<f4"), "VEC3", 5126)},
                                 "indices": accessor(inv.astype("<u2"), "SCALAR", 5123),
                                 "material": lens_id if part == 5 else m})
    counts = [sum(out["accessors"][p["indices"]]["count"] // 3 for p in g) for g in groups]
    assert sum(counts) == 33052 and counts[5] == 332 and all(c > 650 for c in counts[1:5]), counts
    for i, (name, primitives) in enumerate(zip(["Coachwork", "wheel-0", "wheel-1", "wheel-2", "wheel-3",
                                                "CarreraBrakeLenses"], groups)):
        entry = {"name": name, "mesh": i}
        if 1 <= i <= 4:
            entry["translation"] = (pivots[keys[i - 1]] * AXES).tolist()
        out["nodes"].append(entry)
        out["meshes"].append({"name": name, "primitives": primitives})
    while len(data) % 4:
        data.append(0)
    out["buffers"] = [{"byteLength": len(data)}]
    header = json.dumps(out, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    print("Coachwork / four wheels / lamp triangles:", counts)
    return struct.pack("<4sIII4s", b"glTF", 2, 28 + len(header) + len(data),
                       len(header), b"JSON") + header + struct.pack("<I4s", len(data), b"BIN\0") + data


if __name__ == "__main__":
    src, dest = map(Path, sys.argv[1:])
    dest.write_bytes(glb_data(*read_source(src)))

