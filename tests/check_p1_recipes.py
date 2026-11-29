import pathlib,json
root=pathlib.Path(__file__).resolve().parents[1]
a=root/"client/world/recipes.json";b=root/"server/internal/auth/recipes.json"
assert a.read_bytes()==b.read_bytes()
items={i["id"]:i for i in json.loads((root/"client/world/items.json").read_text())}
recipes=json.loads(a.read_text());assert len(recipes)==1
for r in recipes:
 assert r["profession"]=="preparer" and r["npc"]=="nilo" and r["xp"]==20
 assert r["output"]["item_id"] in items and r["output"]["quantity"]==2
 assert all(x["item_id"] in items and x["quantity"]>0 for x in r["inputs"])
print("CW_P1_1_RECIPE_DATA_OK")
