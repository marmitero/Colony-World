"""Convert both original Kevin Iglesias Godot/Unreal ZIPs with Blender. No source meshes."""
import bpy
from pathlib import Path
from mathutils import Matrix
import hashlib, json, math, struct, sys, tempfile, zipfile, zlib

PACKS = {
    'bcd47d323e40419d4dda188d51bd5d91021e6ca42d8dc0c30f1e5053401244f5': ('Melee',94),
    '0d04fca026bd870c0348566e8c3e17208ab0de1593e38c5bf337e2598857f1cf': ('Throwing',103),
}
mapping = dict(root='root',pelvis='hips',spine_01='spine',spine_02='chest',neck_01='neck',Head='head')
for side in 'rl':
    for bone,source in dict(clavicle='shoulder',upperarm='upperArm',lowerarm='forearm',
                            hand='hand',thigh='thigh',calf='shin',foot='foot',ball='toe').items():
        mapping[bone+'_'+side]=source+'.'+side.upper()
    for finger in ('index','middle','ring','pinky','thumb'):
        for i in range(1,4):
            mapping[f'{finger}_0{i}_{side}']=finger+('Finger' if finger in ('index','middle','ring') else '')+f'0{i}.'+side.upper()

def read_clip(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if 'fbx' in dir(bpy.ops.import_scene):
        bpy.ops.import_scene.fbx(filepath=str(path))
    else:
        bpy.ops.wm.fbx_import(filepath=str(path))
    rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
    scene=bpy.context.scene
    start,end=rig.animation_data.action.frame_range
    seconds=(end-start)*scene.render.fps_base/scene.render.fps
    steps=max(1,round(seconds*60))
    bones=[rig.pose.bones['B-'+b] for b in mapping.values()]
    scene.frame_set(int(start))
    # Older FBX 7300 files have Z-up centimetre bind matrices but an
    # animated object transform. Newer 7700 files use local Y-up.
    axis=Matrix.Identity(4) if bones[1].bone.head_local.z>1 else rig.matrix_world.copy()
    rest=[(axis@b.bone.matrix_local).to_quaternion().inverted() for b in bones]
    hip=(axis@bones[1].bone.head_local).z
    forearm=rig.pose.bones["B-forearm.R"]
    size=(rig.matrix_world@forearm.tail-rig.matrix_world@forearm.head).length
    hip*=size/((axis@forearm.bone.tail_local)-(axis@forearm.bone.head_local)).length
    if not .1<hip<130: raise ValueError(path)
    scale=.9167/hip
    unit=.98/hip
    result=bytearray()
    def write(v):
        result.extend(struct.pack('<3f',v.x,v.z,-v.y))
    for i in range(steps+1):
        f=start+(end-start)*i/steps
        scene.frame_set(math.floor(f),subframe=f-math.floor(f))
        world=rig.matrix_world
        root=world@bones[0].head
        write(root*unit)
        write(((world@bones[1].head)-root)*scale)
        for b,q0 in zip(bones,rest):
            q=((world@b.matrix).to_quaternion()@q0).normalized()
            result.extend(struct.pack('<4h',*(round(32767*v) for v in (q.x,q.z,-q.y,q.w))))
    return seconds,steps,result

def main(a,b,destination):
    out=Path(destination)
    index={}
    payload=bytearray()
    for archive in (a,b):
        pack,count=PACKS[hashlib.sha256(Path(archive).read_bytes()).hexdigest()]
        with zipfile.ZipFile(archive) as z,tempfile.TemporaryDirectory() as tmp:
            files=sorted(p for p in z.namelist() if '@' in Path(p).name and p.endswith('.fbx'))
            if len(files)!=count: raise ValueError(pack)
            for n,path in enumerate(files):
                body,name=Path(path).stem.split('@')
                key=pack+'_'+(body[5:] or 'Both')+'_'+name.replace(' [RM]','_RM').replace(' - ','_')
                if key in index: raise ValueError(key)
                seconds,steps,data=read_clip(z.extract(path,tmp))
                chunk=zlib.compress(data)
                index[key]=[len(payload),len(chunk),len(data),seconds,steps]
                payload.extend(chunk)
                print('CW_CLIP',n+1,key,steps,flush=True)
    if len(index)!=197: raise ValueError('Expected both packs')
    header=json.dumps(dict(bones=list(mapping),clips=index)).encode()
    temp=out.with_suffix('.part')
    temp.write_bytes(b'CWK1'+struct.pack('<I',len(header))+header+payload)
    temp.replace(out)

args=sys.argv[sys.argv.index('--')+1:]
if len(args)==1:
    sys.path.insert(0,str(Path(__file__).resolve().parent))
    from get_combat import archives
    args=[*archives(Path(__file__).resolve().parents[2]/'build'/'combat'),args[0]]
main(*args)
