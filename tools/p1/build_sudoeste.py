"""Build the P2.3 land route, using the same coordinates in Go and Godot."""
import math
import random

from build_recanto import CLIENT, SERVER, grid, mirror, read, save, trail


REGIONS = {
    "varzea": {
        "title": "Várzea dos Salgueiros · 8–14",
        "sections": [
            (-125, -76, 41.5, 85), (-201, -40, 85, 129),
            (-337, 63, 129, 348), (-290, -132, 348, 398), (-246, -184, 398, 441.5),
        ],
        "roads": [
            [(-108.5, 41.5), (-108.5, 52), (-106, 62), (-106, 105), (-155, 148), (-189, 198), (-189, 272),
             (-215, 334), (-215, 441.5)],
            [(-155, 148), (-120, 167), (-72, 194), (-37, 191)],
            [(-189, 272), (-237, 292), (-277, 316)],
        ],
        "colors": ("#768c58", "#b4a677"),
        "water": [(-337, -192, 220, 228), (-186, 63, 220, 228)],
        "bridges": [((-189, 218), (-189, 230))],
        "landmarks": [
            ("cais", "gazebo", -179, 213, "Cais dos Salgueiros"),
            ("gramado", "gazebo", -282, 316, "Abrigo do Campo Baixo"),
        ],
        "npcs": [
            ("varzea_barqueiro", "Elias", "Barqueiro dos Salgueiros", -182, 214, "npc_ranger",
             "A ponte da estrada leva ao Charco. Nas margens há ervas e peixes de água doce."),
        ],
        "resources": {
            "dew_herb": [(-104, 157), (-82, 184), (-56, 190), (-149, 191), (-238, 295), (-275, 314)],
            "pine_log": [(-71, 161), (-130, 185), (-280, 302), (-255, 316)],
            "tide_fish": [(-181, 218.3), (-169, 218.3), (-154, 218.3), (-200, 229.7), (-218, 229.7)],
        },
        "mobs": [
            ("pig", "Javali da Várzea", 10, [(-107, 178), (-69, 178), (-49, 200), (-252, 276), (-268, 330)]),
            ("rock_crab", "Caranguejo do Rio", 12, [(-143, 201), (-132, 204), (-220, 264), (-247, 320)]),
        ],
        "props": [("pine", "forest"), ("fern", "forest"), ("tree", ""), ("grass", ""), ("bush", "")],
    },
    "charco": {
        "title": "Charco das Lanternas · 14–21",
        "sections": [
            (-246, -184, 441.5, 489), (-310, -145, 489, 539),
            (-475, -75, 539, 746), (-459, -288, 746, 799), (-410, -340, 799, 841.5),
        ],
        "roads": [
            [(-215, 441.5), (-215, 498), (-242, 553), (-270, 589), (-270, 643),
             (-315, 696), (-360, 751), (-375, 800), (-375, 841.5)],
            [(-242, 553), (-196, 567), (-148, 589), (-137, 629), (-174, 672), (-315, 696)],
            [(-270, 643), (-324, 654), (-367, 685), (-404, 708)],
        ],
        "colors": ("#68704e", "#9e8d65"),
        "water": [(-352, -273, 604, 628), (-267, -170, 604, 628),
                  (-441, -382, 669, 698), (-133, -96, 650, 686)],
        "bridges": [((-270, 602), (-270, 630))],
        "landmarks": [
            ("santuario", "arch", -304, 687, "Santuário das Lanternas"),
            ("posto", "gazebo", -366, 766, "Posto da Boticária"),
        ],
        "npcs": [
            ("charco_boticaria", "Líria", "Boticária itinerante", -359, 767, "npc_wizard",
             "Cogumelos crescem nas margens altas. Minha irmã Ione recebe os viajantes em Porto Junco."),
        ],
        "resources": {
            "wild_mushroom": [(-183, 582), (-162, 592), (-139, 624), (-185, 670), (-324, 656), (-378, 710)],
            "meadow_fiber": [(-189, 574), (-164, 661), (-336, 669), (-358, 686), (-407, 716), (-415, 727)],
            "meadow_clay": [(-293, 637), (-318, 638), (-345, 637), (-195, 636), (-209, 632)],
        },
        "mobs": [
            ("slime", "Lodo das Lanternas", 16, [(-198, 585), (-156, 579), (-148, 646), (-341, 685), (-359, 703)]),
            ("cave_bat", "Morcego do Santuário", 18, [(-301, 699), (-325, 705), (-339, 714), (-397, 729)]),
        ],
        "props": [("dead_tree", "rust"), ("fern", "forest"), ("grass", ""), ("boulder", "rust"), ("bush", "")],
    },
    "porto_junco": {
        "title": "Porto Junco · cidade costeira",
        "spawn": (-370, 947),
        "prop_attempts": 115,
        "houses": [(-422, 927, "house3"), (-325, 932, "house4"), (-425, 975, "house2"),
                   (-316, 976, "house3"), (-393, 899, "house4")],
        "sections": [
            (-410, -340, 841.5, 870), (-454, -308, 870, 908),
            (-475, -275, 908, 998), (-444, -294, 998, 1025), (-409, -332, 1025, 1041.5),
        ],
        "roads": [
            [(-375, 841.5), (-375, 912), (-375, 947)],
            [(-475, 947), (-314, 947)], [(-375, 947), (-375, 1008)],
        ],
        "colors": ("#8b905d", "#bda67b"),
        "water": [(-444, -294, 1002, 1025), (-409, -332, 1025, 1041.5)],
        "bridges": [((-375, 998), (-375, 1019))],
        "landmarks": [
            ("mercearia", "market2", -399, 932, "Mercado do Junco", (2.6, 1.4, 2.8)),
            ("botica", "house2", -353, 931, "Botica de Ione", (3.3, 3.3, 4)),
            ("cozinha", "inn", -352, 979, "Cozinha do Cais", (5.3, 4.5, 5)),
            ("estaleiro", "sawmill", -396, 982, "Estaleiro do Junco", (4.5, 3.5, 4)),
            ("torre", "tower", -308, 922, "Vigia do Porto", (3, 3, 6)),
            ("cais", "gazebo", -375, 995, "Cais de Porto Junco"),
        ],
        "npcs": [
            ("porto_intendente", "Celina", "Intendente de Porto Junco", -370, 943, "npc_cleric",
             "Registre sua chegada junto à praça. A estrada a oeste leva à Costa das Marés."),
            ("porto_corretor", "Baltasar", "Corretor do Junco", -399, 937, "npc_rogue",
             "Posso abrir o mercado para ordens e retiradas."),
            ("porto_boticaria", "Ione", "Boticária do Porto", -353, 937, "npc_wizard",
             "Trago provisões da botica. Se trouxer ervas, você pode preparar chá aqui."),
            ("porto_cozinheiro", "Lauro", "Cozinheiro do Cais", -351, 972, "npc_cleric",
             "Use peixe fresco e água na cozinha. Elias conhece bons pontos de pesca na Várzea."),
            ("porto_estaleira", "Mélia", "Mestre do estaleiro", -395, 975, "npc_ranger",
             "Por enquanto o estaleiro recebe viajantes por terra. A rota da Costa segue pelo oeste."),
        ],
        "resources": {},
        "mobs": [],
        "props": [("tree", ""), ("grass", ""), ("flowers", ""), ("bush", "")],
    },
    "costa_mares": {
        "title": "Costa das Marés · 20–28",
        "sections": [
            (-875, -826, 887, 1007), (-826, -777, 827, 1082),
            (-777, -577, 747, 1147), (-577, -525, 827, 1077), (-525, -475, 914, 984),
        ],
        "roads": [
            [(-475, 947), (-550, 947), (-610, 956), (-668, 982), (-719, 990), (-749, 991)],
            [(-610, 956), (-656, 932), (-706, 889), (-777, 893), (-827, 940), (-856, 952)],
            [(-668, 982), (-626, 1012), (-620, 1045)],
        ],
        "colors": ("#a3a273", "#bea77d"),
        "water": [(-875, -826, 975, 1007), (-826, -777, 985, 1082),
                  (-777, -577, 1052, 1147), (-577, -525, 1019, 1077)],
        "bridges": [],
        "landmarks": [
            ("farol", "tower", -847, 951, "Farol das Marés", (3.1, 3.1, 6)),
            ("rancho", "gazebo", -616, 1046, "Rancho das Redes"),
        ],
        "npcs": [
            ("costa_guia", "Délia", "Guia das Marés", -612, 1045, "npc_ranger",
             "Rente à margem há cardumes. Os sal-gema ficam acima da praia, perto do farol."),
        ],
        "resources": {
            "rock_salt": [(-789, 926), (-808, 917), (-826, 923), (-847, 933), (-797, 958), (-765, 960)],
            "tide_fish": [(-637, 1050.3), (-623, 1050.3), (-601, 1050.3), (-705, 1050.3), (-812, 983.3)],
            "meadow_fiber": [(-647, 1007), (-658, 1018), (-721, 1011), (-575, 979)],
        },
        "mobs": [
            ("rock_crab", "Caranguejo das Marés", 22, [(-652, 1030), (-695, 1034), (-725, 1025), (-753, 1014), (-804, 968)]),
            ("rust_raider", "Salteador da Costa", 24, [(-678, 896), (-722, 874), (-757, 908), (-791, 904), (-822, 899)]),
        ],
        "props": [("rock", ""), ("fern", "forest"), ("grass", ""), ("dead_tree", "rust"), ("boulder", "rust")],
    },
}

RESOURCES = {
    "dew_herb": ("fern", "forest", "Erva do orvalho", "hand", 1),
    "pine_log": ("pine", "forest", "Pinheiro da várzea", "axe", 1),
    "tide_fish": ("barrel", "", "Cesto de pesca", "hand", 1),
    "wild_mushroom": ("mushroom", "forest", "Cogumelo silvestre", "hand", 1),
    "meadow_fiber": ("wheat", "", "Fibra das margens", "hand", 1),
    "meadow_clay": ("boulder", "rust", "Argila do charco", "pickaxe", 1),
    "rock_salt": ("salt_vein", "rust", "Sal-gema", "pickaxe", 2),
}


def contains(bounds, x, z, margin=0):
    xa, xb, za, zb = bounds
    return xa-margin <= x < xb+margin and za-margin <= z <= zb+margin


def near_path(x, z, path, clearance):
    for (ax, az), (bx, bz) in zip(path, path[1:]):
        dx, dz = bx-ax, bz-az
        fraction = max(0, min(1, ((x-ax)*dx+(z-az)*dz)/(dx*dx+dz*dz)))
        if math.hypot(x-ax-dx*fraction, z-az-dz*fraction) < clearance:
            return True
    return False


def build_region(key, area, npcs, resources, mobs, resource_catalog=RESOURCES):
    sections = area["sections"]
    west = min(s[0] for s in sections)
    east = max(s[1] for s in sections)
    north = min(s[2] for s in sections)
    south = max(s[3] for s in sections)
    floor, road = area["colors"]
    mesh = [grid(f"{key}_{i}_floor", section, west, floor) for i, section in enumerate(sections)]
    for i, path in enumerate(area["roads"]):
        mesh.append(dict(trail(f"{key}_trail_{i}", path, 2.7 if i == 0 else 1.6,
                               road, .028+i*.002, west), stream=True))
    for i, (bounds, color) in enumerate(area.get("patches", [])):
        surface = grid(f"{key}_terrain_{i}", bounds, west, color)
        for vertex in surface["vertices"]:
            vertex[1] = .012
        mesh.append(dict(surface, stream=True))
    water = area["water"]
    items, boxes = [], []

    def box(id, x, z, hx, hz, height, rot=0):
        boxes.append(dict(id=id, x=x-west, z=z, hx=hx, hz=hz, height=height, rot=rot))

    def place(id, asset, x, z, kind="prop", label="", source="", scale=1, solid=None, rot=0):
        if not any(contains(s, x, z) for s in sections):
            raise ValueError(f"{id} is outside {key}")
        items.append(dict(id=id, asset=asset, asset_source=source, kind=kind, label=label,
                          x=x-west, y=0, z=z, scale=scale, rotation=rot))
        if solid:
            box(id, x, z, *solid, rot=rot)

    for i, bounds in enumerate(water):
        xa, xb, za, zb = bounds
        surface = grid(f"{key}_water_{i}", bounds, west, "#537d79")
        surface.update(water=True, variation=False)
        for vertex in surface["vertices"]:
            vertex[1] = .016
        mesh.append(surface)
        if key == "porto_junco" and i == 0:
            # Leave a narrow walkable platform to the end of the quay.
            for suffix, lo, hi in [("w", xa, -378), ("e", -372, xb)]:
                box(f"{key}_water_{suffix}", (lo+hi)/2, (za+zb)/2, (hi-lo)/2, (zb-za)/2, .5)
            box(f"{key}_quay_end", -375, 1022, 3, 3, .5)
        else:
            box(f"{key}_water_{i}", (xa+xb)/2, (za+zb)/2, (xb-xa)/2, (zb-za)/2, .5)
    for i, path in enumerate(area["bridges"]):
        if key != "porto_junco":
            # The span is visually wet under the deck and remains open for movement.
            (x, za), (_, zb) = path
            extra = grid(f"{key}_water_span_{i}", (x-3, x+3, za+2, zb-2), west, "#537d79")
            extra.update(water=True, variation=False)
            for vertex in extra["vertices"]:
                vertex[1] = .016
            mesh.append(extra)
        mesh.append(dict(trail(f"{key}_deck_{i}", path, 2.85, "#8f754e", .043, west), stream=True))
        (x, za), (_, zb) = path
        for side in [-1, 1]:
            for dz in range(1, round(zb-za), 2):
                place(f"{key}_rail_{i}_{side}_{dz}", "fence", x + side*2.6, za + dz,
                      "decor", scale=.9, rot=90)

    for name, asset, x, z, label, *solid in area["landmarks"]:
        place(f"{key}_{name}", asset, x, z, "landmark", label, scale=1.35, solid=solid[0] if solid else None)
    for i, (x, z, asset) in enumerate(area.get("houses", [])):
        place(f"{key}_casa_{i}", asset, x, z, "building", scale=1.35, solid=(3.3, 3.3, 4))
    for id, name, role, x, z, asset, dialog in area["npcs"]:
        place(id, asset, x, z, "npc", solid=(.325, .325, 1.75))
        npcs.append(dict(id=id, name=name, role=role, x=x, z=z, color="#edcc9a", region=key,
                         asset=asset, bio=role + ".", dialog=dialog))
    for item, points in area["resources"].items():
        asset, source, label, tool, tier = resource_catalog[item]
        for i, (x, z) in enumerate(points):
            id = f"{key}_{item}_{i:02d}"
            place(id, asset, x, z, "resource", label, source, .75, (.45, .45, 1))
            resources.append(dict(id=id, name=label, item=item, tool=tool, tier=tier, x=x, z=z,
                                  capacity=4, interval_ms=7000, respawn_ms=160000))
    for species, label, level, points in area["mobs"]:
        source = "forest" if species in ("slime", "pig", "deer") else "rust"
        for i, (x, z) in enumerate(points):
            id = f"{key}_{species}_{i:02d}"
            place(id, species, x, z, "creature", label, source)
            items[-1]["level"] = level
            mobs.append(dict(id=id, species=species, name=label, level=level, x=x, z=z))
    rng = random.Random(key)
    for i in range(area.get("prop_attempts", 300)):
        xa, xb, za, zb = rng.choice(sections)
        x, z = round(rng.uniform(xa+2, xb-2), 2), round(rng.uniform(za+2, zb-2), 2)
        if any(contains(b, x, z, 1.4) for b in water):
            continue
        if any(near_path(x, z, p, 4.4) for p in area["roads"]):
            continue
        if any(math.hypot(x-p["x"]-west, z-p["z"])<5 for p in items):
            continue
        asset, source = rng.choice(area["props"])
        place(f"{key}_prop_{i:03d}", asset, x, z, source=source, scale=round(rng.uniform(.65, 1.2), 2))

    save(CLIENT, key, dict(meshes=mesh, placements=items))
    spawn_x, spawn_z = area.get("spawn", area["roads"][0][0])
    spawn = [spawn_x-west, spawn_z]
    mirror(key+"_collision", dict(version=1, spawn=spawn, bounds=[0, east-west, north], max_z=south,
                                  radius=.32, boxes=boxes, piers=[], arena=dict(center=[0, 0], radius=-1)))
    return dict(id=key, title=area["title"], origin=[west, 0], bounds=sections[0], extensions=sections[1:])


def main():
    region_data = read(CLIENT, "regions")
    prefixes = tuple(key + "_" for key in REGIONS)
    npcs = [n for n in read(CLIENT, "npcs") if n.get("region") not in REGIONS]
    resources = [r for r in read(CLIENT, "resources") if not r["id"].startswith(prefixes)]
    mobs = [m for m in read(SERVER, "mobs") if not m["id"].startswith(prefixes)]
    region_data["districts"] = [d for d in region_data["districts"] if d["id"] not in REGIONS]
    for key, area in REGIONS.items():
        region_data["districts"].append(build_region(key, area, npcs, resources, mobs))
    forest = read(CLIENT, "forest")
    forest["meshes"] = [mesh for mesh in forest["meshes"] if mesh["id"] != "trail_varzea"]
    forest["meshes"].append(dict(trail("trail_varzea", [(-13.5, -2), (-13.5, 44.5)], 1.6,
                                      "#b4a677", .04, 0), stream=True))
    save(CLIENT, "forest", forest)
    mirror("regions", region_data)
    mirror("npcs", npcs)
    mirror("resources", resources)
    save(SERVER, "mobs", mobs)


if __name__ == "__main__":
    main()
