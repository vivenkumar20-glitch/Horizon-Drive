"""Prepare the reviewed Innerscene electric sedan GLB offline (NumPy and Pillow)."""
import argparse
from collections import defaultdict
import hashlib
import io
import json
from pathlib import Path
import struct

import numpy as np
from PIL import Image, ImageStat


def linear(value):
    srgb = value / 255
    return srgb / 12.92 if srgb <= 0.04045 else ((srgb + 0.055) / 1.055) ** 2.4


def prepare(source, destination):
    raw = source.read_bytes()
    if hashlib.sha256(raw).hexdigest() != "3859db49ad48d9fbf0289ffe65e9f8e3f3c925a83c8f9c36a938284c4ea4b1fe":
        raise ValueError("Unexpected revision of the source GLB")
    size = struct.unpack_from("<I", raw, 12)[0]
    original = json.loads(raw[20:20 + size])
    payload = raw[28 + size:]

    def buffer_view(index):
        view = original["bufferViews"][index]
        start = view.get("byteOffset", 0)
        return payload[start:start + view["byteLength"]]

    def read(index, columns):
        accessor = original["accessors"][index]
        dtype = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[accessor["componentType"]]
        return np.frombuffer(buffer_view(accessor["bufferView"]), dtype=dtype,
                             offset=accessor.get("byteOffset", 0),
                             count=accessor["count"] * columns).reshape(-1, columns)

    materials = original["materials"]
    for material in materials:
        pbr = material["pbrMetallicRoughness"]
        texture = original["textures"][pbr.pop("baseColorTexture")["index"]]
        image = Image.open(io.BytesIO(buffer_view(original["images"][texture["source"]]["bufferView"]))).convert("RGB")
        if any(high - low > 1 for low, high in image.getextrema()):
            raise ValueError("This map contains detail that needs to be retained")
        alpha = pbr.get("baseColorFactor", [1] * 4)[3]
        pbr["baseColorFactor"] = [linear(c) for c in ImageStat.Stat(image).mean] + [alpha]
    # Deep steel-blue paint holds its highlights in the existing midday light.
    materials[0]["name"] = "Steel blue metallic paint"
    materials[0]["pbrMetallicRoughness"]["baseColorFactor"] = [linear(c) for c in (72, 103, 125)] + [1]

    # glTF uses +Y up. Rotate the source's +X nose to Godot's -Z forward.
    basis = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], dtype="<f4")
    groups = defaultdict(lambda: defaultdict(list))
    wheel_centers = {}
    for node in original["nodes"]:
        if "mesh" not in node:
            continue
        for primitive in original["meshes"][node["mesh"]]["primitives"]:
            attrs = primitive["attributes"]
            positions = read(attrs["POSITION"], 3) @ basis
            normals = read(attrs["NORMAL"], 3) @ basis
            triangles = read(primitive["indices"], 1).reshape(-1, 3)
            material = primitive["material"]
            rolling = node["name"].startswith("Wheels,") and material != 9  # fixed calipers
            centroid = positions[triangles].mean(axis=1)
            quadrants = (centroid[:, 0] > 0).astype(int) + 2 * (centroid[:, 2] > 0)
            for group in (range(4) if rolling else [-1]):
                faces = triangles[quadrants == group] if rolling else triangles
                indices, remap = np.unique(faces.flatten(), return_inverse=True)
                vertices = positions[indices]
                groups[group][material].append((vertices, normals[indices], remap))
                if material == 11:  # tire bounds define each physical axle pivot
                    wheel_centers[group] = (vertices.min(axis=0) + vertices.max(axis=0)) / 2
    assert len(wheel_centers) == 4
    binary = bytearray()
    views, accessors, meshes, nodes = [], [], [], []

    def append(data, vector=False, position=False):
        while len(binary) % 4:
            binary.append(0)
        values = np.asarray(data, dtype="<f4" if vector else "<u2")
        views.append(dict(buffer=0, byteOffset=len(binary), byteLength=values.nbytes))
        binary.extend(values.tobytes())
        accessor = dict(bufferView=len(views) - 1, componentType=5126 if vector else 5123,
                        count=len(values), type="VEC3" if vector else "SCALAR")
        if position:
            accessor.update(min=values.min(axis=0).tolist(), max=values.max(axis=0).tolist())
        accessors.append(accessor)
        return len(accessors) - 1

    for group, surfaces in sorted(groups.items()):
        pivot = wheel_centers.get(group, np.zeros(3))
        primitives = []
        for material, pieces in surfaces.items():
            positions, normals, faces = [], [], []
            count = 0
            for vertices, normal, indices in pieces:
                positions.append(vertices - pivot)
                normals.append(normal)
                faces.append(indices + count)
                count += len(vertices)
            assert count < 65536
            primitives.append(dict(attributes=dict(POSITION=append(np.vstack(positions), True, True),
                                                   NORMAL=append(np.vstack(normals), True)),
                                   indices=append(np.concatenate(faces)), material=material))
        name = "Coachwork" if group == -1 else f"wheel-{group}"
        nodes.append(dict(name=name, mesh=len(meshes), translation=pivot.tolist()))
        meshes.append(dict(name=name, primitives=primitives))
    while len(binary) % 4:
        binary.append(0)
    result = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))],
                  nodes=nodes, meshes=meshes, materials=materials, bufferViews=views,
                  accessors=accessors, buffers=[dict(byteLength=len(binary))])
    text = json.dumps(result, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    destination.write_bytes(struct.pack("<4sIIII", b"glTF", 2, 28 + len(text) + len(binary), len(text), 0x4E4F534A)
                            + text + struct.pack("<I4s", len(binary), b"BIN\0") + binary)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    prepare(args.source, args.destination)
