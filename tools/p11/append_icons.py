"""Append P0.11 cells to the 19-item P0.10 atlas. Usage: old.png icons/ items.json output.png"""
import sys,json
from pathlib import Path
from PIL import Image
old,icons,catalog,out=map(Path,sys.argv[1:])
items=json.loads(catalog.read_text())
assert len(items)==28
atlas=Image.new('RGBA',(640,768));atlas.paste(Image.open(old).convert('RGBA'),(0,0))
for i,item in enumerate(items[19:],19):
    icon=Image.open(icons/(item['icon']+'.png')).convert('RGBA')
    assert icon.size==(128,128)
    atlas.paste(icon,((i%5)*128,(i//5)*128))
atlas.save(out)
