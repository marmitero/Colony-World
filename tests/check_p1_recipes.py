import pathlib,json
root=pathlib.Path(__file__).resolve().parents[1]
def pair(name):
 a=root/("client/world/"+name+".json");b=root/("server/internal/auth/"+name+".json")
 assert a.read_bytes()==b.read_bytes();return json.loads(a.read_text())
items={i["id"]:i for i in pair("items")};stations={x["id"]:x for x in pair("stations")};recipes=pair("recipes")
assert len(recipes)==10 and len(stations)==3
for r in recipes:
 st=stations[r["station"]]
 assert st["npc"]==r["npc"] and st["profession"]==r["profession"] and st["tier"]>=r["tier"]
 assert r["output"]["item_id"] in items and r["output"]["quantity"]==2
 assert all(x["item_id"] in items and x["quantity"]>0 for x in r["inputs"])
 assert r["duration_ms"]>0 if r["profession"]=="collector" else r["cooldown_ms"]==4000
print("CW_P1_2_RECIPE_DATA_OK")
