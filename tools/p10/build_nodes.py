import json,pathlib
root=pathlib.Path(__file__).resolve().parents[2]
world=root/'client/world'
layout=json.loads((world/'forest.json').read_text())
offset=json.loads((world/'regions.json').read_text())['forest_offset']
types={'pine':('pine_log','axe'),'rock':('copper_ore','pickaxe'),'fern':('dew_herb','hand'),'mushroom':('wild_mushroom','hand')}
nodes=[]
for p in layout['placements']:
 if p['kind']!='resource':continue
 item,tool=types[p['asset']]
 nodes.append(dict(id=p['id'],name=p['label'],item=item,tool=tool,x=round(p['x']+offset[0],2),z=round(p['z']+offset[1],2),tier=1,capacity=6,interval_ms=6000,respawn_ms=120000))
(root/'server/internal/world/resources.json').write_text(json.dumps(nodes,ensure_ascii=False,separators=(',',':'))+'\n')
(world/'resources.json').write_bytes((root/'server/internal/world/resources.json').read_bytes())
print(len(nodes))
