"""Audit all shipped runtime GLB primitives for valid material indices."""
import json,pathlib,struct
root=pathlib.Path(__file__).resolve().parents[1]/'client'
count=0
for path in root.rglob('*.glb'):
 if '.godot' in path.parts:continue
 b=path.read_bytes()
 assert b[:4]==b'glTF',path
 d=json.loads(b[20:20+struct.unpack_from('<I',b,12)[0]])
 for m in d.get('meshes',[]):
  for p in m['primitives']:
   assert 'material' in p and 0<=p['material']<len(d.get('materials',[])),(path,m.get('name'))
   count+=1
print('CW_MATERIAL_DATA_OK',count,'primitives')
