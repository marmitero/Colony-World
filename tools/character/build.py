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
bpy.context.scene.render.fps=60
bpy.ops.import_scene.gltf(filepath=str(Path('tools/character/ual.glb').resolve()))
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

# UAL is in T pose. Match anatomical joints before applying uniform scale.
bpy.context.view_layer.objects.active=rig
rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
bones=rig.data.edit_bones
socket=bones.new('Weapon.R')
socket.parent=bones['hand_r']
socket.head=(-.831,.068,1.41)
socket.tail=(-.831,-.132,1.41)
bpy.ops.object.mode_set(mode='OBJECT')

def target(name):
    if name in rig.data.bones:return name
    if '_twist_' in name:return name.split('_twist_')[0]+name[-2:]
    if name.startswith(('hip','pelvis')):return 'pelvis'
    if name.startswith('shoulderAttach'):return 'upperarm'+name[-2:]
    if name.startswith('back'):return 'spine_03'
    if name.startswith('prop'):return 'hand'+name[-2:]
    return 'Head'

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
        h=np.interp(z,[0,.078,.437,.884,1.373,1.559],[0,.104,.532,.932,1.441,1.569])
        if z>1.559:h=1.569+z-1.559
        dx=np.interp(abs(x),[0,.194,.478,.72,.96],[0,.192,.466,.739,.96])
        w=np.interp(z,[.45,.884,1.1],[.82,.95,1])
        dy=np.interp(z,[0,.437,.884,1.373],[-.016,-.022,-.01,.0])
        if slot in range(11,17):
            h+=np.interp(abs(x),[.194,.72],[0,.018])
            dy+=.016
        v.co=(np.sign(x)*dx*w,y+dy,h)
        merged=defaultdict(float)
        for g in v.groups:merged[target(o.vertex_groups[g.group].name)]+=g.weight
        if not merged:merged['Head' if slot<10 or slot>=35 or slot==22 else 'spine_03']=1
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
rig.scale=(1.75/top,)*3
body.parent=rig
body.modifiers.new('Skin','ARMATURE').object=rig
rig.select_set(True)
bpy.context.scene.render.fps=60
bpy.ops.export_scene.gltf(filepath=str(Path('client/cw_sidekick_pilot.glb').resolve()),use_selection=True,export_animation_mode='NLA_TRACKS',export_morph=False)

# Evaluate the exported skin (after four-weight pruning). Bake the contact
# correction into pelvis-local Z; the UAL root maps that axis to glTF Y.
import json, struct
path=Path('client/cw_sidekick_pilot.glb').resolve()
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=60
bpy.ops.import_scene.gltf(filepath=str(path))
rig=next(o for o in scene.objects if o.type=='ARMATURE')
mesh=next(o for o in scene.objects if o.type=='MESH')
coords=np.empty(len(mesh.data.vertices)*3,dtype=np.float32)
mesh.data.vertices.foreach_get('co',coords)
# The helmet plume is soft. Avoid levitating the entire body on its tip.
contact=coords.reshape(-1,3)[:,2]<1.79
raw=bytearray(path.read_bytes())
size=struct.unpack_from('<I',raw,12)[0]
doc=json.loads(raw[20:20+size])

def data(index,columns):
    a=doc['accessors'][index]
    v=doc['bufferViews'][a['bufferView']]
    start=28+size+v.get('byteOffset',0)+a.get('byteOffset',0)
    return np.frombuffer(raw,dtype='<f4',count=a['count']*columns,offset=start).reshape(-1,columns)

changed=set()
for clip in doc['animations']:
    strip=rig.animation_data.nla_tracks[clip['name']].strips[0]
    rig.animation_data.action=strip.action
    if hasattr(strip,'action_slot') and strip.action_slot:
        rig.animation_data.action_slot=strip.action_slot
    channel=next(c for c in clip['channels'] if c['target']['path']=='translation'
                 and doc['nodes'][c['target']['node']]['name']=='pelvis')
    sampler=clip['samplers'][channel['sampler']]
    if sampler['output'] in changed:continue
    changed.add(sampler['output'])
    keys=data(sampler['output'],3)
    times=data(sampler['input'],1).ravel()
    def clearance(frame):
        scene.frame_set(int(frame),subframe=frame-int(frame))
        ob=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
        ob.data.vertices.foreach_get('co',coords)
        matrix=np.array(ob.matrix_world)
        low=(coords.reshape(-1,3)@matrix[2,:3])[contact].min()+matrix[2,3]
        return low

    frames=np.rint(times*60).astype(int)
    lifts=np.maximum(0.,.002-np.array([clearance(f) for f in frames]))
    # Between keys, quaternion interpolation can lower the toes on fast swings.
    for i in range(len(keys)-1):
        mid=clearance((frames[i]+frames[i+1])*.5)
        extra=max(0.,.0015-mid-(lifts[i]+lifts[i+1])*.5)
        lifts[i:i+2]+=extra
    if clip['name'] in ('Death','Roll'):
        lifts=np.minimum(.055,lifts)
    keys[:,2]+=lifts/rig.scale.z
path.write_bytes(raw)

# A 30 Hz import drops alternate baked contact keys. Keep this per-model.
config=path.with_suffix('.glb.import')
uid=''
if config.exists():
    uid=next((line+'\n' for line in config.read_text().splitlines() if line.startswith('uid=')),'')
config.write_text('[remap]\nimporter="scene"\ntype="PackedScene"\n'+uid+"""
[params]
animation/fps=60
meshes/force_disable_compression=true
_subresources={"nodes":{"PATH:AnimationPlayer":{"optimizer/enabled":false}}}
""")
