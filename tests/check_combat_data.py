import json,pathlib,struct,hashlib
root=pathlib.Path(__file__).resolve().parents[1]
world=root/'client/world';layout=json.loads((world/'forest.json').read_text());offset=json.loads((world/'regions.json').read_text())['forest_offset']
expected=[dict(id=p['id'],species=p['asset'],name=p['label'],level=p['level'],x=round(p['x']+offset[0],2),z=round(p['z']+offset[1],2)) for p in layout['placements'] if p['kind']=='creature']
rust=json.loads((world/"rust.json").read_text());expected += [dict(id=p["id"],species=p["asset"],name=p["label"],level=p["level"],x=round(p["x"]+95,2),z=round(p["z"]-3,2)) for p in rust["placements"] if p["kind"]=="creature"]
assert expected==json.loads((root/'server/internal/world/mobs.json').read_text()) and len(expected)==38
b=(world/'assets/avatar_custom.glb').read_bytes();d=json.loads(b[20:20+struct.unpack_from('<I',b,12)[0]])
assert {'Attack','Attack2','Death','RecieveHit'}.issubset({a['name'] for a in d['animations']})
assert 'Weapon.R' in {n.get('name') for n in d['nodes']}
assert (world/'combat_assets/wood_sword.glb').read_bytes()[:4]==b'glTF'
print('CW_COMBAT_DATA_OK')
