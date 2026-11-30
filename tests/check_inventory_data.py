import json,pathlib,struct,hashlib
root=pathlib.Path(__file__).resolve().parents[1]
world=root/'client/world'
data=(world/'items.json').read_bytes()
assert data==(root/'server/internal/auth/items.json').read_bytes()
items=json.loads(data)
assert len(items)==46 and len({i["id"] for i in items})==46
assert all(i['description'] and i['stack'] in [1,20,99] and i['weight_g']>=0 for i in items)
atlas=(world/'item_icons/atlas.png').read_bytes()
assert atlas[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',atlas[16:24])==(640,896)
assert (world/'combat_assets/iron_sword.glb').read_bytes()[:4]==b'glTF'
print('CW_INVENTORY_DATA_OK')
