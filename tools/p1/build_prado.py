"""Generate Prado layout and mirrored runtime catalogs from existing CC0 assets."""
import json
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CLIENT = ROOT / "client/world"
SERVER = ROOT / "server/internal/world"
rng = random.Random(110)
offset = (-190, -3)
meshes, placements, boxes = [], [], []
paths = [
    ([(47.5, 0), (35, .2), (24, 4), (11, 0), (-4, -3), (-17, 1), (-31, 2), (-47.5, -2)], 2.2),
    ([(24, 4), (19, 10), (12, 17), (4, 19), (-5, 18)], 1.35),
    ([(11, 0), (6, -9), (1, -18), (-10, -21)], 1.3),
]

def save(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n")

def grid(name, color, xs, zs, height):
    vertices = [[x, height, z] for z in zs for x in xs]
    faces = []
    for row in range(len(zs) - 1):
        for col in range(len(xs) - 1):
            i = row * len(xs) + col
            faces += [[i, i+1, i+len(xs)+1], [i, i+len(xs)+1, i+len(xs)]]
    meshes.append(dict(id=name, color=color, variation=True, vertices=vertices, faces=faces))

def place(asset, x, z, *, scale=1, kind="prop", label="", solid=None, rotation=0,
          source="", y=0, **extra):
    key = f"prado_{kind}_{len(placements):03d}"
    placements.append(dict(id=key, asset=asset, asset_source=source, x=round(x, 2), z=round(z, 2),
                           y=y, rotation=rotation, scale=scale, kind=kind, label=label, **extra))
    if solid:
        boxes.append(dict(id=key, x=round(x, 2), z=round(z, 2), hx=solid[0]*scale,
                          hz=solid[1]*scale, height=solid[2]*scale, rot=rotation))

def path_distance(x, z):
    best = float("inf")
    for points, width in paths:
        for a,b in zip(points, points[1:]):
            dx, dz = b[0]-a[0], b[1]-a[1]
            t = max(0, min(1, ((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz)))
            best = min(best, math.hypot(x-a[0]-dx*t, z-a[1]-dz*t)-width)
    return best

grid("prado_floor", "#a1aa5e", [-47.5, *range(-44, 47, 4), 47.5], list(range(-48,49,4)), 0)
for number, (points, width) in enumerate(paths):
    vertices, faces = [], []
    for i,(x,z) in enumerate(points):
        a,b = points[max(0,i-1)], points[min(len(points)-1,i+1)]
        dx,dz = b[0]-a[0],b[1]-a[1]
        length = math.hypot(dx,dz)
        vertices += [[x-dz/length*width,.023+number*.003,z+dx/length*width],
                     [x+dz/length*width,.023+number*.003,z-dx/length*width]]
        if i:
            faces += [[2*i-2,2*i-1,2*i],[2*i-1,2*i+1,2*i]]
    meshes.append(dict(id=f"prado_trail_{number}",color="#c6ad7d",variation=True,vertices=vertices,faces=faces))
grid("prado_connector", "#c6ad7d", [47.5, 51, 55.5], [-2, 2], .020)
grid("prado_crop_field", "#91704a", list(range(-20,-3,2)), list(range(20,31,2)), .016)
grid("prado_clay_bank", "#a5785f", list(range(-18,3,2)), list(range(-29,-20,2)), .017)

# The farm entrance faces the side trail, with a vacant yard and split fences.
place("house3",-15,34,solid=(2.5,2.5,4),rotation=180)
place("house2",-25,24,scale=.8,solid=(1.8,2.9,5.3),rotation=90)
place("well",-8,17,solid=(.65,.65,2))
place("hay",-21,20,scale=.9)
place("hay",-22,19,scale=.75)
place("cart",-2,23,solid=(1.1,.6,1.2),rotation=25)
place("crate",-20,32,solid=(.45,.45,.8))
for z in [19,31]:
    for x in range(-20,-3,2):
        if z==19 and x in [-10,-8,-6]:
            continue
        place("fence",x,z,solid=(1.05,.10,1))
for x in [-21,-3]:
    for z in range(21,30,2):
        place("fence",x,z,solid=(1.05,.10,1),rotation=90)
for z in [21.5,22.15,27.8,28.45,29.1]:
    for column in range(22):
        x = -19 + column*.64
        if rng.random() < .12:
            continue
        place("wheat",x+rng.uniform(-.12,.12),z+rng.uniform(-.12,.12),scale=1.25,
              rotation=rng.randrange(360))
for x in [-17,-11,-5]:
    place("wheat",x,25,kind="resource",label="Trigo silvestre",scale=.9,item="wheat",tool="hand")
for x,z in [(32,9),(27,14),(18,-12),(10,-16),(-27,12),(-34,13),(-28,-16)]:
    place("fern",x,z,kind="resource",label="Fibra do prado",source="forest",item="meadow_fiber",tool="hand")
for x,z in [(-15,-26),(-9,-25),(-3,-24),(0,-27),(-18,-28)]:
    place("boulder",x,z,scale=.42,kind="resource",label="Argila do prado",source="rust",
          solid=(.7,.7,1.2),item="meadow_clay",tool="pickaxe")
for asset,source,label,level,points,y in [
    ("pig","forest","Porco feral",5,[(29,-9),(22,-13),(32,-15),(20,14)],0),
    ("bee","forest","Abelha do prado",6,[(17,22),(14,26),(8,24),(1,30)],.7),
    ("rust_raider","rust","Bandido do prado",8,[(-29,-10),(-34,-15),(-38,-18),(-36,-9)],0),
]:
    for x,z in points:
        place(asset,x,z,source=source,kind="creature",label=label,level=level,y=y)

for _ in range(190):
    x,z = rng.uniform(-45,45),rng.uniform(-42,42)
    if path_distance(x,z) < 1.2 or (-26<x<1 and 17<z<36) or (-20<x<4 and -31<z<-20):
        continue
    if any(math.hypot(x-p["x"],z-p["z"]) < 2.3 for p in placements):
        continue
    asset = rng.choice(["grass","grass","flowers","bush","tree","rock"])
    solid = {"tree":(.32,.32,3),"rock":(.55,.55,1)}.get(asset)
    place(asset,x,z,scale=round(rng.uniform(.6,1.25),2),rotation=rng.randrange(360),solid=solid)
save(CLIENT/"prado.json",dict(meshes=meshes,placements=placements))
collision = dict(version=1,spawn=[41,0],bounds=[-47.5,47.5,-44.5],max_z=44.5,
                 radius=.32,arena=dict(center=[0,0],radius=-1),piers=[],boxes=boxes)
for folder in [CLIENT,SERVER]:
    save(folder/"prado_collision.json",collision)
    regions=json.loads((folder/"regions.json").read_text())
    regions.update(prado_offset=offset,prado_boundary_x=-142.5)
    save(folder/"regions.json",regions)
mobs=[m for m in json.loads((SERVER/"mobs.json").read_text()) if not m["id"].startswith("prado_")]
resources=[r for r in json.loads((CLIENT/"resources.json").read_text()) if not r["id"].startswith("prado_")]
for p in placements:
    x,z = round(p["x"]+offset[0],2),round(p["z"]+offset[1],2)
    if p["kind"]=="creature":
        mobs.append(dict(id=p["id"],species=p["asset"],name=p["label"],level=p["level"],x=x,z=z))
    if p["kind"]=="resource":
        resources.append(dict(id=p["id"],name=p["label"],item=p["item"],tool=p["tool"],x=x,z=z,
                              tier=1,capacity=4,interval_ms=6500,respawn_ms=180000))
save(SERVER/"mobs.json",mobs)
for folder in [CLIENT,SERVER]:
    save(folder/"resources.json",resources)
print(len(placements),"placements;",len(boxes),"colliders")
