"""Place outdoor groves and understory without filling roads or river banks."""
import math
import random

from build_recanto import CLIENT, SERVER, mirror, read, save
from build_sudoeste import contains, near_path

# Global coordinates, grouped around distinct clearings or hill flanks.
GROVES = {
    "baixio": [(-369, -234, 23), (-398, -278, 20), (-301, -211, 18), (-323, -320, 26), (-419, -352, 21)],
    "recanto": [(194, -91, 25), (268, 88, 29), (323, 140, 19)],
    "varzea": [(-78, 167, 22), (-230, 260, 24), (-281, 297, 18)],
    "mata_sal": [(705, 134, 19), (765, 173, 29), (788, 247, 23), (869, 192, 18)],
    "passagem_cedros": [(1308, 355, 24), (1350, 392, 27), (1383, 303, 25), (1350, 466, 20),
                       (1417, 470, 22), (1474, 487, 18)],
}


def main():
    regions = {region["id"]: region for region in read(CLIENT, "regions")["districts"]}
    for name, groves in GROVES.items():
        region = regions[name]
        ox, oz = region["origin"]
        sections = [region["bounds"], *region.get("extensions", [])]
        layout = read(CLIENT, name)
        geometry = read(SERVER, name + "_collision")
        prefix = f"{name}_grove_"
        layout["placements"] = [p for p in layout["placements"] if not p["id"].startswith(prefix)]
        geometry["boxes"] = [b for b in geometry["boxes"] if not b["id"].startswith(prefix)]
        exclusion = []
        for mesh in layout["meshes"]:
            if any(token in mesh["id"] for token in ("road", "trail", "trilha", "ponte", "deck", "water", "riacho")):
                vertices = mesh["vertices"]
                for triangle in mesh["faces"]:
                    points = [(vertices[i][0]+ox, vertices[i][2]+oz) for i in triangle]
                    exclusion.append([*points, points[0]])
        rng = random.Random(prefix)
        for group, (cx, cz, radius) in enumerate(groves):
            tree_count = 0
            for index in range(56):
                bearing = rng.uniform(0, math.tau)
                distance = radius * math.sqrt(rng.random())
                x, z = round(cx+math.cos(bearing)*distance,2), round(cz+math.sin(bearing)*distance,2)
                if not any(contains(s, x, z) for s in sections):
                    continue
                if any(near_path(x, z, route, 5.2) for route in exclusion):
                    continue
                if any(math.dist((x,z),(p["x"]+ox,p["z"]+oz))<4.8 for p in layout["placements"]):
                    continue
                tree = tree_count < 8
                asset = "pine" if tree and name in ("baixio", "passagem_cedros", "mata_sal") else "tree" if tree else rng.choice(["bush","fern","flowers"])
                source = "forest" if asset in ("pine", "fern") else ""
                id = f"{prefix}{group:02d}_{index:02d}"
                size = round(rng.uniform(.72,1.26),2) if tree else round(rng.uniform(.7,1.1),2)
                rotation = rng.randrange(360)
                layout["placements"].append(dict(id=id, asset=asset, asset_source=source, kind="decor",
                                                  label="", x=round(x-ox,2), y=0, z=round(z-oz,2),
                                                  scale=size, rotation=rotation))
                if tree:
                    tree_count += 1
                    geometry["boxes"].append(dict(id=id,x=round(x-ox,2),z=round(z-oz,2),hx=.31*size,hz=.31*size,
                                                  height=2.3*size,rot=rotation))
        save(CLIENT, name, layout)
        mirror(name+"_collision", geometry)


if __name__ == "__main__":
    main()
