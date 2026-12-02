"""Non-destructive Blender pre-render QA for Saafiya's authentic rigged .blend source.

Blender 4.3+:
blender -b docs/sprite-kit/source/saafiya-sprite-kit.blend \
 --python tools/sprite_kit/blender_prerender.py -- --out build/saafiya-previews --mode qa

The first output is a likeness/geometry REVIEW GATE, not an approved replacement.
Do not replace the live actor sprites until full multi-action atlases pass inspection.
"""
import argparse, json, math, sys
from pathlib import Path
import bpy
from mathutils import Vector

# Astra's eight-direction sprite-bearing convention, adapted to 128px Godot cells.
# Screen +X right, +Y down, 0 degrees East, clockwise; SOUTH=front.
BEARINGS = [
    ("S", 90, 0), ("SW", 135, -45), ("W", 180, -90), ("NW", 225, -135),
    ("N", 270, 180), ("NE", 315, 135), ("E", 0, 90), ("SE", 45, 45),
]

def run():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--mode", choices=("qa", "eight-way"), default="qa")
    ap.add_argument("--samples", type=int, default=8)
    ap.add_argument("--cell", type=int, default=256)
    opt = ap.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])
    out = opt.out.resolve()
    out.mkdir(parents=True, exist_ok=True)

    source = bpy.data.collections.get("02 Saafiya | alternate")
    if source is None:
        raise RuntimeError("Saafiya Blender source collection is missing")
    objects = list(source.all_objects)
    rigs = [o for o in objects if o.type == "ARMATURE"]
    meshes = [o for o in objects if o.type == "MESH"]
    if len(rigs) != 1 or not meshes:
        raise RuntimeError("Expected one Saafiya armature plus mesh objects")
    rig = rigs[0]
    for obj in bpy.data.objects:
        obj.hide_render = obj not in objects
    for obj in objects:
        obj.hide_render = False
    rig.location = (0, 0, 0)
    rig.rotation_euler = (0, 0, 0)
    if rig.animation_data:
        rig.animation_data.action = None
    bpy.context.scene.frame_set(1)
    for obj in meshes:
        for material in obj.data.materials:
            if material and material.use_nodes:
                bsdf = material.node_tree.nodes.get("Principled BSDF")
                if bsdf:
                    surface = material.name.split(" ", 1)[0]
                    tweak = {"Skin":.70, "Leather":.52, "Hair":.57, "Metal":.34}
                    if surface in tweak:
                        bsdf.inputs["Roughness"].default_value = tweak[surface]

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = max(2, min(opt.samples, 24))
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.render.filter_size = 1.1
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "Medium High Contrast"
    world = bpy.data.worlds.new("Saafiya studio illumination")
    world.use_nodes = True
    world.node_tree.nodes.get("Background").inputs["Color"].default_value = (.45,.39,.47,1)
    world.node_tree.nodes.get("Background").inputs["Strength"].default_value = .75
    scene.world = world

    for name, pos, energy, size, tone in [
        ("Softbox", (2.8,-3.7,4.9), 430, 4.2, (1,.90,.84)),
        ("Bounce", (-3.3,-1,2.7), 250, 4.0, (.73,.77,1)),
        ("Hair rim", (1.1,3.2,4.2), 360, 3.4, (1,.7,.83)),
    ]:
        light = bpy.data.lights.new(name, "AREA")
        light.energy, light.size, light.color = energy, size, tone
        obj = bpy.data.objects.new(name, light)
        scene.collection.objects.link(obj)
        obj.location = pos
        obj.rotation_euler = (Vector((0,0,1.1))-obj.location).to_track_quat("-Z","Y").to_euler()

    camera_data = bpy.data.cameras.new("Saafiya orthographic")
    camera = bpy.data.objects.new("Saafiya orthographic", camera_data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera_data.type = "ORTHO"
    camera_data.clip_start, camera_data.clip_end = .01, 50
    focus = Vector((0,0,.94))

    def frame(yaw, elevation, width, height, filename):
        rig.rotation_euler[2] = math.radians(yaw)
        bpy.context.view_layer.update()
        rad = math.radians(elevation)
        camera.location = focus + Vector((0,-7*math.cos(rad),7*math.sin(rad)))
        camera.rotation_euler = (focus-camera.location).to_track_quat("-Z","Y").to_euler()
        camera_data.ortho_scale = 2.26 if elevation > 55 else 1.64
        scene.render.resolution_x, scene.render.resolution_y = width, height
        dest = out / filename
        scene.render.filepath = str(dest)
        bpy.ops.render.render(write_still=True)
        if not dest.is_file() or dest.stat().st_size < 2000:
            raise RuntimeError("Missing/empty render "+str(dest))

    if opt.mode == "qa":
        for name, degrees in [("front",0),("left",-90),("back",180),("right",90)]:
            frame(degrees, 10, 480, 720, "saafiya-fullbody-"+name+".png")
        frame(0,77,opt.cell,opt.cell,"saafiya-overhead-south.png")
    else:
        for name, screen_heading, model_heading in BEARINGS:
            frame(model_heading, 77, opt.cell, opt.cell, "saafiya-"+name+".png")

    audit = {
        "source":"docs/sprite-kit/source/saafiya-sprite-kit.blend",
        "blender":bpy.app.version_string, "rig":rig.name,
        "mesh_objects":len(meshes), "vertices":sum(len(m.data.vertices) for m in meshes),
        "faces":sum(len(m.data.polygons) for m in meshes),
        "mode":opt.mode,"cell":opt.cell,
        "bearings":BEARINGS,
        "status":"PROTOTYPE ONLY — requires reference comparison; not accepted artwork",
        "approved_reference":"The user-supplied four-view image from this conversation",
    }
    (out/"render-manifest.json").write_text(json.dumps(audit, indent=2)+"\n")
    print("SAAFIYA_BLENDER_RENDER_OK")

if __name__ == "__main__":
    run()
