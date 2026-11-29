import bpy,sys,pathlib
source,out=sys.argv[sys.argv.index('--')+1:];out=pathlib.Path(out)
for name,color,metal in [('iron_vein',(.36,.39,.43,1),.65),('salt_vein',(.84,.79,.68,1),.05)]:
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=source)
 for mat in bpy.data.materials:
  if 'copper' in mat.name.lower():
   bs=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
   bs.inputs['Base Color'].default_value=color;bs.inputs['Metallic'].default_value=metal;mat.name='CW_'+name
 bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',export_animations=False)
