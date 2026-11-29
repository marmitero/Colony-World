import json,pathlib,collections
root=pathlib.Path(__file__).resolve().parents[1]
w=root/'client/world';data=(w/'resources.json').read_bytes()
assert data==(root/'server/internal/world/resources.json').read_bytes()
nodes=[n for n in json.loads(data) if not n['id'].startswith('rust_')];layout=json.loads((w/'forest.json').read_text());offset=json.loads((w/'regions.json').read_text())['forest_offset']
p={x['id']:x for x in layout['placements'] if x['kind']=='resource'}
assert len(nodes)==len(p)==38 and len({n['id'] for n in nodes})==38
assert collections.Counter(n['item'] for n in nodes)=={'pine_log':12,'copper_ore':8,'dew_herb':12,'wild_mushroom':6}
items={x['id'] for x in json.loads((w/'items.json').read_text())}
for n in nodes:
 q=p[n['id']]
 assert n['x']==q['x']+offset[0] and n['z']==q['z']+offset[1]
 assert n['item'] in items and n['capacity']==6 and n['interval_ms']==6000 and n['respawn_ms']==120000
assert all((w/'gather_assets'/f'{name}.glb').exists() for name in ['axe','pickaxe','stump','pine_log','copper_vein'])
print('CW_GATHER_DATA_OK')
