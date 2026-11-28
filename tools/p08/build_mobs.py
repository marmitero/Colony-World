import pathlib,json
root=pathlib.Path(__file__).resolve().parents[2]
layout=json.loads((root/'client/world/forest.json').read_text())
offset=json.loads((root/'client/world/regions.json').read_text())['forest_offset']
mobs=[dict(id=p['id'],species=p['asset'],name=p['label'],level=p['level'],x=round(p['x']+offset[0],2),z=round(p['z']+offset[1],2)) for p in layout['placements'] if p['kind']=='creature']
(root/'server/internal/world/mobs.json').write_text(json.dumps(mobs,ensure_ascii=False,separators=(',',':'))+'\n')
print(len(mobs))
