"""Export a game-ready kit from the temple diorama blend."""
import os
import bpy

OUT = "/Users/llyke/Projects/temple-run-game/assets/models"
os.makedirs(OUT, exist_ok=True)

PROPS = [
    ("fern_02_b", "fern.glb", 4000),
    ("anthurium_botany_01_a", "anthurium.glb", 2000),
    ("calathea_orbifolia_01_a", "calathea.glb", 4000),
    ("shrub_02_a_LOD0", "shrub.glb", 5000),
    ("pachira_aquatica_01_bark_d", "pachira_bark.glb", 4000),
    ("pachira_aquatica_01_leaves_d", "pachira_leaves.glb", 8000),
    ("island_tree_01_LOD0", "tree_island_a.glb", 14000),
    ("island_tree_02_LOD0", "tree_island_b.glb", 14000),
    ("tree_small_02_LOD0", "tree_small.glb", 14000),
    ("rock_moss_set_01_rock01", "rock_a.glb", 4000),
    ("rock_moss_set_01_rock03", "rock_b.glb", 3000),
    ("rock_moss_set_02_rock08", "rock_c.glb", 3000),
    ("rock_moss_set_02_rock11", "rock_d.glb", 3000),
    ("rock_face_02", "rock_face.glb", 8000),
    ("root_cluster_01", "roots.glb", 10000),
    ("Prop_Coin_0", "coin.glb", None),
]


def downscale_images(max_edge=1024):
    for img in bpy.data.images:
        if img.size[0] <= 0 or img.size[1] <= 0:
            continue
        edge = max(img.size[0], img.size[1])
        if edge > max_edge:
            scale = max_edge / edge
            img.scale(max(1, int(img.size[0] * scale)), max(1, int(img.size[1] * scale)))


def make_export_copy(src_name, target_tris):
    src = bpy.data.objects.get(src_name)
    if src is None:
        raise RuntimeError(f"missing {src_name}")
    ob = src.copy()
    if src.data:
        ob.data = src.data.copy()
    bpy.context.scene.collection.objects.link(ob)
    ob.hide_set(False)
    ob.hide_viewport = False
    ob.hide_render = False
    ob.location = (0.0, 0.0, 0.0)
    ob.rotation_euler = (0.0, 0.0, 0.0)
    ob.scale = (1.0, 1.0, 1.0)
    if target_tris and ob.type == "MESH":
        ob.data.calc_loop_triangles()
        tris = len(ob.data.loop_triangles)
        if tris > target_tris:
            mod = ob.modifiers.new("GameDecimate", "DECIMATE")
            mod.ratio = max(0.002, target_tris / float(tris))
    return ob


def fix_blender_jpeg_icc(path):
    """Blender writes ICC chunk index 0; JPEG requires 1-based chunks, and Godot rejects 0."""
    import json
    import struct

    with open(path, "rb") as handle:
        data = bytearray(handle.read())
    clen, _ctype = struct.unpack_from("<II", data, 12)
    doc = json.loads(bytes(data[20:20 + clen]))
    bin_header = 20 + clen
    blob_start = bin_header + 8
    patched = 0
    for img in doc.get("images", []):
        if img.get("mimeType") != "image/jpeg" or "bufferView" not in img:
            continue
        view = doc["bufferViews"][img["bufferView"]]
        start = blob_start + view.get("byteOffset", 0)
        marker = bytes(data[start:start + view["byteLength"]]).find(b"ICC_PROFILE\x00")
        if marker < 0:
            continue
        chunk_at = start + marker + 12
        if data[chunk_at] == 0 and data[chunk_at + 1] >= 1:
            data[chunk_at] = 1
            patched += 1
    if patched:
        with open(path, "wb") as handle:
            handle.write(data)
    return patched


def export_selected(path):
    bpy.ops.export_scene.gltf(
        filepath=path,
        use_selection=True,
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_animations=False,
        export_cameras=False,
        export_lights=False,
    )
    fix_blender_jpeg_icc(path)


def select_only(objects):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:
        ob.select_set(True)
        ob.hide_set(False)
    bpy.context.view_layer.objects.active = objects[0]


def export_temple():
    names = [
        ob.name
        for ob in bpy.data.objects
        if ob.name.startswith("Temple_") or ob.name.startswith("Prop_Idol")
    ]
    copies = []
    for name in names:
        src = bpy.data.objects[name]
        ob = src.copy()
        if src.data:
            ob.data = src.data.copy()
        bpy.context.scene.collection.objects.link(ob)
        ob.hide_set(False)
        ob.hide_viewport = False
        ob.hide_render = False
        copies.append(ob)
    select_only(copies)
    path = os.path.join(OUT, "temple.glb")
    export_selected(path)
    print("EXPORTED temple", path, os.path.getsize(path), "objects", len(copies))


def export_torch():
    names = [
        "Prop_Torch_L1_Post",
        "Prop_Torch_L1_Bowl",
        "Prop_Torch_L1_Flame",
        "Prop_Torch_L1_Flame_Core",
    ]
    copies = []
    origin = bpy.data.objects["Prop_Torch_L1_Post"].location.copy()
    for name in names:
        src = bpy.data.objects[name]
        ob = src.copy()
        if src.data:
            ob.data = src.data.copy()
        bpy.context.scene.collection.objects.link(ob)
        ob.location = src.location - origin
        ob.hide_set(False)
        ob.hide_viewport = False
        ob.hide_render = False
        copies.append(ob)
    select_only(copies)
    path = os.path.join(OUT, "torch.glb")
    export_selected(path)
    print("EXPORTED torch", path, os.path.getsize(path))


def main():
    downscale_images(1024)
    for src_name, filename, target in PROPS:
        ob = make_export_copy(src_name, target)
        select_only([ob])
        path = os.path.join(OUT, filename)
        export_selected(path)
        tris = 0
        if ob.type == "MESH":
            deps = bpy.context.evaluated_depsgraph_get()
            ev = ob.evaluated_get(deps)
            me = ev.to_mesh()
            me.calc_loop_triangles()
            tris = len(me.loop_triangles)
            ev.to_mesh_clear()
        print("EXPORTED", filename, os.path.getsize(path), "tris", tris)
    export_torch()
    export_temple()
    print("DONE")


main()
