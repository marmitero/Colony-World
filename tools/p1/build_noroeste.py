"""Generate the safe Encosta das Brasas and the Muralha Rubra PvP pilot."""
import math
import random

from build_recanto import CLIENT, SERVER, grid, mirror, read, save, trail

AREAS = {
    "encosta": {
        "title": "Encosta das Brasas · 12–16",
        "edge": -402,
        "floor": "#918665",
        "roads": [
            [(-430,-40),(-467,-50),(-520,-66),(-572,-93),(-627,-89),(-685,-65),(-735,-40)],
            [(-503,-40),(-546,-11),(-596,22),(-646,35),(-702,9),(-750,-40)],
        ],
        "landmarks": [
            ("posto", "gazebo", -430, -47, "Posto da Encosta"),
            ("forno", "smith", -527, -76, "Forno Desativado"),
            ("vigia", "gazebo", -778, -48, "Vigia das Brasas"),
        ],
        "npcs": [
            ("encosta_inspetora", "Sabela", "Inspetora da Encosta", -432, -44,
             "A estrada central é a rota das caravanas. As galerias ao norte guardam ferro e pedra."),
            ("encosta_vigia", "Narael", "Guarda da fronteira", -778, -44,
              "O arco adiante marca a Muralha Rubra. Outros jogadores podem atacar você depois da divisa.")
        ],
        "iron": [(-522,-83),(-558,-98),(-597,-104),(-696,20),(-630,48),(-663,47)],
        "stone": [(-535,-64),(-590,-85),(-645,-96),(-549,-6),(-601,32),(-650,24)],
        "mobs": [("cave_bat", "Morcego das Brasas", 13, [(-550,-105),(-577,-110),(-616,-111),(-652,-124)]),
                 ("rock_crab", "Caranguejo das Cinzas", 14, [(-558,14),(-595,48),(-644,65),(-680,25)])],
    },
    "muralha": {
        "title": "Muralha Rubra · 15–20",
        "edge": -802,
        "floor": "#98736a",
        "roads": [
            [(-837,-40),(-885,-61),(-926,-87),(-980,-104),(-1031,-105),(-1096,-81),(-1150,-40)],
            [(-867,-40),(-908,-9),(-962,26),(-1017,45),(-1068,34),(-1135,-13),(-1163,-40)],
        ],
        "landmarks": [
            ("portao", "arch", -803, -40, "Portão da Muralha · PvP ativo"),
            ("patio", "smith", -930, -78, "Pátio dos Veios"),
            ("posto", "gazebo", -1044, 36, "Posto Abandonado"),
        ],
        "npcs": [
            ("muralha_sentinela", "Ivara", "Sentinela desertora", -1041, 33,
             "Os veios do pátio rendem mais. Se o caminho estiver tomado, a trilha sul passa pelo posto abandonado.")
        ],
        "iron": [(-916,-78),(-928,-87),(-941,-88),(-958,-97),(-980,-113),(-1000,-105),
                 (-1015,-113),(-1038,-111),(-1080,-87),(-1098,-90),(-988,30),(-1015,51),(-1046,49),(-1077,40)],
        "stone": [(-902,-77),(-958,-87),(-992,-124),(-984,39),(-1061,50),(-1090,40)],
        "mobs": [("rust_raider", "Salteador da Muralha", 17, [(-906,-99),(-938,-112),(-974,-126),(-1023,-133),(-1072,-115),(-1101,-102)]),
                 ("rock_crab", "Caranguejo do Ferro", 16, [(-937,28),(-986,55),(-1029,64),(-1068,67),(-1092,38)])],
    },
}


def build():
    region_data = read(CLIENT, "regions")
    prefixes = tuple(key + "_" for key in AREAS)
    region_data["districts"] = [d for d in region_data["districts"] if d["id"] not in AREAS]
    resources = [r for r in read(CLIENT, "resources") if not r["id"].startswith(prefixes)]
    npcs = [n for n in read(CLIENT, "npcs") if n.get("region") not in AREAS]
    mobs = [m for m in read(SERVER, "mobs") if not m["id"].startswith(prefixes)]
    for key, area in AREAS.items():
        east = area["edge"]
        west = east - 400
        sections = [[west,west+56,-76,-10], [west+56,west+105,-110,35],
                    [west+105,east-105,-240,160], [east-105,east-55,-110,35],
                    [east-55,east,-76,-10]]
        district = dict(id=key, title=area["title"], origin=[west, 0], bounds=sections[0], extensions=sections[1:])
        if key == "muralha":
            district["pvp"] = True
        region_data["districts"].append(district)
        meshes = [grid(f"{key}_{i}_floor", bounds, west, area["floor"]) for i, bounds in enumerate(sections)]
        paths = [[(west, -40), (east, -40)], *area["roads"]]
        for i, path in enumerate(paths):
            meshes.append(trail(f"{key}_trail_{i}", path, 2.4 if i == 0 else 1.6,
                                "#b39c7c" if i == 0 else "#ac8d6c", .026+i*.002, west))
        items, boxes = [], []

        def place(id, asset, x, z, kind="prop", label="", source="", scale=1, rotation=0, solid=None):
            items.append(dict(id=id, asset=asset, asset_source=source, x=x-west, y=0, z=z,
                              kind=kind, label=label, scale=scale, rotation=rotation))
            if solid:
                hx, hz, height = solid
                boxes.append(dict(id=id, x=x-west, z=z, hx=hx, hz=hz, height=height, rot=rotation))

        for id, asset, x, z, label in area["landmarks"]:
            place(f"{key}_{id}", asset, x, z, "landmark", label, scale=1.35,
                  rotation=90 if id == "portao" else 0, solid=(2, 1.5, 2.1) if asset == "smith" else None)
        for id, name, role, x, z, dialog in area["npcs"]:
            place(id, "npc_ranger", x, z, "npc", solid=(.325,.325,1.75))
            npcs.append(dict(id=id, name=name, role=role, x=x, z=z, asset="npc_ranger",
                             color="#eccb91", region=key, bio=role + ".", dialog=dialog))
        for item, asset, label, points in [
            ("iron_ore", "iron_vein", "Veio de ferro", area["iron"]),
            ("rust_stone", "boulder", "Pedra da fornalha", area["stone"]),
        ]:
            for i, (x, z) in enumerate(points):
                id = f"{key}_{item}_{i:02d}"
                place(id, asset, x, z, "resource", label, "rust", .7, solid=(.6,.6,1.1))
                resources.append(dict(id=id, name=label, item=item, tool="pickaxe", x=x, z=z, tier=2,
                                      capacity=6 if key == "muralha" and item == "iron_ore" else 4,
                                      interval_ms=7000, respawn_ms=180000))
        for species, label, level, points in area["mobs"]:
            for i, (x, z) in enumerate(points):
                id = f"{key}_{species}_{i:02d}"
                place(id, species, x, z, "creature", label, "rust")
                items[-1]["level"] = level
                mobs.append(dict(id=id, species=species, name=label, level=level, x=x, z=z))
        if key == "muralha":
            for x in [east-6, east-12, east-18]:
                for z in [-52, -28]:
                    place(f"{key}_rampart_{x}_{z}", "cliff_rock", x, z, "fortification", source="rust",
                          scale=2.0, solid=(2.0,1.8,3.5))
        rng = random.Random(key)
        for i in range(300):
            xa, xb, za, zb = rng.choice(sections)
            x, z = round(rng.uniform(xa+3, xb-3),2), round(rng.uniform(za+3, zb-3),2)
            if abs(z+40)<9 or any(math.dist((x,z),(p["x"]+west,p["z"]))<5 for p in items):
                continue
            asset = rng.choice(["cliff_rock", "dead_tree", "boulder", "grass", "bush"])
            source = "rust" if asset in ("cliff_rock", "dead_tree", "boulder") else ""
            place(f"{key}_prop_{i:03d}", asset, x, z, source=source, scale=round(rng.uniform(.65,1.2),2))
        save(CLIENT, key, dict(meshes=meshes, placements=items))
        mirror(key + "_collision", dict(version=1, spawn=[390,-40], bounds=[0,400,-240],
                                         max_z=160, radius=.32, arena=dict(center=[0,0],radius=-1), piers=[], boxes=boxes))
    mirror("regions", region_data)
    mirror("resources", resources)
    mirror("npcs", npcs)
    save(SERVER, "mobs", mobs)


if __name__ == "__main__":
    build()
