"""Export a geographic inventory of E01 features from tracked world data."""
import argparse
import csv
import json

from build_recanto import CLIENT, SERVER


WOOD = {
    "barrel", "bench", "boat", "cart", "crate", "fence", "gazebo", "house", "house2",
    "house3", "house4", "inn", "market", "market2", "mill", "roof_large", "roof_small",
    "sawmill", "smith", "stable", "tower", "well",
}
PLANTS = {"bush", "dead_tree", "fern", "flowers", "grass", "pine", "tree", "wheat"}


def read(folder, name):
    return json.loads((folder / f"{name}.json").read_text(encoding="utf-8"))


def inventory():
    manifest = read(CLIENT, "regions")
    maps = [
        ("bravamar", "bravamar", (0, 0), "collision"),
        ("bosque", "forest", manifest["forest_offset"], "forest_collision"),
        ("prado", "prado", manifest["prado_offset"], "prado_collision"),
        ("ferrugem", "rust", manifest["rust_offset"], "rust_collision"),
    ]
    maps.extend((d["id"], d["id"], d["origin"], d["id"] + "_collision") for d in manifest["districts"])
    for region, name, (ox, oz), collision in maps:
        layout = read(CLIENT, name)
        geometry = read(CLIENT, collision)
        for group in ("boxes", "piers"):
            for feature in geometry.get(group, []):
                yield region, "colisao", feature.get("id", group), ox + feature["x"], oz + feature["z"], group
        for mesh in layout["meshes"]:
            vertices = mesh["vertices"]
            if not vertices:
                continue
            x, _, z = zip(*vertices)
            yield region, "malha", mesh["id"], ox + (min(x) + max(x))/2, oz + (min(z) + max(z))/2, (
                f"X {ox + min(x):.2f}..{ox + max(x):.2f} / Z {oz + min(z):.2f}..{oz + max(z):.2f}"
            )
        for index, feature in enumerate(layout["placements"]):
            asset = feature["asset"]
            category = "madeira" if asset in WOOD else "vegetacao" if asset in PLANTS else feature["kind"]
            yield region, category, feature.get("id", f"{name}_{index}"), ox + feature["x"], oz + feature["z"], asset
    for folder, name in ((CLIENT, "resources"), (SERVER, "mobs")):
        for entry in read(folder, name):
            yield "", name, entry["id"], entry["x"], entry["z"], entry.get("item", entry.get("species"))
    for recipe in read(CLIENT, "buildings"):
        yield "residencia", "receita", recipe["id"], "", "", recipe.get("asset", "")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output")
    with open(parser.parse_args().output, "w", encoding="utf-8", newline="") as output:
        writer = csv.writer(output)
        writer.writerow(("regiao", "categoria", "id", "x", "z", "detalhe"))
        writer.writerows(inventory())
