"""Bake eight headings of the existing dog breeds with the suburban camera.

python tools/bake_ridge_dogs.py /tmp/ridge-dogs.json
blender -b --python-exit-code 1 -P tools/bake_ridge_dogs.py -- /tmp/ridge-dogs.json /tmp/ridge-dogs
python tools/bake_ridge_dogs.py --pack /tmp/ridge-dogs
"""
import json
import math
from pathlib import Path
import sys

TOOL_ROOT = Path(__file__).resolve().parents[1]
BREEDS = (("846243", "44352c"), ("393238", "38232c"), ("915956", "6d4a4a"),
          ("8a6748", "735440"), ("38333b", "6c4545"), ("ded7c8", "795e4d"),
          ("e4d6c7", "aa7956"), ("604039", "473135"))
CELL = 56
FRAMES = 5
DIRECTIONS = 8


def mesh_records(destination):
    from render_suburban_props import dog
    import vtk
    records = []
    for breed, (coat, face) in enumerate(BREEDS):
        poses = []
        # Idle plus four gait phases, including two distinct passing poses.
        for stride, lift in [(0, 0), (.17, .01), (0, .043), (-.17, -.01), (0, -.043)]:
            model = dog(coat, face, breed >= 5, stride, lift)
            parts = []
            for (color, gloss, smooth), mesh in model.meshes.items():
                normals = vtk.vtkPolyDataNormals()
                normals.SetInputConnection(mesh.GetOutputPort())
                normals.SetConsistency(True)
                normals.SetAutoOrientNormals(True)
                normals.Update()
                shape = normals.GetOutput()
                parts.append({"color": color, "smooth": smooth,
                              "points": [shape.GetPoint(i) for i in range(shape.GetNumberOfPoints())],
                              "faces": [[shape.GetCell(i).GetPointId(j) for j in range(shape.GetCell(i).GetNumberOfPoints())]
                                        for i in range(shape.GetNumberOfCells())]})
            poses.append(parts)
        records.append(poses)
    destination.write_text(json.dumps(records))


def render(source, destination):
    import bpy
    from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 5
    scene.cycles.use_denoising = False
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 4
    scene.render.film_transparent = True
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.resolution_x = scene.render.resolution_y = CELL * 2
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"
    cam = bpy.data.objects.new("Suburban camera", bpy.data.cameras.new("Suburban camera"))
    scene.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 1.55
    tilt = math.radians(67)
    offset = Vector((0, -math.cos(tilt), math.sin(tilt))) * 8
    cam.location = Vector((0, 0, .28)) + offset
    cam.rotation_euler = (-offset).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    destination.mkdir(parents=True, exist_ok=True)
    materials = {}
    for breed, poses in enumerate(json.loads(source.read_text())):
        for frame, pose in enumerate(poses):
            parts = []
            for part in pose:
                key = tuple(part["color"])
                if key not in materials:
                    mat = bpy.data.materials.new("Coat")
                    mat.use_nodes = True
                    nodes = mat.node_tree.nodes
                    emission = nodes.new("ShaderNodeEmission")
                    normal = nodes.new("ShaderNodeNewGeometry")
                    light = nodes.new("ShaderNodeVectorMath")
                    light.operation = "DOT_PRODUCT"
                    light.inputs[1].default_value = (-.36, -.45, .81)
                    ramp = nodes.new("ShaderNodeValToRGB")
                    ramp.color_ramp.elements[0].position = .03
                    ramp.color_ramp.elements[1].position = .82
                    linear = [((c + .055) / 1.055) ** 2.4 for c in key]
                    for e, value, fill in zip(ramp.color_ramp.elements, (.44, 1.12), (.013, .024)):
                        e.color = tuple(min(1., c * value + fill) for c in linear) + (1,)
                    links = mat.node_tree.links
                    links.new(normal.outputs["Normal"], light.inputs[0])
                    links.new(light.outputs["Value"], ramp.inputs[0])
                    links.new(ramp.outputs["Color"], emission.inputs[0])
                    links.new(emission.outputs[0], nodes.get("Material Output").inputs[0])
                    materials[key] = mat
                mesh = bpy.data.meshes.new("Dog")
                mesh.from_pydata(part["points"], [], part["faces"])
                mesh.materials.append(materials[key])
                for polygon in mesh.polygons:
                    polygon.use_smooth = part["smooth"]
                obj = bpy.data.objects.new("Dog", mesh)
                scene.collection.objects.link(obj)
                parts.append(obj)
            for heading in range(DIRECTIONS):
                for obj in parts:
                    obj.rotation_euler.z = math.radians(90 - heading * 45)
                scene.render.filepath = str(destination / f"{breed}-{heading}-{frame}.png")
                bpy.ops.render.render(write_still=True)
            for obj in parts:
                mesh = obj.data
                bpy.data.objects.remove(obj, do_unlink=True)
                bpy.data.meshes.remove(mesh)


def pack(source):
    from PIL import Image
    for breed in range(len(BREEDS)):
        atlas = Image.new("RGBA", (CELL * FRAMES, CELL * DIRECTIONS))
        for direction in range(DIRECTIONS):
            for frame in range(FRAMES):
                raw = Image.open(source / f"{breed}-{direction}-{frame}.png").convert("RGBA")
                sub = raw.resize((CELL, CELL), Image.Resampling.LANCZOS)
                assert sub.getchannel("A").getbbox()
                atlas.paste(sub, (frame * CELL, direction * CELL))
        atlas.save(TOOL_ROOT / f"assets/characters/dogs/dog_{breed}_directions.png", optimize=True)


if __name__ == "__main__":
    if "--" in sys.argv:
        render(*map(Path, sys.argv[sys.argv.index("--") + 1:]))
    elif "--pack" in sys.argv:
        pack(Path(sys.argv[-1]))
    else:
        mesh_records(Path(sys.argv[-1]))
