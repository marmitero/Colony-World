"""Blender 4.3: render original plank model, charcoal derivative, two Q03 ingot tints.
Usage: blender -b -P render_icons.py -- client source_ingot.fbx output
"""
import bpy,sys,pathlib,math
from mathutils import Vector
client,ingot,out=map(pathlib.Path,sys.argv[sys.argv.index("--")+1:]);out.mkdir(parents=True,exist_ok=True)
def mat(name,color):
 m=bpy.data.materials.new(name);m.use_nodes=True
 bs=m.node_tree.nodes.get("Principled BSDF");bs.inputs["Base Color"].default_value=color;bs.inputs["Roughness"].default_value=.86
 return m
def plank():
 # Beveled, staggered boards with a few low-poly natural edge variations; no imported proprietary assets.
 for i,(width,length,x,y,rot) in enumerate([(0.68,2.3,-.21,.07,-.08),(.66,2.0,.31,.28,.12),(.62,2.15,-.04,.49,-.14)]):
  bpy.ops.mesh.primitive_cube_add(size=1,location=(x,0,y))
  o=bpy.context.object;o.name="Pinho tratado "+str(i);o.scale=(width,length,.18);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.rotation_euler.z=rot
  mod=o.modifiers.new("bordas de madeira","BEVEL");mod.width=.035;mod.segments=1
  o.data.materials.append(mat("Pinho "+str(i),(.46+i*.06,.23+i*.03,.09+i*.018,1)))
  # Thin shallow grain strips on the top, using original geometry and muted wood tone.
  for j in [-.17,.12]:
   bpy.ops.mesh.primitive_cube_add(size=1,location=(x+j,.03,y+.092))
   g=bpy.context.object;g.scale=(.025,length*.76,.005);g.rotation_euler.z=rot
   g.data.materials.append(mat("veio",(.31+i*.038,.15,.058,1)))
for name,path,tint in [("pine_plank",None,None),("charcoal",client/"world/rust_assets/boulder.glb",(.045,.056,.058,1)),("copper_ingot",ingot,(.72,.29,.105,1)),("iron_ingot",ingot,(.38,.44,.5,1))]:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 if path is None:plank()
 elif path.suffix==".glb":bpy.ops.import_scene.gltf(filepath=str(path))
 else:bpy.ops.import_scene.fbx(filepath=str(path),use_image_search=True)
 meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
 if tint is not None:
  for m in bpy.data.materials:
   m.use_nodes=True;bs=m.node_tree.nodes.get("Principled BSDF")
   if bs:
    for l in list(bs.inputs["Base Color"].links):m.node_tree.links.remove(l)
    bs.inputs["Base Color"].default_value=tint
    bs.inputs["Roughness"].default_value=.67 if "ingot" in name else .93
    bs.inputs["Metallic"].default_value=.28 if "ingot" in name else 0
    bs.inputs["Alpha"].default_value=1
 coords=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
 lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)));hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)));ctr=(lo+hi)/2;scale=max(.01,max(hi-lo))
 bpy.ops.object.camera_add(location=ctr+Vector((2.4,-4.1,2.5))*scale)
 cam=bpy.context.object;cam.rotation_euler=(ctr-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=scale*1.45;bpy.context.scene.camera=cam
 for loc,power in [((2,-3,4),180),((-3,-1,2),100),((0,3,2),125)]:
  bpy.ops.object.light_add(type='AREA',location=ctr+Vector(loc)*scale);l=bpy.context.object;l.rotation_euler=(ctr-l.location).to_track_quat('-Z','Y').to_euler();l.data.energy=power*scale*scale;l.data.shape='DISK';l.data.size=scale*3
 scene=bpy.context.scene;scene.world=bpy.data.worlds.new("World");scene.world.color=(.32,.32,.32);scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=False;scene.render.film_transparent=True
 scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA';scene.render.filepath=str(out/(name+'.png'));bpy.ops.render.render(write_still=True)
