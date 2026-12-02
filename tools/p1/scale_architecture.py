"""Apply avatar-scale exterior dimensions and keep mirrored collisions in sync."""
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CLIENT = ROOT / "client/world"
SERVER = ROOT / "server/internal/world"
# Approximate opening heights on the normalized meshes, measured from orthographic elevations.
# Roofs, steps, framing and decorative bands are not counted as part of the opening.
DOORS = {"house":.85,"house2":.82,"house3":1.30,"house4":2.55,"mill":.84,
         "inn":1.05,"stable":.92,"tower":.85,"smith":.86,"sawmill":.83}
TARGET = 2.10
TARGET_WIDTH = .90
# Width measured along the facade; the stable entrance faces the local X axis.
DOOR_WIDTHS = {"house":.61,"house2":.60,"house3":.81,"house4":1.90,"mill":.63,
               "inn":.86,"stable":.78,"tower":.65,"smith":.68,"sawmill":.62}
OPEN = {"gazebo":(1.18,1.28,1.18),"market":(1.10,1.20,1.10),
        "market2":(1.10,1.20,1.10),"arch":(1.15,1.15,1.15),
        "well":(1.12,1.12,1.12),"fence":(1,1.16,1)}
MAPS = {"bravamar":"collision","forest":"forest_collision","rust":"rust_collision","prado":"prado_collision"}

def save(path, data):
    path.write_text(json.dumps(data,ensure_ascii=False,separators=(",",":"))+"\n")

def inside(x,z,box,margin=.65):
    angle=math.radians(-box["rot"])
    dx,dz=x-box["x"],z-box["z"]
    local_x=dx*math.cos(angle)+dz*math.sin(angle)
    local_z=-dx*math.sin(angle)+dz*math.cos(angle)
    return abs(local_x)<box["hx"]+margin and abs(local_z)<box["hz"]+margin

for region, filename in MAPS.items():
    layout_path=CLIENT/(region+".json")
    layout=json.loads(layout_path.read_text())
    if layout.get("architecture_scale")==1:
        continue
    geometry=json.loads((CLIENT/(filename+".json")).read_text())
    boxes=geometry["boxes"]
    roofs={}
    for p in layout["placements"]:
        asset=p["asset"]
        base=p["scale"]
        if asset in DOORS:
            sy=max(1.12,TARGET/(DOORS[asset]*base))
            sx=sz=1.22 if base>=1 else 1.4
            width_scale=max(1.22,TARGET_WIDTH/(DOOR_WIDTHS[asset]*base))
            if asset=="stable":
                sz=max(sz,width_scale)
            else:
                sx=max(sx,width_scale)
        elif asset in OPEN:
            sx,sy,sz=OPEN[asset]
        else:
            continue
        p["scale_xyz"]=[round(base*f,4) for f in (sx,sy,sz)]
        roofs[p["x"],p["z"]]=(sx,sy,sz)
        for b in boxes:
            if b["id"]!=p.get("id",p.get("service",asset)) or (b["x"],b["z"])!=(p["x"],p["z"]):
                continue
            b["hx"]=round(b["hx"]*sx,4)
            b["height"]=round(b["height"]*sy,4)
            b["hz"]=round(b["hz"]*sz,4)
    for p in layout["placements"]:
        if p["kind"]=="roof" and (p["x"],p["z"]) in roofs:
            sx,sy,sz=roofs[p["x"],p["z"]]
            p["scale_xyz"]=[round(v*f,4) for v,f in zip(p["scale_xyz"],(sx,sy,sz))]
            p["y"]=round(p["y"]*sy,4)
    if region=="bravamar":
        npcs=json.loads((CLIENT/"npcs.json").read_text())
        by_id={p["id"]:p for p in npcs}
        for p in layout["placements"]:
            if p["kind"]!="npc":
                continue
            x,z=p["x"],p["z"]
            obstacles=[b for b in boxes if b["id"]!=p["id"]]
            if any(inside(x,z,b) for b in obstacles):
                candidates=[]
                for step in range(1,13):
                    for i in range(32):
                        a=i*math.tau/32
                        candidates.append((x+step*.25*math.cos(a),z+step*.25*math.sin(a)))
                x,z=next((x,z) for x,z in candidates
                         if all(not inside(x,z,b) for b in obstacles))
                p["x"],p["z"]=round(x,3),round(z,3)
                for b in boxes:
                    if b["id"]==p["id"]:
                        b["x"],b["z"]=p["x"],p["z"]
                by_id[p["id"]]["x"],by_id[p["id"]]["z"]=p["x"],p["z"]
        npc_text=json.dumps(npcs,indent=2,ensure_ascii=False)+"\n"
        for folder in (CLIENT,SERVER):
            (folder/"npcs.json").write_text(npc_text)
    layout["architecture_scale"]=1
    save(layout_path,layout)
    for folder in (CLIENT,SERVER):
        save(folder/(filename+".json"),geometry)

save(CLIENT/"architecture.json",dict(avatar_height=1.75,door_target=TARGET,door_heights=DOORS,door_widths=DOOR_WIDTHS,door_width_target=TARGET_WIDTH))
