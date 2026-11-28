"""Render Quaternius meshes into 128px transparent icons. Run with Blender -- root sources output."""
import bpy,sys,pathlib,math,json
from mathutils import Vector
root,src,out=map(pathlib.Path,sys.argv[sys.argv.index('--')+1:]);out.mkdir(parents=True,exist_ok=True)
def find(pack,member):return next((src/pack).rglob(member))
specs=[
("tool_wood_pickaxe",root/'pilot/pickaxe.glb',None),
("tool_wood_axe",root/'pilot/axe.glb',None),
("weapon_wood_sword",root/'client/world/combat_assets/wood_sword.glb',None),
("potion_health",root/'pilot/potion.glb',None),
("weapon_iron_sword",root/'client/world/combat_assets/iron_sword.glb',None),
("armor_leather",find("Q03","Armor_Leather.fbx"),None),
("armor_metal",find("Q03","Armor_Metal.fbx"),None),
("slime_essence",find("Q03","Potion4_Filled.fbx"),(.15,.65,.12,1)),
("hide",find("Q03","Pouch.fbx"),(.38,.18,.075,1)),
("meat",find("Q14","Steak.fbx"),None),
("honey",find("Q14","Jar_Large.fbx"),(.75,.38,.018,1)),
("wax",find("Q03","Gold_Ingots.fbx"),(.95,.72,.21,1)),
("bone",find("Q03","Bone.fbx"),None),
("essence",find("Q03","Crystal2.fbx"),(.17,.49,.76,1)),
("resin",find("Q03","Crystal4.fbx"),(.68,.27,.025,1)),
]
for name,path,tint in specs:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 if path.suffix==".glb":bpy.ops.import_scene.gltf(filepath=str(path))
 else:bpy.ops.import_scene.fbx(filepath=str(path),use_image_search=True)
 meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
 for mat in bpy.data.materials:
  if path.suffix==".fbx":
   mat.use_nodes=True;bs=mat.node_tree.nodes.get("Principled BSDF")
   if bs:
    bs.inputs["Alpha"].default_value=1
    if tint is not None:
     for l in list(bs.inputs["Base Color"].links):mat.node_tree.links.remove(l)
     bs.inputs["Base Color"].default_value=tint
  # Retain source colors and texture where available.
 coords=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
 lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)));hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)))
 ctr=(lo+hi)/2;extent=max(hi-lo);scale=max(.01,extent)
 bpy.ops.object.camera_add(location=ctr+Vector((2.4,-4.1,2.5))*scale)
 cam=bpy.context.object;cam.rotation_euler=(ctr-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=scale*1.45;bpy.context.scene.camera=cam
 for loc,power in [((2,-3,4),180),((-3,-1,2),100),((0,3,2),125)]:
  bpy.ops.object.light_add(type='AREA',location=ctr+Vector(loc)*scale);l=bpy.context.object;l.rotation_euler=(ctr-l.location).to_track_quat('-Z','Y').to_euler();l.data.energy=power*scale*scale;l.data.shape='DISK';l.data.size=scale*3
 scene=bpy.context.scene;scene.world=bpy.data.worlds.new("World");scene.world.color=(.32,.32,.32);scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=False;scene.render.film_transparent=True
 scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA';scene.render.filepath=str(out/(name+'.png'));bpy.ops.render.render(write_still=True)
 print("ICON",name,flush=True)
