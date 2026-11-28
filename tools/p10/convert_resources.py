"""Derivatives from approved Quaternius source/GLB; originals remain unchanged."""
import bpy,sys,math
from mathutils import Vector
from pathlib import Path
rock,log,out=sys.argv[sys.argv.index('--')+1:];out=Path(out)
# Copper patches on actual rock mesh; preserve geometry and texture on remaining faces.
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=rock)
mat=bpy.data.materials.new("CW_copper_veins");mat.use_nodes=True
bs=mat.node_tree.nodes.get("Principled BSDF");bs.inputs["Base Color"].default_value=(.57,.22,.075,1);bs.inputs["Metallic"].default_value=.32;bs.inputs["Roughness"].default_value=.74
for o in bpy.context.scene.objects:
 if o.type!="MESH":continue
 o.data.materials.append(mat);idx=len(o.data.materials)-1
 for p in o.data.polygons:
  c=p.center
  noise=math.sin(c.x*15+c.y*11)+math.cos(c.y*19-c.z*13)+math.sin(c.z*17-c.x*7)
  if noise>1.45:p.material_index=idx
bpy.ops.export_scene.gltf(filepath=str(out/'copper_vein.glb'),export_format='GLB',export_animations=False)
# Normalize log to one meter; use for an icon, and rotate/scale as a depleted stump.
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=log,use_image_search=True)
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
for m in bpy.data.materials:
 m.use_nodes=True;bs=m.node_tree.nodes.get("Principled BSDF")
 if bs:bs.inputs["Alpha"].default_value=1
coords=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)));hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)))
root=bpy.data.objects.new("CW_pine_log",None);bpy.context.collection.objects.link(root)
for o in list(bpy.context.scene.objects):
 if o!=root and o.parent is None:
  matrix=o.matrix_world.copy();o.parent=root;o.matrix_world=matrix
extent=hi-lo;scale=1.0/max(extent);root.scale=(scale,)*3;root.location=Vector((-(lo.x+hi.x)/2*scale,-(lo.y+hi.y)/2*scale,-lo.z*scale))
bpy.ops.export_scene.gltf(filepath=str(out/'pine_log.glb'),export_format='GLB',export_animations=False)
# Upright stump from same log. Orient longest axis vertically; normalize height 0.55m.
axis=max(range(3),key=lambda i:extent[i])
root.location=Vector((0,0,0))
if axis==0:root.rotation_euler.y=-math.pi/2
elif axis==1:root.rotation_euler.x=math.pi/2
root.scale=(.55/max(extent),)*3
bpy.context.view_layer.update()
coords=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)));hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)))
root.location=Vector((-(lo.x+hi.x)/2,-(lo.y+hi.y)/2,-lo.z))
bpy.ops.export_scene.gltf(filepath=str(out/'stump.glb'),export_format='GLB',export_animations=False)
