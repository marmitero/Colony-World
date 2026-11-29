"""Append four 128px cells to approved P1.1 atlas. Usage: python assemble_icons.py old.png icons_dir output.png"""
from PIL import Image
from pathlib import Path
import sys
old,icons,out=map(Path,sys.argv[1:])
before=Image.open(old).convert("RGBA");assert before.size==(640,768)
after=Image.new("RGBA",(640,896));after.paste(before,(0,0))
for i,name in enumerate(["pine_plank","charcoal","copper_ingot","iron_ingot"],30):
    icon=Image.open(icons/(name+".png")).convert("RGBA");assert icon.size==(128,128)
    after.paste(icon,((i%5)*128,(i//5)*128))
after.save(out)
