"""Blend existing district approaches after the base maps have been baked."""
import math
import random

from build_ancoradouro import island_height, smooth
from build_recanto import CLIENT, SERVER, mirror, read, save

JOINS = [
    ("coroa_ilha", "jardim_coral", 2100, -772, 1, 0),
    ("falesias_trovao", "jardim_coral", 2280, -785, 0, 1),
    ("vale_abismo", "falesias_trovao", 2248, -909, 1, 0),
]


def soften_island():
    districts = {d["id"]: d for d in read(CLIENT, "regions")["districts"]}
    for a, b, cx, cz, dx, dz in JOINS:
        names = (a, b)
        layouts = [read(CLIENT, name) for name in names]
        key = f"{a}_{b}"
        if all(key in layout.get("e02_joins", []) for layout in layouts):
            continue
        if any(key in layout.get("e02_joins", []) for layout in layouts):
            raise ValueError(f"Regenerate both base layouts before reapplying {key}")
        origins = [districts[name]["origin"][0] for name in names]

        def height(distance):
            x, z = cx + dx*distance, cz + dz*distance
            return max(island_height(layout["meshes"][0], x, z, origin)
                       for layout, origin in zip(layouts, origins))

        before, after = height(-12), height(12)
        if min(before, after) < 1.5 or not math.isfinite(max(before, after)):
            raise ValueError(f"Island transition {key} requires dry terrain")
        grade = max(-.14, min(.14, (after-before)/24))
        center = (after+before)/2
        for name, layout, origin in zip(names, layouts, origins):
            for mesh in layout["meshes"]:
                if not (mesh.get("authored_relief") or mesh.get("baked_overlay")):
                    continue
                if mesh.get("magma"):
                    continue
                lift = .06 if mesh.get("baked_overlay") else 0
                for vertex in mesh["vertices"]:
                    x, y, z = vertex[0]+origin-cx, vertex[1], vertex[2]-cz
                    along, across = dx*x+dz*z, -dz*x+dx*z
                    weight = (1-smooth(7,21,abs(along)))*(1-smooth(4.5,12,abs(across)))
                    weight *= smooth(1.0,2.5,y)
                    vertex[1] = round(y+(center+grade*along+lift-y)*weight, 4)
            layout.setdefault("e02_joins", []).append(key)
            save(CLIENT, name, layout)


def disperse_forest_edge():
    forest = read(CLIENT, "forest")
    if forest.get("e02_tree_groups"):
        return
    geometry = read(CLIENT, "forest_collision")
    boxes = {box["id"]: box for box in geometry["boxes"]}
    trees = [p for p in forest["placements"] if p["asset"] in {"pine", "tree"}
             and p.get("id") in boxes and (p["x"] == -46 or p["id"] == "decor_284")]
    moving = {p["id"] for p in trees}
    obstacles = [b for key,b in boxes.items() if key not in moving]
    encounters = [(p["x"]+95,p["z"]+3) for p in
                  read(CLIENT,"resources")+read(SERVER,"mobs")]
    rng = random.Random(202)
    for index, tree in enumerate(trees):
        for _ in range(500):
            if tree["id"] == "decor_284":
                x,z = rng.uniform(-7.5, -2), rng.uniform(33, 39)
            else:
                centers = [(-40,-33),(-32,-19),(-37,13),(-28,27),(-41,34)]
                a,b = centers[index % len(centers)]
                x,z = a+rng.uniform(-4,4),b+rng.uniform(-4,4)
            if not (-45.7 < x < 43 and -42 < z < 43):
                continue
            if any(abs(x-b["x"]) < b["hx"]+1.5 and abs(z-b["z"]) < b["hz"]+1.5
                   for b in obstacles):
                continue
            if any(math.hypot(x-a,z-b)<2.5 for a,b in encounters):
                continue
            box = boxes[tree["id"]]
            tree["x"] = box["x"] = round(x,3)
            tree["z"] = box["z"] = round(z,3)
            obstacles.append(box)
            break
        else:
            raise ValueError(f"No available position for {tree['id']}")
    forest["e02_tree_groups"] = True
    save(CLIENT, "forest", forest)
    mirror("forest_collision", geometry)


if __name__ == "__main__":
    disperse_forest_edge()
    soften_island()
