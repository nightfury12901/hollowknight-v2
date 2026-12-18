"""Import the two Phase 1 GLBs, light them, and render a review image with Blender."""
import os
import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "output")

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.eevee.taa_render_samples = 64
scene.render.resolution_x = 1440
scene.render.resolution_y = 900
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.film_transparent = False
scene.render.image_settings.color_mode = "RGBA"
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
scene.view_settings.exposure = 1.6
scene.view_settings.gamma = 1.0
scene.world = bpy.data.worlds.new("SanctuaryReviewWorld")
scene.world.color = (0.10, 0.13, 0.18)

for filename in ("sanctuary_terrain.glb", "sanctuary_environment.glb"):
    path = os.path.join(OUT, filename)
    if not os.path.isfile(path):
        raise FileNotFoundError("Generate terrain and environment first: " + path)
    bpy.ops.import_scene.gltf(filepath=path)

def point_camera(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()

cam_data = bpy.data.cameras.new("ReviewCamera")
cam = bpy.data.objects.new("ReviewCamera", cam_data)
scene.collection.objects.link(cam)
cam.location = (222.0, -265.0, 220.0)
cam_data.lens = 38.0
point_camera(cam, (0.0, 0.0, 28.0))
scene.camera = cam

def add_area(name, location, energy, size, target, color):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    data.color = color
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.location = location
    point_camera(obj, target)
    return obj

add_area("Cold_Sky_Key", (-125.0, -120.0, 260.0), 26000.0, 170.0, (0, 0, 0), (0.72, 0.83, 1.0))
add_area("Snow_Fill", (170.0, 80.0, 180.0), 18000.0, 190.0, (0, 0, 0), (0.83, 0.90, 1.0))
sun_data = bpy.data.lights.new("Ridge_Rim", "SUN")
sun_data.energy = 2.2
sun_data.angle = 0.22
sun = bpy.data.objects.new("Ridge_Rim", sun_data)
scene.collection.objects.link(sun)
sun.rotation_euler = (0.35, -0.55, -0.4)

scene.render.filepath = os.path.join(OUT, "sanctuary_preview.png")
bpy.ops.render.render(write_still=True)
print("PREVIEW_EXPORTED", scene.render.filepath)
