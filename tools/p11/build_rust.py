"""Authored canyon layout; deterministic decorative scattering, collision and canonical spawns."""
import json,random,pathlib,math
root=pathlib.Path(__file__).resolve().parents[2]
w=root/'client/world';rng=random.Random(1111)
placements=[];boxes=[];meshes=[]
def place(asset,x,z,scale=1,kind='prop',label='',level=0,solid=None,y=0,rotation=None,**extra):
 i=f'rust_{kind}_{len(placements):03d}'
 p=dict(id=i,asset=asset,x=round(x,2),z=round(z,2),y=y,rotation=rng.randrange(360) if rotation is None else rotation,scale=round(scale,2),kind=kind,label=label,level=level,**extra)
 placements.append(p)
 if solid:boxes.append(dict(id=i,x=p['x'],z=p['z'],hx=solid[0]*scale,hz=solid[1]*scale,height=solid[2]*scale,rot=p['rotation']))
xs=[-47]+list(range(-44,53,4));zs=list(range(-48,49,4))
v=[[x,0,z] for z in zs for x in xs];f=[];cols=len(xs)
for iz in range(len(zs)-1):
 for ix in range(cols-1):
  i=iz*cols+ix;f.extend([[i,i+1,i+cols+1],[i,i+cols+1,i+cols]])
meshes.append(dict(id='rust_floor',color='#9c7453',variation=True,vertices=v,faces=f))
routes=[([(-47.2,0),(-36,0),(-24,3),(-13,-2),(0,-1),(12,3),(23,0),(38,-2),(46,-2)],2.5),
 ([(-13,-2),(-17,-12),(-11,-22),(-3,-34)],2.1), ([(12,3),(6,13),(14,23),(18,34)],2.2)]
def distance_to_road(x,z):
 best=1000
 for pts,width in routes:
  for a,b in zip(pts,pts[1:]):
   dx,dz=b[0]-a[0],b[1]-a[1];t=max(0,min(1,((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz)))
   best=min(best,math.hypot(x-a[0]-t*dx,z-a[1]-t*dz)-width)
 return best
for i,(pts,width) in enumerate(routes):
 v=[];f=[]
 for j,(x,z) in enumerate(pts):
  a,b=pts[max(0,j-1)],pts[min(len(pts)-1,j+1)];dx,dz=b[0]-a[0],b[1]-a[1];l=math.hypot(dx,dz);r=2.05 if i==0 and j==0 else width*(.93+.12*math.sin(j*1.5))
  v.extend([[x-dz/l*r,.018+i*.003,z+dx/l*r],[x+dz/l*r,.018+i*.003,z-dx/l*r]])
  if j:f.extend([[2*j-2,2*j-1,2*j],[2*j-1,2*j+1,2*j]])
 meshes.append(dict(id=f'rust_trail_{i}',color='#c1a17b',variation=True,vertices=v,faces=f))
# Mine landmark: arch and timber supply area tucked into a rocky amphitheatre.
place('arch',-3,-34,1.6,'landmark','Mina Ferrugem',rotation=0)
for x,z,s in [(-10,-36,2.4),(4,-36,2.6),(-6,-41,2.6),(1,-42,2.8),(-14,-32,1.9),(7,-31,2)]:
 place('cliff_rock',x,z,s,solid=(1.4,1.4,3.5))
place('crate',-7,-29,1.2,solid=(.5,.5,.8));place('cart',2,-29,1,solid=(1.1,.65,1.2));place('bonfire',-1,-26,1)
# distinct combat clusters, outward difficulty gradient
for asset,name,level,points,y in [
 ('rust_raider','Salteador ferrugem',10,[(-28,-8),(-23,-12),(-20,10),(-13,14),(-8,8)],0),
 ('cave_bat','Morcego da mina',11,[(-17,-22),(-9,-25),(-2,-25),(5,-22),(11,-17)],.8),
 ('rock_crab','Caranguejo rochoso',12,[(5,19),(13,23),(24,15),(27,25),(22,32)],0),
 ('stone_cyclops','Ciclope das pedras',15,[(28,-13),(33,-19),(39,9),(38,22)],0)]:
 for x,z in points:place(asset,x,z,1,'creature',name,level,y=y)
for asset,name,item,points in [
 ('iron_vein','Veio de ferro','iron_ore',[(-31,9),(-24,18),(-15,22),(-22,-22),(-10,-18),(1,-18),(14,-25),(21,-15),(31,17),(36,-8)]),
 ('boulder','Pedra ferruginosa','rust_stone',[(-35,-5),(-29,-17),(-8,19),(2,22),(17,15),(25,-8),(29,9),(39,-23)]),
 ('salt_vein','Sal de rocha','rock_salt',[(-27,25),(-13,30),(7,30),(14,38),(34,29),(40,-30)])]:
 for x,z in points:place(asset,x,z,.65,'resource',name,solid=(.7,.7,1.4),item=item)
# strata and dry gullies formed with source rocks, not walls made from cubes
for z in [-43,43]:
 for x in range(-40,46,7):place('cliff_rock',x,z,rng.uniform(1.4,2.6),solid=(1.4,1.3,3.5))
for x in [45]:
 for z in range(-36,39,6):place('cliff_rock',x,z,rng.uniform(1.2,2.4),solid=(1.4,1.3,3.5))
for _ in range(115):
 x=rng.uniform(-43,42);z=rng.uniform(-39,39)
 if x<-37 and abs(z)<9 or distance_to_road(x,z)<1.7:continue
 if any(math.hypot(x-p['x'],z-p['z'])<2.9 for p in placements):continue
 asset=rng.choice(['boulder','cliff_rock','dead_tree','rock','grass'])
 s=rng.uniform(.4,1.1)
 solid=(.8,.8,2.5) if asset in ['boulder','cliff_rock','rock'] else (.35,.35,4) if asset=='dead_tree' else None
 place(asset,x,z,s,'decor',solid=solid)
layout=dict(meshes=meshes,placements=placements,exits=[])
geom=dict(version=1,spawn=[-39,0],bounds=[-47.5,47.5,-44.5],max_z=44.5,radius=.32,arena=dict(center=[0,0],radius=-1),piers=[],boxes=boxes)
for path,data in [('client/world/rust.json',layout),('client/world/rust_collision.json',geom),('server/internal/world/rust_collision.json',geom)]:
 (root/path).write_text(json.dumps(data,ensure_ascii=False,separators=(',',':'))+'\n')
r=json.loads((w/'regions.json').read_text());r.setdefault("rust_offset",[95,-3]);r.setdefault("rust_boundary_x",47.5);r.setdefault("future_pvp_x",123)
(w/'regions.json').write_text(json.dumps(r,separators=(',',':'))+'\n');(root/'server/internal/world/regions.json').write_bytes((w/'regions.json').read_bytes())
# append rust content while retaining stable forest IDs.
m=json.loads((root/'server/internal/world/mobs.json').read_text());m=[x for x in m if not x['id'].startswith('rust_')]
rs=json.loads((w/'resources.json').read_text());rs=[x for x in rs if not x['id'].startswith('rust_')]
for p in placements:
 if p['kind']=='creature':m.append(dict(id=p['id'],species=p['asset'],name=p['label'],level=p['level'],x=p['x']+r['rust_offset'][0],z=p['z']+r['rust_offset'][1]))
 if p['kind']=='resource':rs.append(dict(id=p['id'],name=p['label'],item=p['item'],tool='pickaxe',x=p['x']+r['rust_offset'][0],z=p['z']+r['rust_offset'][1],tier=2,capacity=6,interval_ms=7000,respawn_ms=180000))
(root/'server/internal/world/mobs.json').write_text(json.dumps(m,ensure_ascii=False,separators=(',',':'))+'\n')
(w/'resources.json').write_text(json.dumps(rs,ensure_ascii=False,separators=(',',':'))+'\n')
(root/'server/internal/world/resources.json').write_bytes((w/'resources.json').read_bytes())
print('rust',len(placements),len(boxes),'total creatures',len(m),'nodes',len(rs))
