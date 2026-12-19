"""Blender -b -P tools/character/build_craft_tools.py from the repository root."""
import bpy
import math
from pathlib import Path

def material(name,color,metal=0.):
    mat=bpy.data.materials.new(name)
    mat.diffuse_color=(*color,1)
    mat.metallic=metal
    mat.roughness=.55
    return mat

def piece(name,axis,rings,mat,sides=8):
    verts=[]
    faces=[]
    for along,width,depth,offset in rings:
        for i in range(sides):
            a=(i+.5)*math.tau/sides
            u,v=math.cos(a)*width,math.sin(a)*depth
            verts.append((.079+u,v,along) if axis=='z' else (.079-along,v,offset+u))
    for i in range(len(rings)-1):
        for j in range(sides):
            a=i*sides+j
            b=i*sides+(j+1)%sides
            faces.append([a,b,b+sides,a+sides])
    faces.extend([list(reversed(range(sides))),list(range(len(verts)-sides,len(verts)))])
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(mat)
    bpy.context.collection.objects.link(bpy.data.objects.new(name,mesh))

for hoe in (True,False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    wood=material('Hickory',(.37,.155,.047))
    iron=material('Forged',(.125,.18,.23),.58)
    silver=material('Edge',(.47,.57,.62),.63)
    brass=material('Ferrule',(.68,.33,.078),.45)
    leather=material('Wrap',(.13,.047,.018))
    end=1.04 if hoe else .58
    def ring(name,start,stop,r,mat):
        piece(name,'z',[(start,r,r,0),(stop,r,r,0)],mat)
    piece('Ash','z',[(0,.026,.026,0),(.02,.03,.03,0),(.06,.021,.021,0),(end-.09,.023,.023,0),(end+.05,.028,.028,0)],wood)
    ring('Grip',.014,.296,.025,leather)
    for t in [.01,.107,.21,.29,end-.11,end+.04]:ring('Rivet',t,t+.012,.029,brass)
    ring('Socket',end-.095,end+.037,.032,iron)
    if hoe:
        piece('Blade','x',[(-.035,.044,.044,end),(.049,.038,.066,end),(.184,.016,.144,end-.041)],iron,4)
        piece('Bevel','x',[(.182,.017,.145,end-.04),(.21,.004,.15,end-.047)],silver,4)
    else:
        piece('Head','x',[(-.13,.03,.032,end),(-.04,.058,.052,end),(.073,.059,.052,end),(.112,.052,.046,end)],iron)
        piece('Face','x',[(.11,.053,.047,end),(.124,.06,.05,end),(.135,.054,.046,end)],silver)
    out=Path('client/world/gather_assets')/('cw_hoe.glb' if hoe else 'cw_hammer.glb')
    bpy.ops.export_scene.gltf(filepath=str(out.resolve()),export_format='GLB')
