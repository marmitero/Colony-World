"""Apply avatar-scale exterior dimensions and keep mirrored collisions in sync."""
import json
import math
import subprocess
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
OPEN = {"gazebo":1.18,"market":1.10,"market2":1.10,"arch":1.15,"well":1.12,"fence":1.0}
MAPS = {"bravamar":"collision","forest":"forest_collision","rust":"rust_collision","prado":"prado_collision"}
PROFILES=json.loads(Path(__file__).with_name("architecture_footprints.json").read_text())
BASE = "4e5facdfbd50167ea96f3985205dbeb10d24aeeb"

def original(path):
    return json.loads(subprocess.check_output(
        ["git","show",f"{BASE}:{path.relative_to(ROOT).as_posix()}"],cwd=ROOT))

def save(path, data):
    path.write_text(json.dumps(data,ensure_ascii=False,separators=(",",":"))+"\n")

def axes(box):
    a=math.radians(box["rot"])
    return ((math.cos(a),-math.sin(a)),(math.sin(a),math.cos(a)))

def overlaps(a,b,margin):
    ax,az=axes(a)
    bx,bz=axes(b)
    dx,dz=b["x"]-a["x"],b["z"]-a["z"]
    for x,z in (ax,az,bx,bz):
        extent=sum(box[key]*abs(u*x+v*z) for box,key,(u,v) in
                   ((a,"hx",ax),(a,"hz",az),(b,"hx",bx),(b,"hz",bz)))
        if abs(dx*x+dz*z)>=extent+margin:
            return False
    return True

def candidates(x,z):
    yield x,z
    for step in range(1,131):
        for i in range(32):
            a=i*math.tau/32
            yield round(x+step*.5*math.cos(a),3),round(z+step*.5*math.sin(a),3)

def box_for(p,boxes):
    return next((b for b in boxes if b["id"]==p.get("id",p.get("service",p["asset"]))
                 and (b["x"],b["z"])==(p["x"],p["z"])),None)

def fits(box,geometry,region):
    u,v=axes(box)
    for sign in [-1,1]:
        for sign_z in [-1,1]:
            x=box["x"]+sign*u[0]*box["hx"]+sign_z*v[0]*box["hz"]
            z=box["z"]+sign*u[1]*box["hx"]+sign_z*v[1]*box["hz"]
            if not geometry["bounds"][0]+.4<=x<=geometry["bounds"][1]-.4 or z<geometry["bounds"][2]+.4:
                return False
            limit=geometry.get("max_z") or (26.5+1.8*math.sin(x*.12)+.9*math.sin(x*.26+1.2))
            if z>limit-.5:
                return False
    return True

for region, filename in MAPS.items():
    layout_path=CLIENT/(region+".json")
    layout=original(layout_path)
    geometry=original(CLIENT/(filename+".json"))
    boxes=geometry["boxes"]
    npcs=original(CLIENT/"npcs.json") if region=="bravamar" else []
    by_id={p["id"]:p for p in npcs}
    if region=="bravamar":
        # Extend northern blocks while keeping the arena, coast and east/west seams.
        def north(z):
            return round(-8+(z+8)*2.12,4) if z < -8 else z
        geometry["bounds"][2]=north(geometry["bounds"][2])
        for mesh in layout["meshes"]:
            for vertex in mesh["vertices"]:
                vertex[2]=north(vertex[2])
        for item in [*layout["placements"], *boxes, *npcs]:
            item["z"]=north(item["z"])
    structures=[]
    for p in layout["placements"]:
        asset=p["asset"]
        if asset in DOORS:
            scale=max(p["scale"]*1.12,TARGET/DOORS[asset],TARGET_WIDTH/DOOR_WIDTHS[asset])
        elif asset in OPEN:
            scale=p["scale"]*OPEN[asset]
        else:
            continue
        scale=round(scale,4)
        structures.append((p,box_for(p,boxes),scale))
    moving={id(b) for p,b,s in structures if b and (p["asset"] in DOORS or p["asset"] in ("market","market2"))}
    flexible=[(p,b) for p in layout["placements"]
              if region=="bravamar" and p["asset"] in ("tree","rock","crate","barrel","cart","bench","bonfire","cauldron")
              and (b:=box_for(p,boxes)) is not None]
    flexible_ids={id(b) for _,b in flexible}
    blocked=[b for b in boxes if id(b) not in moving|flexible_ids and b["id"] not in by_id]
    # Keep major road access and the starting position free.
    if region=="bravamar":
        blocked += [dict(x=0,z=-3,hx=47.5,hz=1.1,rot=0),
                    dict(x=0,z=8,hx=1.4,hz=7,rot=0),
                    dict(x=0,z=-1,hx=6,hz=6,rot=0)]
    roof_at={(p["x"],p["z"]):p for p in layout["placements"] if p["kind"]=="roof"}
    footprint_instances=[]
    stall_origins={(-23,7):(-22,6),(-25,9):(-27,7),(-20,10):(-17,8),(-23,13):(-22,12),(18,8):(18,8)}
    building_deltas={}
    for p,b,scale in sorted(structures,key=lambda row: (0 if row[0]["asset"] in ("market","market2") else 1 if row[0].get("service") in ("port","portshop","stable") else 2, -(row[1]["hx"]*row[1]["hz"]*row[2]**2) if row[1] else 0)):
        factor=scale/p["scale"]
        old=(p["x"],p["z"])
        p["scale"]=scale
        if b:
            for key in ("hx","hz","height"):
                b[key]=round(b[key]*factor,4)
        if b and id(b) in moving:
            preferred=stall_origins.get(old,old) if p["asset"] in ("market","market2") else old
            for x,z in candidates(*preferred):
                b.update(x=x,z=z)
                if fits(b,geometry,region) and all(not overlaps(b,o,2.0 if id(o) in moving else 1.05) for o in blocked):
                    p.update(x=x,z=z)
                    blocked.append(b)
                    break
            else:
                raise ValueError(f"No room for {region} {p.get('service',p['asset'])}")
        if p["asset"] in PROFILES:
            footprint_instances.append((p,b))
        if p.get("service"):
            building_deltas[p["service"]]=(p["x"]-old[0],p["z"]-old[1])
        if roof:=roof_at.get(old):
            roof.update(x=p["x"],z=p["z"],rotation=p["rotation"])
            # Seat the eaves on the building shell, using measured model dimensions.
            if p["asset"]=="house4":
                roof["scale_xyz"]=[round(v*scale,4) for v in (1.85,.90,1.83)]
                roof["y"]=round(5.10*scale,4)
            else:
                roof["scale_xyz"]=[round(v*scale,4) for v in (1.36,.78,1.12)]
                roof["y"]=round(5.18*scale,4)
            # Gables are independent terrain meshes in the original layout.
            # Rebuild their world vertices in the same frame as the moved roof.
            half_width,half_depth,eave,ridge=(3.91,4.58,5.08,7.68) if p["asset"]=="house4" else (2.06,2.23,5.15,6.99)
            ux,uz=axes(dict(rot=p["rotation"]))
            prefix=f"gable_{p['service']}_"
            for mesh in layout["meshes"]:
                if not mesh["id"].startswith(prefix):
                    continue
                depth=half_depth if mesh["id"].endswith("_front") else -half_depth
                mesh["vertices"]=[[round(p["x"]+scale*(x*ux[0]+depth*uz[0]),4),
                                   round(scale*y,4),
                                   round(p["z"]+scale*(x*ux[1]+depth*uz[1]),4)]
                                  for x,y in ((-half_width,eave),(half_width,eave),(0,ridge))]
    for p,b in flexible:
        if not any(overlaps(b,o,.2) for o in blocked if id(o) in moving):
            continue
        for x,z in candidates(p["x"],p["z"]):
            b.update(x=x,z=z)
            if fits(b,geometry,region) and all(not overlaps(b,o,.45) for o in [*blocked,*boxes] if o is not b):
                p.update(x=x,z=z)
                break
        else:
            raise ValueError(f"No placement for {p['asset']}")
    if npcs:
        services={"maia":"elder","iara":"guild","tovan":"weapons","elara":"armor","nilo":"potions",
                  "lume":"deco","sela":"residence","nara":"mill","dara":"wood","varo":"travel"}
        for p in layout["placements"]:
            if p["kind"]!="npc":
                continue
            b=box_for(p,boxes)
            if not b:
                continue
            dx,dz=building_deltas.get(services.get(p["id"]),(0,0))
            for x,z in candidates(p["x"]+dx,p["z"]+dz):
                b.update(x=x,z=z)
                if fits(b,geometry,region) and all(not overlaps(b,o,.45) for o in boxes if o is not b):
                    p.update(x=x,z=z)
                    by_id[p["id"]].update(x=x,z=z)
                    break
            else:
                raise ValueError(f"No placement for NPC {p['id']}")
        npc_text=json.dumps(npcs,indent=2,ensure_ascii=False)+"\n"
        for folder in (CLIENT,SERVER):
            (folder/"npcs.json").write_text(npc_text)
    # Use packing envelopes above, then replace them with player-height physical footprints.
    replaced={id(b) for _,b in footprint_instances if b}
    boxes=[b for b in boxes if id(b) not in replaced]
    for p,b in footprint_instances:
        asset,scale=p["asset"],p["scale"]
        key=b["id"] if b else p["id"]
        ux,uz=axes(dict(rot=p["rotation"]))
        for i,(x,z,hx,hz) in enumerate(PROFILES[asset]):
            boxes.append(dict(id=key if i==0 else f"{key}_ground_{i}",
                              x=round(p["x"]+scale*(x*ux[0]+z*uz[0]),4),
                              z=round(p["z"]+scale*(x*ux[1]+z*uz[1]),4),
                              hx=round(hx*scale,4),hz=round(hz*scale,4),
                              height=2.05,rot=p["rotation"]))
    # Align neighboring surfaces to the actual region seams, eliminating coplanar overlap.
    for mesh in layout["meshes"]:
        for v in mesh["vertices"]:
            if region=="bravamar" and mesh["id"] in ("terrain","shore","west_road","east_road"):
                v[0]=max(-47.5,min(47.5,v[0]))
            elif region=="forest" and mesh["id"] in ("forest_floor","trail_0") and v[0]>=46.5:
                v[0]=47.5
            elif region=="rust" and mesh["id"] in ("rust_floor","rust_trail_0") and v[0]<=-46.5:
                v[0]=-47.5
    geometry["boxes"]=boxes
    layout["architecture_scale"]=3
    save(layout_path,layout)
    for folder in (CLIENT,SERVER):
        save(folder/(filename+".json"),geometry)
