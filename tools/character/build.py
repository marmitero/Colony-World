"""Run with Blender 4.3 from the repository root, after -- pass the unitypackage."""
import hashlib
import bpy, io, gzip, tarfile, tempfile, re, sys
from pathlib import Path
from collections import defaultdict
import numpy as np

source_path=Path(sys.argv[sys.argv.index('--')+1])
if hashlib.sha256(source_path.read_bytes()).hexdigest() != 'd29fb0d5ccf463f1f4b9153056c949376a6994db582d27c234c49f5c4eda0cb9':
    raise ValueError('Expected SIDEKICK Starter Unity 2021.3 v1.0.4')
tmp = tempfile.TemporaryDirectory()
folder = Path(tmp.name)
with gzip.open(source_path) as source, tarfile.open(fileobj=io.BytesIO(source.read())) as tar:
    for entry in tar.getmembers():
        if entry.name.endswith('/pathname'):
            name = Path(tar.extractfile(entry).read().decode()).name
            if name.endswith(('.fbx','.sk','.png')):
                (folder/name).write_bytes(tar.extractfile(entry.name[:-8]+'asset').read())

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(Path('client/world/assets/avatar_custom.glb').resolve()))
rig = next(o for o in bpy.data.objects if o.type=='ARMATURE')
for o in list(bpy.data.objects):
    if o.type=='MESH':
        bpy.data.objects.remove(o,do_unlink=True)
print('TRACKS',list(rig.animation_data.nla_tracks.keys()))
rig.animation_data.action=None
mat=bpy.data.materials.new('cw_starter')
mat.use_nodes=True
nodes=mat.node_tree.nodes
tex=nodes.new('ShaderNodeTexImage')
tex.image=bpy.data.images.load(str(folder/'T_Starter_01ColorMap.png'))
tex.interpolation='Closest'
mat.node_tree.links.new(tex.outputs[0],nodes['Principled BSDF'].inputs['Base Color'])

def target(name):
    side='.'+name[-1].upper()
    for prefix,bone in [('thigh','UpperLeg'),('calf','LowerLeg'),('foot','LowerLeg'),('ball','LowerLeg'),('upperarm','UpperArm'),('lowerarm','LowerArm'),('clavicle','Shoulder'),('hand','Fist'),('thumb','Fist'),('index','Fist'),('middle','Fist'),('ring','Fist'),('pinky','Fist'),('prop','Fist'),('shoulderAttach','UpperArm'),('elbowAttach','LowerArm'),('kneeAttach','LowerLeg')]:
        if name.startswith(prefix):return bone+side
    if name.startswith(('hip','pelvis')):return 'Hips'
    if name.startswith(('spine_01','spine_02')):return 'Abdomen'
    if name.startswith(('spine','back')):return 'Torso'
    if name.startswith('neck'):return 'Neck'
    return 'Head'

def height(z):
    if z>1.559:return 1.292+(z-1.559)
    return np.interp(z,[0,.437,.884,1.373,1.559],[0,.365,.695,1.122,1.292])

parts=[]
for name in re.findall(r'Name: (SK_\w+)',(folder/'Starter_01.sk').read_text()):
    slot=int(name.split('_')[4][:2])
    if slot in (23,24,25,26,27,28,31,32,33,34):continue
    bpy.ops.import_scene.fbx(filepath=str(folder/(name+'.fbx')),use_anim=False)
    o=next(i for i in bpy.context.selected_objects if i.type=='MESH')
    world=o.matrix_world.copy()
    arm=o.find_armature()
    o.parent=None
    o.modifiers.clear()
    o.shape_key_clear()
    o.data.materials.clear()
    o.data.materials.append(mat)
    weights=defaultdict(list)
    for v in o.data.vertices:
        x,y,z=world@v.co
        # Match the legacy armature's shorter legs, wider stance and wrist reach.
        width=np.interp(z,[.7,1.1],[1.18,1.0])
        v.co=(.009+x*width,y+.035,height(z))
        merged=defaultdict(float)
        for g in v.groups:merged[target(o.vertex_groups[g.group].name)]+=g.weight
        if not merged:merged['Head' if slot<10 or slot>=35 or slot==22 else 'Torso']=1
        for key,val in merged.items():weights[key].append((v.index,val))
    o.vertex_groups.clear()
    for key,values in weights.items():
        group=o.vertex_groups.new(name=key)
        for idx,w in values:group.add([idx],w,'REPLACE')
    o.matrix_world=world.Identity(4)
    if arm:bpy.data.objects.remove(arm,do_unlink=True)
    parts.append(o)

bpy.ops.object.select_all(action='DESELECT')
for o in parts:o.select_set(True)
bpy.context.view_layer.objects.active=parts[0]
bpy.ops.object.join()
body=parts[0]
body.name='cw_sidekick_pilot'
top=max(v.co.z for v in body.data.vertices)
for v in body.data.vertices:
    if v.co.z>1.292:
        v.co.z=1.292+(v.co.z-1.292)*(.458/(top-1.292))
body.data.transform(rig.matrix_world.inverted())
body.parent=rig
body.modifiers.new('Skin','ARMATURE').object=rig
rig.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(Path('client/cw_sidekick_pilot.glb').resolve()),use_selection=True,export_animation_mode='NLA_TRACKS',export_morph=False)
