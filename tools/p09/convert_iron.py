import bpy,sys,math
from mathutils import Vector
src,dst=sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=src)
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
for mat in bpy.data.materials:
 mat.use_nodes=True
 bs=mat.node_tree.nodes.get('Principled BSDF')
 if not bs:continue
 for l in list(bs.inputs['Base Color'].links):mat.node_tree.links.remove(l)
 bs.inputs['Base Color'].default_value=(.28,.13,.055,1) if 'handle' in mat.name.lower() else (.48,.54,.59,1)
 bs.inputs['Roughness'].default_value=.83
 bs.inputs['Metallic'].default_value=.7 if 'handle' not in mat.name.lower() else 0
 bs.inputs['Alpha'].default_value=1
coords=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)));hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)))
axis=max(range(3),key=lambda i:hi[i]-lo[i])
root=bpy.data.objects.new('CW_iron_sword',None);bpy.context.collection.objects.link(root)
for o in list(bpy.context.scene.objects):
 if o!=root and o.parent is None:
  mat=o.matrix_world.copy();o.parent=root;o.matrix_world=mat
# Normalize length; pivot at normalized lower end. Attach to right hand via Godot bone socket.
scale=.83/(hi[axis]-lo[axis]);root.scale=(scale,)*3
if axis==0:root.rotation_euler.y=-math.pi/2
elif axis==1:root.rotation_euler.x=math.pi/2
bpy.context.view_layer.update()
coords=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)));hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)))
root.location+=Vector((-(lo.x+hi.x)/2,-(lo.y+hi.y)/2,-lo.z-.12))
bpy.ops.export_scene.gltf(filepath=dst,export_format='GLB',export_animations=False)
print('sword bounds',lo,hi)
