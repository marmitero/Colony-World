"""Assemble rendered 128px icons in catalog order; Pillow required."""
import sys,json,pathlib
from PIL import Image
root=pathlib.Path(__file__).resolve().parents[2]
world=root/'client/world'
src=pathlib.Path(sys.argv[1])
items=json.loads((world/'items.json').read_text())
atlas=Image.new('RGBA',(640,128*((len(items)+4)//5)))
for i,item in enumerate(items):
 atlas.paste(Image.open(src/(item['id']+'.png')).convert('RGBA'),((i%5)*128,(i//5)*128))
atlas.save(world/'item_icons/atlas.png',optimize=True)
