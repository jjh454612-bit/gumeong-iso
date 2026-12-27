"""blender -b -t 6 --factory-startup --python-exit-code 1 -P tools/build_cvs_small.py"""
from pathlib import Path
import json
import struct
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "shop3d/models/store/확장매장.glb"
DST = SRC.with_name("확장매장_8x8.glb")
CELL = 21.6 / 7


def read(path):
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20+size])
    arrays = []
    for i, acc in enumerate(doc["accessors"]):
        view = doc["bufferViews"][i]
        assert acc["bufferView"] == i and not acc.get("byteOffset") and "byteStride" not in view
        dtype = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[acc["componentType"]]
        a = np.frombuffer(raw, dtype, view["byteLength"] // np.dtype(dtype).itemsize,
                          size + 28 + view.get("byteOffset", 0)).reshape(-1, 3)
        assert acc["count"] == (a.size if acc["type"] == "SCALAR" else len(a))
        arrays.append(a.copy())
    return doc, arrays


def write(doc, arrays):
    buf = bytearray()
    for acc, view, a in zip(doc["accessors"], doc["bufferViews"], arrays):
        view.update(byteOffset=len(buf), byteLength=a.nbytes)
        buf.extend(a.tobytes())
        buf.extend(bytes(-len(buf) % 4))
        acc["count"] = a.size if acc["type"] == "SCALAR" else len(a)
        if "min" in acc:
            acc.update(min=a.min(0).tolist(), max=a.max(0).tolist())
    doc["buffers"][0]["byteLength"] = len(buf)
    data = json.dumps(doc, ensure_ascii=False, separators=(",", ":")).encode()
    data += b" " * (-len(data) % 4)
    DST.write_bytes(struct.pack("<4sIII4s", b"glTF", 2, 28+len(data)+len(buf),
                                len(data), b"JSON") + data + struct.pack("<I4s", len(buf), b"BIN\0") + buf)


def build():
    doc, arrays = read(SRC)
    shared = {}
    for node in doc["nodes"][:2]:
        assert node["name"] in ("바닥과벽", "오른벽")
        for p in doc["meshes"][node["mesh"]]["primitives"]:
            pos, normal = (p["attributes"][key] for key in ("POSITION", "NORMAL"))
            z = arrays[pos][:, 2]
            if p["material"] not in (1, 2):
                # Only end sections exist on the long runs. Move the entire rear assembly.
                assert np.all((z < -16) | (z > 10))
                z[z < -16] += CELL
                continue
            # 12 decorative rows over 9 game cells. Preserve the bevel at the cut edge.
            rows = z.reshape(72, 96)
            centers = rows.mean(1)
            keep = centers > -15.5
            last = (centers < -13) & keep
            assert keep.sum() == 66 and last.sum() == 6
            edge = rows.min() + CELL
            rows[last[:, None] & (rows < -15)] += edge - rows[last].min()
            for i in (pos, normal):
                arrays[i] = arrays[i].reshape(72, 96, 3)[keep].reshape(-1, 3)
            # Both tile colours share one index accessor, but discard different tiles.
            idx = p["indices"]
            original = shared.setdefault(idx, arrays[idx])
            local = original.reshape(72, 60, 3) - np.arange(72)[:, None, None]*96
            assert local.min() == 0 and local.max() == 95
            faces = (local[keep] + np.arange(66)[:, None, None]*96).reshape(-1, 3)
            if arrays[idx] is not original:
                assert np.array_equal(arrays[idx], faces)
            arrays[idx] = faces.astype(original.dtype)
    write(doc, arrays)


def verify():
    old, a = read(SRC)
    new, b = read(DST)
    for key in ("nodes", "scenes", "meshes", "materials"):
        assert old[key] == new[key]
    counts = [0, 0]
    for i, node in enumerate(old["nodes"]):
        parts = old["meshes"][node["mesh"]]["primitives"]
        bounds = []
        for j, arrays in enumerate((a, b)):
            zs = []
            for p in parts:
                v = arrays[p["attributes"]["POSITION"]]
                f = arrays[p["indices"]]
                zs.extend(v[:, 2])
                counts[j] += len(f)
                t = v[f].astype(float)
                cross = np.cross(t[:, 1]-t[:, 0], t[:, 2]-t[:, 0])
                normals = arrays[p["attributes"]["NORMAL"]][f]
                assert (np.einsum("ij,ikj->ik", cross, normals) > 0).all()
                if i >= 2:
                    for k in [*p["attributes"].values(), p["indices"]]:
                        assert a[k].tobytes() == b[k].tobytes()
            bounds.append(np.array([min(zs), max(zs)], float))
        assert np.allclose(bounds[1]-bounds[0], [CELL if i < 2 else 0, 0], atol=2e-6, rtol=0)
        print(node["name"], *["%.6f .. %.6f (%.6f)" % (lo, hi, hi-lo) for lo, hi in bounds])
    assert counts[0]-counts[1] == 720
    print("triangles", counts)


def previews():
    import bpy
    from mathutils import Vector
    assert bpy.app.background
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 8
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"
    scene.world = bpy.data.worlds.new("Studio")
    scene.world.color = (.49, .55, .62)
    scene.render.resolution_percentage = 100
    scene.render.resolution_x = 1600
    scene.render.use_file_extension = True
    out = ROOT / ".godot/cvs8"
    out.mkdir(parents=True, exist_ok=True)
    groups = []
    for path in (SRC, DST):
        bpy.ops.import_scene.gltf(filepath=str(path))
        groups.append(list(bpy.context.selected_objects))
    bpy.ops.object.light_add(type="SUN")
    sun = bpy.context.object
    sun.data.energy = 2.0
    sun.data.angle = .25
    bpy.ops.object.camera_add()
    cam = scene.camera = bpy.context.object
    cam.data.type = "ORTHO"
    center = Vector((CELL/2, CELL, 3))
    for name, direction, width, height in [
        ("front", (1, -1.25, .94), 45, 640), ("back", (-1, 1.25, .94), 45, 640),
        ("right", (1, 0, 0), 35, 250), ("top", (0, 0, 1), 31, 900)
    ]:
        rot = (-Vector(direction)).to_track_quat("-Z", "Y")
        cam.rotation_euler = rot.to_euler()
        cam.location = center + Vector(direction).normalized()*70
        cam.data.ortho_scale = width*2
        sun.rotation_euler = (rot @ Vector((.55, -.35, -.85)) + Vector((0, 0, -1))).to_track_quat("-Z", "Y").to_euler()
        for group, side in zip(groups, (-1, 1)):
            for obj in group:
                obj.location = rot @ Vector((side*width/2, 0, 0))
        scene.render.resolution_y = height
        scene.render.filepath = str(out / (name + ".png"))
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    build()
    verify()
    previews()
