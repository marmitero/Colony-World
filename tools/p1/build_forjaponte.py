"""Generate the P1.11 road, city and mirrored collision/content tables."""
import json, math, random
from pathlib import Path
root=Path(__file__).resolve().parents[2]
c=root/"client/world"; s=root/"server/internal/world"
regions=[
 ("corredor","Corredor do Prado · 7–10",[-264,-13],[-290,-237.5,-47,20],[(26.5,8),(14,8),(0,0),(-13,-2),(-26,-4)],"#98a260"),
 ("baixio","Baixio da Ferraria · 8–12",[-315,-29],[-340,-290,-99,37],[(25,12),(12,9),(6,4),(0,4),(-7,2),(-25,-3)],"#898363"),
 ("forjaponte","Forjaponte · cidade metalúrgica",[-371,-44],[-402,-340,-76,-10],[(31,12),(18,11),(10,5),(0,3),(-14,5),(-28,4)],"#92906f"),
]
def read(path):return json.loads(path.read_text())
def save(path,data):path.write_text(json.dumps(data,ensure_ascii=False,separators=(",",":"))+"\n")
def mirror(name,data):
 for folder in (c,s):save(folder/name,data)
world=read(c/"regions.json")
west_ids={key for key,*_ in regions}
other_districts=[d for d in world.pop("northwest",world.get("districts",[])) if d["id"] not in west_ids]
world["districts"]=[dict(id=k,title=t,origin=o,bounds=b) for k,t,o,b,*_ in regions]+other_districts
# Keep the original corridor, coordinates and identifiers. The new terraces
# occupy previously unused space north of the pass.
baixio_extensions=[
 [-340,-290,-121,-99],
 [-380,-250,-162,-121],
 [-490,-90,-401,-162],
 [-460,-120,-463,-401],
]
next(region for region in world["districts"] if region["id"]=="baixio")["extensions"]=baixio_extensions
mirror("regions.json",world)
resources=[item for item in read(c/"resources.json") if not item["id"].startswith(("corredor_","baixio_"))]
mobs=[item for item in read(s/"mobs.json") if not item["id"].startswith(("corredor_","baixio_"))]
npcs=[item for item in read(c/"npcs.json") if item.get("region") not in ("corredor","baixio","forjaponte")]
for key,title,(ox,oz),bounds,road,color in regions:
 x0,x1,z0,z1=[bounds[0]-ox,bounds[1]-ox,bounds[2]-oz,bounds[3]-oz]
 meshes,items,boxes=[],[],[]
 rng=random.Random(key)
 def surface(name,v,f,tint):
  meshes.append(dict(id=key+"_"+name,color=tint,variation=True,vertices=v,faces=f))
 def grid(name,xa,xb,za,zb,height,tint,step=4):
  xs=sorted({xa,xb,*range(math.ceil(xa),math.ceil(xb),step)})
  zs=sorted({za,zb,*range(math.ceil(za),math.ceil(zb),step)})
  v=[[x,height,z] for z in zs for x in xs]; f=[]
  for iz in range(len(zs)-1):
   for ix in range(len(xs)-1):
    i=iz*len(xs)+ix; j=i+len(xs)
    f.extend([[i,i+1,j+1],[i,j+1,j]])
  surface(name,v,f,tint)
 def strip(name,points,tint,half=2.3,height=.025,clamp=True):
  v=[];f=[]
  for i,(x,z) in enumerate(points):
   a,b=points[max(0,i-1)],points[min(len(points)-1,i+1)]
   dx,dz=b[0]-a[0],b[1]-a[1];length=math.hypot(dx,dz)
   left,right=x-dz/length*half,x+dz/length*half
   if clamp:left,right=max(x0,min(x1,left)),max(x0,min(x1,right))
   v.extend([[left,height,z+dx/length*half],[right,height,z-dx/length*half]])
   if i:f.extend([[2*i-2,2*i-1,2*i],[2*i-1,2*i+1,2*i]])
  surface(name,v,f,tint)
 def place(asset,x,z,label="",kind="prop",source="",scale=1,solid=None,r=0,y=0):
  id=f"{key}_{kind}_{len(items):03d}"
  items.append(dict(id=id,asset=asset,asset_source=source,x=x,z=z,y=y,rotation=r,scale=scale,label=label,kind=kind))
  if solid:boxes.append(dict(id=id,x=x,z=z,hx=solid[0],hz=solid[1],height=solid[2],rot=r))
  return id
 def npc(id,name,role,x,z,asset,bio,dialog):
  place(asset,x,z,kind="npc")
  items[-1]["id"]=id
  boxes.append(dict(id=id,x=x,z=z,hx=.325,hz=.325,height=1.75,rot=0))
  npcs.append(dict(id=id,name=name,role=role,x=x+ox,z=z+oz,asset=asset,bio=bio,dialog=dialog,color="#e5cdaa",region=key))
 def mob(asset,source,label,level,x,z):
  id=place(asset,x,z,label,"creature",source);items[-1]["level"]=level
  mobs.append(dict(id=id,species=asset,name=label,level=level,x=x+ox,z=z+oz))
 def node(asset,source,label,item,tool,x,z,tier=1,scale=1,solid=None):
  id=place(asset,x,z,label,"resource",source,scale,solid)
  resources.append(dict(id=id,name=label,item=item,tool=tool,x=x+ox,z=z+oz,tier=tier,capacity=4,interval_ms=6500,respawn_ms=150000))
 grid("floor",x0,x1,z0,z1,0,color)
 strip("road",road,"#c1ad83")
 if key=="corredor":
  place("gazebo",-8,-8,"Posto das Caravanas","landmark",scale=1.18)
  place("cart",-5,-7,solid=(1,.6,1))
  for x in range(-18,12,3):place("fence",x,9,solid=(1,.10,1))
  npc("corredor_capataz","Bento","Capataz das caravanas",-8,-5.2,"npc_ranger","Mantém as carroças na estrada.","Siga pela ponte do Baixio para levar provisões a Forjaponte.")
  for x,z in [(10,-13),(16,-15),(-5,15),(-17,14)]:mob("pig","forest","Porco feral da estrada",7,x,z)
  for x,z in [(18,-4),(7,-8),(-12,12),(-19,-10)]:node("fern","forest","Fibra da estrada","meadow_fiber","hand",x,z)
 if key=="baixio":
  grid("riacho",0,6,z0,z1,.01,"#658681")
  crossings=[(-44,"ponte_pedreira"),(4,"ponte"),(45,"ponte_vargem")]
  start=z0
  for z,name in crossings:
   strip(name,[(7,z),(-1,z)],"#98774e",2.3,.046)
   end=z-2.35
   boxes.append(dict(id=key+"_riacho_"+name,x=3,z=(start+end)/2,hx=3,hz=(end-start)/2,height=.5,rot=0))
   start=z+2.35
  boxes.append(dict(id=key+"_riacho_fim",x=3,z=(start+z1)/2,hx=3,hz=(z1-start)/2,height=.5,rot=0))
  for x in [0,2,4,6]:
   for z in [1.65,6.35]:place("fence",x,z,solid=(.85,.1,1))
  place("arch",-16,-20,"Pedreira da Ferraria","landmark",scale=1.5)
  npc("baixio_guarda","Rute","Batedora do Baixio",-6,-1,"npc_warrior","Conhece os desvios da pedreira.","A ponte segue livre. Os salteadores ficam longe da estrada.")
  for x,z in [(-20,-15),(-11,-17),(18,22),(19,-17)]:mob("rust_raider","rust","Salteador do Baixio",9,x,z)
  for x,z in [(-13,-13),(-19,-9),(12,-7),(19,19)]:node("boulder","rust","Pedra da ferraria","rust_stone","pickaxe",x,z,2,.65,(.5,.5,1))
 if key=="forjaponte":
  strip("praca",[(0,-5),(0,10)],"#ac9a88",7,.035)
  for asset,x,z,scale,hx,hz,label in [
   ("smith",-9,-9,2.44,5.5,4,"Ferraria de Bruna"),("house2",-21,13,2.56,3.7,5.6,"Casa dos Mineiros"),
   ("inn",11,-12,2,4.9,6.7,"Pousada da Ponte"),("sawmill",-22,-15,2.53,5.4,4.2,"Pátio de Oficinas")]:
   id=place(asset,x,z,label,"building",scale=scale,solid=(hx,hz,2.05))
   items[-1]["service"]=id
  place("market",-8,12,"Mercado da Ponte","landmark",scale=1.1)
  place("well",5,10,solid=(.65,.65,1.1))
  npc("forja_mestra","Bruna","Mestra metalúrgica",-8,-3.5,"npc_warrior","Coordena os fornos da cidade.","Use esta forja para trabalhar cobre e ferro.")
  npc("forja_cartografo","Dário","Cartógrafo da Ponte",14,9,"npc_ranger","Registra as rotas abertas.","O caminho de volta passa pelo Baixio e pelo Prado.")
  npc("forja_guarda","Lídia","Guarda das Minas",21,15,"npc_warrior","Patrulha a entrada da cidade.","A estrada de volta ao Baixio é segura contra PvP.")
  npc("forja_corretor","Caio","Corretor metalúrgico",-5,9,"npc_rogue","Organiza as ordens do mercado.","O livro de ordens é compartilhado com Bravamar.")
  npc("forja_curandeira","Eva","Curandeira da Ponte",10,-3,"npc_cleric","Acolhe mineiros feridos.","Dário registra Forjaponte como ponto de retorno após a entrega das provisões.")
 for _ in range(65 if key!="forjaponte" else 30):
  decor_z0,decor_z1=(-36,31) if key=="baixio" else (z0,z1)
  x,z=round(rng.uniform(x0+2,x1-2),2),round(rng.uniform(decor_z0+2,decor_z1-2),2)
  if (abs(x)<7 and key=="baixio") or any(math.dist((x,z),q)<8 for q in road) or any(math.dist((x,z),(p["x"],p["z"]))<4 for p in items):continue
  place(rng.choice(["grass","bush","flowers","rock","tree"]),x,z,scale=round(rng.uniform(.65,1.15),2))
 if key=="baixio":
  strip("trilha_pedreira",[(-12,1),(-16,-16),(-13,-44),(14,-44),(17,-60)],"#ac9b76",1.4)
  strip("trilha_vargem",[(15,10),(12,27),(14,45),(-12,45),(-16,59)],"#ac9b76",1.4)
  place("cart",-18,-53,"Pátio da Pedreira","landmark",solid=(1,.6,1))
  place("gazebo",-15,53,"Abrigo da Várzea","landmark",scale=1.15)
  for x,z in [(-19,-58),(19,-57),(-17,41),(19,55)]:
   node("boulder","rust","Pedra da ferraria","rust_stone","pickaxe",x,z,2,.65,(.5,.5,1))
  for x,z in [(11,-59),(-20,-61),(19,57)]:
   mob("rust_raider","rust","Salteador do Baixio",9,x,z)
  for low,high in [(z0,-36),(31,z1)]:
   for _ in range(34):
    x,z=round(rng.uniform(x0+2,x1-2),2),round(rng.uniform(low+2,high-2),2)
    if abs(x)<7 or any(abs(z-crossing)<4 for crossing,_ in crossings) or any(math.dist((x,z),(p["x"],p["z"]))<4 for p in items):continue
    place(rng.choice(["grass","bush","flowers","rock","tree"]),x,z,scale=round(rng.uniform(.65,1.15),2))
  for i,(xa,xb,za,zb) in enumerate(baixio_extensions):
   grid(f"floor_norte_{i}",xa-ox,xb-ox,za-oz,zb-oz,0,color,8)

  def northern_trail(name,points):
   # Short segments keep a visual cell from owning a long stretch of trail.
   sampled=[points[0]]
   for (x,z),(nx,nz) in zip(points,points[1:]):
    count=math.ceil(math.dist((x,z),(nx,nz))/8)
    sampled.extend((x+(nx-x)*i/count,z+(nz-z)*i/count) for i in range(1,count+1))
   strip(name,[(x-ox,z-oz) for x,z in sampled],"#ac9b76",1.7,clamp=False)

  northern_trail("trilha_norte_oeste",[(-298,-89),(-300,-120),(-321,-151),(-346,-184),(-381,-212),(-418,-249),(-430,-286),(-395,-320),(-358,-355),(-324,-385),(-300,-427)])
  northern_trail("trilha_norte_leste",[(-321,-151),(-278,-178),(-235,-203),(-193,-218),(-156,-248),(-170,-288),(-206,-326),(-249,-359),(-295,-383),(-316,-399)])

  for x,z,asset,label in [
   (-312,-112,"cart","Trilhas do Baixio"),
   (-425,-277,"arch","Pedreira Alta"),
   (-153,-250,"gazebo","Posto dos Mineiros"),
   (-300,-435,"well","Marco da Nascente"),
  ]:
   place(asset,x-ox,z-oz,label,"landmark")
  for x,z in [(-437,-267),(-412,-292),(-452,-296),(-393,-236),(-175,-260),(-183,-212),(-147,-284),(-213,-315),(-311,-443),(-280,-425),(-338,-405)]:
   node("boulder","rust","Pedra da ferraria","rust_stone","pickaxe",x-ox,z-oz,2,.65,(.5,.5,1))
  for x,z in [(-449,-280),(-418,-312),(-395,-255),(-153,-278),(-184,-246),(-267,-427)]:
   mob("rust_raider","rust","Salteador do Baixio",9,x-ox,z-oz)
  for cx,cz in [(-419,-280),(-161,-251),(-302,-428),(-347,-187),(-375,-340),(-235,-335),(-258,-223),(-433,-366),(-125,-340)]:
   for _ in range(20):
    x,z=round(cx-ox+rng.uniform(-24,24),2),round(cz-oz+rng.uniform(-18,18),2)
    if not any(xa+2<x+ox<xb-2 and za+2<z+oz<zb-2 for xa,xb,za,zb in baixio_extensions):continue
    if any(math.dist((x,z),(p["x"],p["z"]))<4 for p in items):continue
    place(rng.choice(["grass","bush","flowers","rock","tree"]),x,z,scale=round(rng.uniform(.65,1.15),2))

 if key=="baixio":
  x0=min(x0,min(b[0] for b in baixio_extensions)-ox)
  x1=max(x1,max(b[1] for b in baixio_extensions)-ox)
  z0=min(z0,min(b[2] for b in baixio_extensions)-oz)
 save(c/(key+".json"),dict(meshes=meshes,placements=items))
 mirror(key+"_collision.json",dict(version=1,spawn=[2,6],bounds=[x0,x1,z0],max_z=z1,radius=.32,arena=dict(center=[0,0],radius=-1),piers=[],boxes=boxes))
save(s/"mobs.json",mobs);mirror("resources.json",resources);mirror("npcs.json",npcs)
