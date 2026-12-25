"""blender -b anim.blend --python export_kael.py -- <out.glb>  Exports the finished character with every clip."""
import bpy, sys
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
SKIP = {"K_Walk_Formal_Loop", "K_Idle_No_Loop", "K_TreeChopping_Loop", "K_OverhandThrow", "K_Sword_Regular_Combo", "K_Melee_Hook", "K_Spell_Simple_Idle_Loop", "K_NinjaJump_Land", "K_Slide_Loop", "K_Slide_Exit", "K_Slide_Start", "K_Shield_OneShot"}
for a in list(bpy.data.actions):
    if a.name in SKIP: bpy.data.actions.remove(a)
    else: a.name = a.name[2:] if a.name.startswith("K_") else a.name
for o in bpy.data.objects: o.select_set(o == arm or o.parent == arm)
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], use_selection=True, export_format="GLB", export_yup=True, export_apply=False, export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=False, export_optimize_animation_size=True, export_morph=True, export_morph_normal=True, export_tangents=True, export_image_format="AUTO", export_def_bones=False, export_reset_pose_bones=True)
print("EXPORTED", len(bpy.data.actions))
