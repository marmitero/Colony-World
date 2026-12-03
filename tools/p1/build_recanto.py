"""Generate the Recanto do Cobre and migrate Ferrugem's global placements."""
import json
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CLIENT = ROOT / "client/world"
SERVER = ROOT / "server/internal/world"

ORIGIN_X = 47.5
FERRUGEM_X = 495
# Taper the playable outline at the existing regions, leaving a broad center.
SECTIONS = [
    [47.5, 107.5, -47.5, 41.5],
    [107.5, 167.5, -103, 97],
    [167.5, 347.5, -203, 197],
    [347.5, 407.5, -103, 97],
    [407.5, 447.5, -47.5, 41.5],
]


def read(folder, name):
    return json.loads((folder / (name + ".json")).read_text(encoding="utf-8"))


def save(folder, name, data):
    (folder / (name + ".json")).write_text(
        json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8"
    )


def mirror(name, data):
    save(CLIENT, name, data)
    save(SERVER, name, data)


def grid(name, bounds, origin_x=ORIGIN_X, color="#a0a46b"):
    xa, xb, za, zb = bounds
    xs = [xa + (xb - xa) * i / math.ceil((xb - xa) / 8) for i in range(math.ceil((xb - xa) / 8) + 1)]
    zs = [za + (zb - za) * i / math.ceil((zb - za) / 8) for i in range(math.ceil((zb - za) / 8) + 1)]
    vertices = [[round(x - origin_x, 3), 0, round(z, 3)] for z in zs for x in xs]
    faces = []
    for z in range(len(zs) - 1):
        for x in range(len(xs) - 1):
            i = z * len(xs) + x
            j = i + len(xs)
            faces.extend([[i, i + 1, j + 1], [i, j + 1, j]])
    return dict(id=name, vertices=vertices, faces=faces, color=color, variation=True)


def trail(name, points, width, color, height, origin_x=ORIGIN_X):
    samples = [points[0]]
    for (x, z), (nx, nz) in zip(points, points[1:]):
        steps = math.ceil(math.dist((x, z), (nx, nz)) / 8)
        samples.extend((x + (nx - x) * i / steps, z + (nz - z) * i / steps) for i in range(1, steps + 1))
    vertices, faces = [], []
    for i, (x, z) in enumerate(samples):
        a, b = samples[max(0, i - 1)], samples[min(len(samples) - 1, i + 1)]
        dx, dz = b[0] - a[0], b[1] - a[1]
        length = math.hypot(dx, dz)
        vertices.extend([[round(x - origin_x - dz * side * width / length, 3), height,
                          round(z + dx * side * width / length, 3)] for side in (-1, 1)])
        if i:
            faces.extend([[2*i-2, 2*i-1, 2*i], [2*i-1, 2*i+1, 2*i]])
    return dict(id=name, vertices=vertices, faces=faces, color=color, variation=True)


def main():
    regions = read(CLIENT, "regions")
    delta = FERRUGEM_X - regions["rust_offset"][0]
    regions["rust_offset"][0] = FERRUGEM_X
    regions["rust_boundary_x"] = 447.5
    regions["future_pvp_x"] += delta
    districts = regions.pop("northwest", None)
    if districts is None:
        districts = regions["districts"]
    regions["districts"] = [d for d in districts if d["id"] != "recanto"] + [
        dict(id="recanto", title="Recanto do Cobre · 5–9", origin=[ORIGIN_X, 0],
             bounds=SECTIONS[0], extensions=SECTIONS[1:])
    ]
    mirror("regions", regions)

    resources = [r for r in read(CLIENT, "resources") if not r["id"].startswith("recanto_")]
    mobs = [m for m in read(SERVER, "mobs") if not m["id"].startswith("recanto_")]
    for entity in resources + mobs:
        if entity["id"].startswith("rust_"):
            entity["x"] += delta
    npcs = [n for n in read(CLIENT, "npcs") if n["id"] != "recanto_prospectora"]
    meshes = [grid(f"recanto_{i}_floor", section) for i, section in enumerate(SECTIONS)]
    road = [(47.5,-3),(138,-3),(225,-3),(310,-3),(447.5,-3)]
    mine = [(109,-3),(136,-17),(179,-42),(215,-67),(267,-80),(315,-61),(352,-23),(386,-3)]
    clay = [(142,-3),(184,24),(218,58),(259,83),(303,74),(340,47),(376,13),(395,-3)]
    meshes.extend([
        trail("recanto_trail_road", road, 2.4, "#c0ad80", .026),
        trail("recanto_trail_mine", mine, 1.65, "#ae976d", .028),
        trail("recanto_trail_clay", clay, 1.65, "#ae976d", .028),
    ])
    items, boxes = [], []

    def place(id, asset, x, z, kind="prop", label="", source="", scale=1, solid=None):
        local_x = round(x - ORIGIN_X, 3)
        items.append(dict(id=id, asset=asset, x=local_x, y=0, z=z, rotation=0,
                          scale=scale, kind=kind, label=label, asset_source=source))
        if solid:
            hx, hz, height = solid
            boxes.append(dict(id=id, x=local_x, z=z, hx=hx, hz=hz, height=height, rot=0))

    place("recanto_post", "gazebo", 88, -10, "landmark", "Posto de Prospecção")
    place("recanto_mine", "arch", 215, -73, "landmark", "Mina Rasa")
    place("recanto_clay", "cart", 261, 89, "landmark", "Barreiro do Cobre", solid=(1, .65, 1))
    place("recanto_prospectora", "npc_ranger", 87, -7, "npc", solid=(.325, .325, 1.75))
    npcs.append(dict(id="recanto_prospectora", name="Iria", role="Prospectora", x=87, z=-7,
                     asset="npc_ranger", color="#edcc9a", region="recanto",
                     bio="Mapeia os veios superficiais a leste de Bravamar.",
                     dialog="Ao norte fica a Mina Rasa, onde há cobre. Ao sul, procure as jazidas de argila no Barreiro. Leve uma picareta. A estrada central segue para Ferrugem."))
    for item, asset, source, label, points in [
        ("copper_ore", "rock", "", "Veio de cobre", [(135,-16),(170,-35),(197,-55),(208,-78),(240,-73),(269,-87),(291,-73),(339,-50)]),
        ("meadow_clay", "boulder", "rust", "Argila do Recanto", [(167,23),(201,46),(218,66),(249,76),(272,90),(302,67),(329,52),(358,25)]),
    ]:
        for index, (x, z) in enumerate(points):
            id = f"recanto_{item}_{index:02d}"
            place(id, asset, x, z, "resource", label, source, .7, (.6, .6, 1))
            resources.append(dict(id=id, name=label, item=item, tool="pickaxe", x=x, z=z,
                                  tier=1, capacity=4, interval_ms=6500, respawn_ms=150000))
    for species, label, level, points in [
        ("rock_crab", "Caranguejo do veio", 6, [(164,-52),(190,-78),(235,-95),(275,-111),(220,93),(288,100)]),
        ("rust_raider", "Salteador do Recanto", 8, [(308,-84),(338,-75),(286,117),(327,92),(356,66)]),
    ]:
        for index, (x, z) in enumerate(points):
            id = f"recanto_{species}_{index:02d}"
            place(id, species, x, z, "creature", label, "rust")
            items[-1]["level"] = level
            mobs.append(dict(id=id, species=species, name=label, level=level, x=x, z=z))

    rng = random.Random("recanto")
    for index in range(320):
        xa, xb, za, zb = SECTIONS[rng.randrange(len(SECTIONS))]
        x, z = round(rng.uniform(xa+2, xb-2), 2), round(rng.uniform(za+2, zb-2), 2)
        if abs(z+3)<7 or any(math.dist((x, z), (p["x"]+ORIGIN_X, p["z"]))<4 for p in items):
            continue
        asset = rng.choice(["tree", "rock", "grass", "bush", "flowers"])
        if asset in ("tree", "rock"):
            # Leave the marked secondary paths unobstructed.
            if any(abs(x-px)<12 and abs(z-pz)<12 for px, pz in mine+clay):
                continue
        place(f"recanto_prop_{index:03d}", asset, x, z, scale=round(rng.uniform(.65,1.2),2))

    save(CLIENT, "recanto", dict(meshes=meshes, placements=items))
    mirror("recanto_collision", dict(version=1, spawn=[4,-3], bounds=[0,400,-203], max_z=197,
                                   radius=.32, arena=dict(center=[0,0], radius=-1), piers=[], boxes=boxes))
    mirror("resources", resources)
    mirror("npcs", npcs)
    save(SERVER, "mobs", mobs)


if __name__ == "__main__":
    main()
