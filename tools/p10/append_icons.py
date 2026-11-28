"""Extend P0.9 atlas with four 128px render cells from the P0.10 icon batch."""
import pathlib,sys,json
from PIL import Image
root=pathlib.Path(__file__).resolve().parents[2]/'client/world'
src=pathlib.Path(sys.argv[1])
old=Image.open(root/'item_icons/atlas.png').convert('RGBA')
items=json.loads((root/'items.json').read_text())
atlas=Image.new('RGBA',(640,512))
atlas.paste(old.crop((0,0,640,384)),(0,0))
for i,item in enumerate(items[15:],15):
 atlas.paste(Image.open(src/(item['id']+'.png')).convert('RGBA'),((i%5)*128,(i//5)*128))
atlas.save(root/'item_icons/atlas.png',optimize=True)
