import pathlib,json,collections,struct
root=pathlib.Path(__file__).resolve().parents[1];w=root/'client/world'
assert (w/'rust_collision.json').read_bytes()==(root/'server/internal/world/rust_collision.json').read_bytes()
assert (w/'regions.json').read_bytes()==(root/'server/internal/world/regions.json').read_bytes()
placements=json.loads((w/'rust.json').read_text())['placements']
p={x['id']:x for x in placements if x['kind']=='resource'}
nodes=[n for n in json.loads((w/'resources.json').read_text()) if n['id'].startswith('rust_')]
assert len(nodes)==len(p)==24
assert collections.Counter(n['item'] for n in nodes)=={'iron_ore':10,'rust_stone':8,'rock_salt':6}
for n in nodes:
 q=p[n['id']];assert n['x']==q['x']+95 and n['z']==q['z']-3
 assert n['tier']==2 and n['capacity']==6 and n['interval_ms']==7000 and n['respawn_ms']==180000
for q in placements:
 assert any((d/(q['asset']+'.glb')).exists() for d in [w/'rust_assets',w/'assets',root/'client/menu_assets'])
for name in ['rust_raider','rock_crab','stone_cyclops','cave_bat']:
 b=(w/'rust_assets'/(name+'.glb')).read_bytes();d=json.loads(b[20:20+struct.unpack_from('<I',b,12)[0]])
 assert d.get('animations')
print('CW_RUST_DATA_OK')
