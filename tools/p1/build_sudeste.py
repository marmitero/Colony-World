"""Generate the P2.4 layouts and collision data for the land route southeast."""
import json

from build_recanto import CLIENT, SERVER, mirror, read, save, trail
from build_sudoeste import RESOURCES, build_region

REGIONS = {
    "mata_sal": {
        "title": "Mata do Sal · 17–26",
        "sections": [
            (542.5, 604.5, -30, 24), (604.5, 674.5, -70, 119),
            (674.5, 834.5, -100, 300), (834.5, 898.5, 83, 295),
            (898.5, 942.5, 206, 282),
        ],
        "roads": [
            [(542.5, -3), (601, -3), (642, 23), (685, 55), (735, 94), (768, 144),
             (811, 185), (861, 221), (905, 247), (942.5, 247)],
            [(685, 55), (712, 23), (745, -8), (788, -19), (812, 13), (811, 185)],
            [(735, 94), (705, 147), (704, 208), (737, 250), (786, 263), (851, 247)],
        ],
        "colors": ("#778651", "#a68e64"),
        "water": [],
        "bridges": [],
        "patches": [
            ((713, 809, -45, 37), "#b6b29b"),
            ((690, 751, 207, 271), "#83935e"),
        ],
        "landmarks": [
            ("estacao", "sawmill", 699, 80, "Estação de Carga Salina", (4.5, 3, 4)),
            ("clareira", "gazebo", 730, 246, "Clareira do Replantio"),
            ("salina", "arch", 766, -31, "Clareira Salina"),
        ],
        "npcs": [
            ("mata_guarda", "Dario", "Guarda da Estrada Salina", 696, 85, "npc_ranger",
             "A estrada segue para Vigília Alta. O caminho do norte passa pelos veios esbranquiçados."),
        ],
        "resources": {
            "rock_salt": [(723, -10), (740, -27), (765, -19), (790, -12), (798, 20), (815, 28)],
            "resin": [(694, 122), (712, 183), (696, 227), (719, 242), (765, 248), (802, 260)],
            "pine_log": [(691, 177), (699, 245), (714, 267), (735, 276), (783, 277), (837, 265)],
        },
        "mobs": [
            ("rock_crab", "Caranguejo Salino", 20, [(724, -39), (745, -40), (773, -45), (800, -40), (819, 5)]),
            ("rust_raider", "Salteador da Estação", 23, [(752, 202), (728, 221), (748, 264), (807, 280)]),
        ],
        "props": [("pine", "forest"), ("fern", "forest"), ("tree", ""), ("grass", ""), ("boulder", "rust")],
    },
    "vigilia_alta": {
        "title": "Vigília Alta · cidade de fronteira",
        "sections": [
            (942.5, 974.5, 206, 282), (974.5, 1014.5, 174, 326), (1014.5, 1094.5, 160, 360),
            (1094.5, 1120.5, 194, 329), (1120.5, 1142.5, 214, 299),
        ],
        "roads": [
            [(942.5, 247), (990, 247), (1034, 247), (1082, 260), (1142.5, 260)],
            [(1034, 200), (1034, 247), (1034, 302), (1065, 318)],
            [(989, 288), (1034, 288), (1086, 288)],
        ],
        "colors": ("#8d8c66", "#ada589"),
        "patches": [((1018, 1060, 223, 278), "#989682")],
        "water": [],
        "bridges": [],
        "spawn": (1034, 248),
        "prop_attempts": 90,
        "houses": [(997, 210, "house3"), (1004, 273, "house4"), (1076, 222, "house2"),
                   (1072, 297, "house4"), (1090, 310, "house3")],
        "landmarks": [
            ("lapidaria", "smith", 1048, 238, "Oficina de Lapidação", (4.1, 3.8, 4)),
            ("mercado", "market2", 1015, 260, "Mercado da Vigília", (2.6, 1.6, 2.8)),
            ("posto", "inn", 1020, 299, "Posto de Expedições", (5.3, 4.4, 5)),
            ("torre", "tower", 1047, 197, "Torre da Vigília", (3.1, 3.1, 6)),
            ("abrigo", "gazebo", 1088, 275, "Abrigo dos Viajantes"),
        ],
        "npcs": [
            ("vigilia_intendente", "Lídia", "Intendente de Vigília Alta", 1030, 241, "npc_cleric",
             "Registre a chegada na praça. A estrada leste leva ao observatório dos Cedros."),
            ("vigilia_lapidaria", "Ester", "Lapidária da Vigília", 1048, 243, "npc_wizard",
             "Traga quartzo bruto da Passagem. A lapidação usa pó de pedra ferruginosa como abrasivo."),
            ("vigilia_corretor", "Heitor", "Corretor da Vigília", 1015, 255.8, "npc_rogue",
             "O mercado liga Vigília Alta aos outros entrepostos."),
            ("vigilia_expedicao", "Rui", "Chefe de expedições", 1027, 296, "npc_warrior",
             "Recolho relatos dos guardas e da pesquisadora no observatório."),
            ("vigilia_instrutora", "Tessa", "Instrutora de sobrevivência", 1087, 270, "npc_ranger",
             "As sentinelas ficam nas trilhas de extração. Siga a estrada principal se estiver só de passagem."),
        ],
        "resources": {},
        "mobs": [],
        "props": [("tree", ""), ("flowers", ""), ("bush", ""), ("cliff_rock", "rust"), ("grass", "")],
    },
    "passagem_cedros": {
        "title": "Passagem dos Cedros · 30–38",
        "sections": [
            (1142.5, 1191.5, 214, 299), (1191.5, 1252.5, 200, 397),
            (1252.5, 1432.5, 214, 600), (1432.5, 1492.5, 320, 557), (1492.5, 1542.5, 405, 513),
        ],
        "roads": [
            [(1142.5, 260), (1190, 260), (1240, 288), (1285, 322), (1338, 357), (1378, 395),
             (1405, 424), (1457, 441), (1512, 460)],
            [(1285, 322), (1282, 373), (1268, 425), (1280, 474), (1321, 514), (1371, 519), (1405, 424)],
            [(1378, 395), (1404, 359), (1418, 316), (1389, 272)],
        ],
        "colors": ("#697d73", "#a7a18b"),
        "water": [],
        "bridges": [],
        "patches": [
            ((1261, 1301, 431, 521), "#a9b5a4"),
            ((1345, 1423, 485, 568), "#afbab0"),
            ((1360, 1431, 250, 314), "#a7b5ad"),
        ],
        "landmarks": [
            ("mirante", "gazebo", 1345, 368, "Abrigo dos Cedros"),
            ("observatorio", "tower", 1514, 469, "Observatório dos Cedros", (3.1, 3.1, 6)),
            ("veios", "arch", 1282, 488, "Veios de Quartzo"),
        ],
        "npcs": [
            ("cedros_pesquisadora", "Íris", "Pesquisadora dos Cedros", 1514, 459, "npc_wizard",
             "Os marcos ligam a cidade à passagem. Explore a trilha baixa para localizar os veios de quartzo."),
        ],
        "resources": {
            "raw_quartz": [(1269, 447), (1269, 473), (1292, 482), (1313, 501), (1343, 530), (1386, 525), (1408, 513)],
            "cedar_log": [(1363, 384), (1394, 366), (1418, 340), (1409, 293), (1379, 270), (1363, 298)],
            "dew_herb": [(1300, 312), (1350, 345), (1450, 407), (1488, 460), (1503, 476)],
        },
        "mobs": [
            ("deer", "Cervo dos Cedros", 30, [(1379, 365), (1393, 339), (1407, 304), (1369, 275), (1375, 307)]),
            ("stone_cyclops", "Sentinela de Quartzo", 34, [(1279, 461), (1301, 490), (1326, 532), (1369, 544), (1398, 541)]),
        ],
        "props": [("pine", "forest"), ("cliff_rock", "rust"), ("fern", "forest"), ("grass", ""), ("boulder", "rust")],
    },
}

RESOURCE_CATALOG = {
    **RESOURCES,
    "resin": ("stump", "gather", "Resina da Mata do Sal", "hand", 1),
    "raw_quartz": ("boulder", "rust", "Veio de quartzo", "pickaxe", 2),
    "cedar_log": ("pine", "forest", "Cedro da Passagem", "axe", 1),
}


def main():
    region_data = read(CLIENT, "regions")
    prefixes = tuple(key + "_" for key in REGIONS)
    npcs = [n for n in read(CLIENT, "npcs") if n.get("region") not in REGIONS]
    resources = [r for r in read(CLIENT, "resources") if not r["id"].startswith(prefixes)]
    mobs = [m for m in read(SERVER, "mobs") if not m["id"].startswith(prefixes)]
    region_data["districts"] = [d for d in region_data["districts"] if d["id"] not in REGIONS]
    for key, area in REGIONS.items():
        region_data["districts"].append(build_region(key, area, npcs, resources, mobs, RESOURCE_CATALOG))
    mirror("regions", region_data)
    mirror("npcs", npcs)
    mirror("resources", resources)
    save(SERVER, "mobs", mobs)

    # Open the center of the former eastern cliff wall. Keep its two flanks.
    removed = {"rust_prop_084", "rust_prop_085"}
    ferrugem = read(CLIENT, "rust")
    ferrugem["placements"] = [p for p in ferrugem["placements"] if p["id"] not in removed]
    ferrugem["meshes"] = [m for m in ferrugem["meshes"] if m["id"] != "rust_trail_mata_sal"]
    ferrugem["meshes"].append(dict(trail("rust_trail_mata_sal", [(18, 0), (47.5, 0)],
                                          2.7, "#a68e64", .036, 0), stream=True))
    save(CLIENT, "rust", ferrugem)
    ferrugem_collision = read(CLIENT, "rust_collision")
    ferrugem_collision["boxes"] = [b for b in ferrugem_collision["boxes"] if b["id"] not in removed]
    mirror("rust_collision", ferrugem_collision)

    corridors = read(CLIENT, "route_corridors")
    for key, area in REGIONS.items():
        road = area["roads"][0]
        corridors[key] = [(475, -3), (515, -3), *road] if key == "mata_sal" else road
    (CLIENT / "route_corridors.json").write_text(
        "{\n" + ",\n".join(f"  {json.dumps(k)}: {json.dumps(v, separators=(',', ':'))}" for k, v in corridors.items()) + "\n}\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
