"""blender -b -P tools/character/sample_combat.py -- melee.zip throwing.zip client/combat_curves.gd"""
import bpy
import hashlib
import sys
import tempfile
import zipfile
from pathlib import Path

melee, throwing, target = map(Path, sys.argv[sys.argv.index("--")+1:])
packs = [
    (melee, "bcd47d323e40419d4dda188d51bd5d91021e6ca42d8dc0c30f1e5053401244f5",
     {"Attack":"Attack1H01_R", "Attack2":"Attack1H01_L", "Guard":"CombatIdle1H01", "Flinch":"CombatDamage01"}),
    (throwing, "0d04fca026bd870c0348566e8c3e17208ab0de1593e38c5bf337e2598857f1cf",
     {"Throw"+n:"Throw"+n+"01_R" for n in ("Ball","Weapon","Boomerang","Spear")})
]
out = ["extends RefCounted", "# sample_combat.py · wrist advance, elevation, lateral travel, shoulder turn, hip height", "const MOTION={"]
for pack, digest, actions in packs:
    if hashlib.sha256(pack.read_bytes()).hexdigest() != digest:
        raise ValueError("Unexpected archive: "+pack.name)
    with zipfile.ZipFile(pack) as z, tempfile.TemporaryDirectory() as tmp:
        for clip, name in actions.items():
            rigs = []
            for gender in "MF":
                path = next(p for p in z.namelist() if p.endswith("Human"+gender+"@"+name+".fbx"))
                bpy.ops.wm.read_factory_settings(use_empty=True)
                bpy.ops.import_scene.fbx(filepath=z.extract(path,tmp))
                rig = next(o for o in bpy.data.objects if o.type=="ARMATURE")
                first,last = rig.animation_data.action.frame_range
                def point(b):
                    return rig.matrix_world @ rig.pose.bones["B-"+b].head
                left = clip=="Attack2"
                sign = -1 if left else 1
                samples=[]
                for i in range(25):
                    f=first+(last-first)*i/24
                    bpy.context.scene.frame_set(int(f), subframe=f-int(f))
                    hips=point("hips")
                    hand=point("hand.L" if left else "hand.R")-hips
                    turn=point("upperArm.L").y-point("upperArm.R").y
                    samples.append((-hand.y,hand.z,hand.x*sign,turn*sign,hips.z))
                rigs.append(list(zip(*samples)))
            out.append('\t"'+clip+'":[')
            for a,b in zip(*rigs):
                values=[(x+y)*.5 for x,y in zip(a,b)]
                extent=max(.04,max(values)-min(values))
                out.append("\t\t"+str([round(100*(x-min(values))/extent) for x in values])+",")
            out.append("\t],")
out.append("}")
target.write_text("\n".join(out)+"\n")
