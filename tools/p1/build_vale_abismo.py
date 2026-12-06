"""Bake the volcanic basin, its shelves and the crossing from I07."""
import math
import random

from scipy.interpolate import PchipInterpolator
from shapely.geometry import Polygon, box

from build_ancoradouro import island_height, smooth, winding_trail
from build_archipelago import mesh
from build_coroa_ilha import fitted_trail
from build_recanto import CLIENT, SERVER, mirror, read, save

ID = "vale_abismo"
ORIGIN = 2104
DIVIDE = 2248
SEA = -.58

SECTIONS = [
    (2105,-903,-902),(2118,-920,-874),(2135,-937,-859),(2159,-950,-843),
    (2182,-944,-836),(2203,-942,-849),(2224,-936,-863),(2248,-930,-875),
    (2264,-928,-893),(2280,-921,-902),
]
BANKS = PchipInterpolator([point[0] for point in SECTIONS], [point[1:] for point in SECTIONS])
CROSS = [-.045,0,.017,.039,.068,.105,.149,.207,.272,.335,.397,.461,.52,
         .584,.646,.704,.759,.808,.852,.893,.925,.951,.977,1,1.042]
ROUTES = [
    [(2303,-905),(2281,-907),(2264,-910),(2247,-906),(2232,-899),
     (2217,-899),(2197,-891),(2178,-894),(2159,-895),(2143,-903),(2128,-896)],
    [(2217,-899),(2208,-881),(2193,-870),(2179,-864),(2161,-870),(2143,-884),(2143,-903)],
    [(2197,-891),(2188,-910),(2171,-917),(2158,-912),(2143,-903)],
]
CRACKS = [
    [(2220,-887),(2211,-882),(2207,-880),(2199,-878)],
    [(2196,-898),(2189,-899),(2181,-901),(2173,-905),(2164,-906)],
    [(2151,-887),(2145,-890),(2137,-889),(2129,-887)],
    [(2184,-876),(2180,-880),(2176,-883),(2170,-883)],
]


def basin(previous):
    samples = [SECTIONS[0][0]]
    for a,b in zip(SECTIONS,SECTIONS[1:]):
        n = math.ceil((b[0]-a[0])/2.4)
        samples.extend(a[0]+(b[0]-a[0])*i/n for i in range(1,n+1))
    vertices,faces,north,south = [],[],[],[]
    for x in samples:
        a,b = BANKS(x)
        north.append([round(x-ORIGIN,3),round(float(a),3)])
        south.append([round(x-ORIGIN,3),round(float(b),3)])
        for cross in CROSS:
            z = float(a+(b-a)*cross)
            western_tip = x-samples[0]
            edge = min(z-a,b-z,western_tip)
            y = SEA+.32*edge
            if edge>=0:
                lane = .51+.027*math.sin(x*.088)
                wall = 25.0*smooth(.12,.38,abs(cross-lane))
                relief = 6.0+wall+1.8*math.sin(x*.112+z*.11)
                ridge = 25.0*smooth(2198,2267,x)
                rise = max(relief,ridge)
                y = SEA+rise*smooth(0,15,z-a)*smooth(0,16,b-z)*smooth(0,13,western_tip)
            if x > 2251:
                old = island_height(previous,x,z,2248)
                if math.isfinite(old):
                    blend = smooth(2253,2278,x)*smooth(SEA+.12,5.0,old)
                    y += (old-.08-y)*blend
            vertices.append([round(x-ORIGIN,3),round(float(y),3),round(z,3)])
    length = len(CROSS)
    for row in range(len(samples)-1):
        for col in range(length-1):
            a=row*length+col
            b=a+length
            faces.extend([[a,b,b+1],[a,b+1,a+1]])
    outline=north+south[::-1]
    return mesh(ID+"_floor",vertices,faces,"#756458",authored_relief=True,coastal_outline=outline,
                exposed_rock=True,bare_ground=True),outline


def spire(name,x,z,ground,radius,height,direction):
    rng=random.Random(name)
    vertices,faces=[],[]
    outline=[rng.uniform(.78,1.06) for _ in range(7)]
    for step,scale in [(0,1.0),(.28,1.07),(.74,.70),(1,.32)]:
        for i,multiplier in enumerate(outline):
            a=math.tau*i/7
            r=multiplier*radius*scale
            wx=x+math.cos(a)*r+step*.62*direction
            wz=z+math.sin(a)*r*.71+.27*step
            y=ground-.52+step*height+(rng.uniform(-.46,.41) if step==1 else 0)
            vertices.append([round(wx-ORIGIN,3),round(y,3),round(wz,3)])
    for ring in range(3):
        for i in range(7):
            a,b=ring*7+i,ring*7+(i+1)%7
            faces.extend([[a,b,b+7],[a,b+7,a+7]])
    faces.extend([[21,21+i,22+i] for i in range(1,6)])
    return mesh(name,vertices,faces,"#68574d",stream=True,cast_shadow=True,basalt=True)


def build():
    cliffs=read(CLIENT,"falesias_trovao")["meshes"][0]
    floor,outline=basin(cliffs)
    trail=fitted_trail([(floor,ORIGIN),(cliffs,2248)],ROUTES,ORIGIN,ID+"_trail","#a2947d")
    fissures=fitted_trail([(floor,ORIGIN)],CRACKS,ORIGIN,ID+"_fissuras","#b66439",
                            widths=[.19,.28,.22,.18])
    fissures.update(magma=True,visual_only=True)
    meshes=[floor,trail,fissures]
    npcs=[n for n in read(CLIENT,"npcs") if n.get("region")!=ID]
    resources=[r for r in read(CLIENT,"resources") if not r["id"].startswith(ID+"_")]
    mobs=[m for m in read(SERVER,"mobs") if not m["id"].startswith(ID+"_")]
    placements,boxes=[],[]

    def place(name,asset,x,z,*,kind="decor",label="",scale=1,rotation=0,source="",solid=None):
        id_=f"{ID}_{name}"
        placements.append(dict(id=id_,asset=asset,x=round(x-ORIGIN,3),z=round(z,3),y=0,scale=scale,
                               rotation=rotation,kind=kind,label=label,asset_source=source))
        if solid:
            hx,hz,height=solid
            boxes.append(dict(id=id_,x=round(x-ORIGIN,3),z=round(z,3),hx=hx,hz=hz,height=height,rot=rotation))
        return id_

    place("divisa","banner",2247,-910,kind="landmark",label="Vale do Abismo · PvP ativo",scale=1.32)
    place("marca_sul","banner",2247,-902,scale=1.29)
    place("posto","gazebo",2236,-895,kind="landmark",label="Abrigo da Descida",scale=1.40,rotation=8)
    place("caldeira","banner",2192,-891,kind="landmark",label="Fundo da Caldeira",scale=1.21)
    place("mirante","banner",2171,-917,kind="landmark",label="Beiral das Cinzas",scale=1.20)
    place("sonda","banner",2127,-899,kind="landmark",label="Marco da Última Sonda",scale=1.34)
    for i,(x,z,r,h,lean) in enumerate([
        (2200,-883,2.0,7.4,-1),(2200,-907,1.73,9.3,1),(2181,-908,1.4,6.3,-1),
        (2172,-881,1.76,8.0,-1),(2165,-884,1.55,4.8,1),(2154,-905,1.55,6.6,-1),
        (2140,-914,1.52,5.6,1),(2131,-901,1.22,4.2,-1),
    ]):
        id_=f"{ID}_esporao_{i:02d}"
        y=island_height(floor,x,z,ORIGIN)
        meshes.append(spire(id_,x,z,y,r,h,lean))
        boxes.append(dict(id=id_,x=x-ORIGIN,z=z,hx=r,hz=r*.72,height=h,rot=0))
    for i,(asset,x,z,yaw) in enumerate([
        ("bench",2237,-896,24),("barrel",2234,-894,15),("crate",2239,-896,37),("fence",2235,-893,14),
        ("bonfire",2235,-893,0),("fence",2172,-920,7),("bench",2168,-919,22),("crate",2130,-898,49),
        ("barrel",2129,-900,48),("bonfire",2127,-896,0),("rock",2200,-879,30),
    ]):
        place(f"apoio_{i:02d}",asset,x,z,rotation=yaw)
    for key,name,role,x,z,dialog in [
        ("tomas","Tomás das Sondas","Guia de campo",2235,-897,"Lia está na última sonda. A trilha do meio desce ao fundo da caldeira."),
        ("lia","Lia da Sonda","Batedora da caldeira",2128,-894,"O veio no fundo do vale pode explicar a crosta escura que se formou aqui."),
    ]:
        id_=place(key,"npc_rogue",x,z,kind="npc",label=name,solid=(.33,.33,1.75))
        npcs.append(dict(id=id_,name=name,role=role,x=x,z=z,asset="npc_rogue",color="#e4c9ad",
                         bio=role,region=ID,dialog=dialog))

    for i,(x,z) in enumerate([(2210,-892),(2198,-879),(2187,-896),(2181,-876),
                              (2176,-910),(2164,-890),(2150,-887),(2139,-898)]):
        id_=place(f"obsidiana_{i:02d}","abyss_ore",x,z,kind="resource",label="Obsidiana profunda",
                  rotation=i*35,solid=(.58,.54,.84))
        resources.append(dict(id=id_,name="Obsidiana profunda",item="deep_obsidian",tool="pickaxe",x=x,z=z,
                              tier=2,capacity=3,interval_ms=8700,respawn_ms=225000))
    for species,name,points in [
        ("abyss_hound","Fera das Cinzas",[(2212,-910),(2200,-887),(2180,-880),(2167,-862),(2154,-893),(2136,-879)]),
        ("abyss_sentinel","Sentinela do Abismo",[(2227,-888),(2202,-913),(2177,-907),(2160,-897),(2148,-903),(2138,-911)]),
    ]:
        for i,(x,z) in enumerate(points):
            id_=place(f"{species}_{i:02d}",species,x,z,kind="creature",label=name,rotation=i*43)
            placements[-1]["level"]=50
            mobs.append(dict(id=id_,name=name,species=species,level=50,x=x,z=z))

    rng=random.Random(908)
    route=[p for points in ROUTES for p in winding_trail(points)]
    for i in range(130):
        x=rng.uniform(2115,2244)
        a,b=BANKS(x)
        z=rng.uniform(a+3,b-3)
        if any(math.hypot(x-p["x"]-ORIGIN,z-p["z"])<5.0 for p in placements):
            continue
        if any(math.dist((x,z),(m["x"]+ORIGIN,m["z"]))<m["hx"]+2 for m in boxes):
            continue
        if any(math.dist((x,z),p)<3.7 for p in route):
            continue
        asset=rng.choice(["cliff_rock","boulder","boulder","rock","rock"])
        place(f"talude_{i:03d}",asset,x,z,source="rust" if asset!="rock" else "",
              scale=round(rng.uniform(.55,2.05),2),rotation=round(rng.uniform(0,360),2))

    save(CLIENT,ID,dict(meshes=meshes,placements=placements))
    def poly(points,origin):
        return Polygon([(x+origin-ORIGIN,z) for x,z in points])

    new=Polygon(outline)
    old=poly(cliffs["coastal_outline"],2248)
    connected=new.union(old,grid_size=.001)
    assert connected.geom_type=="Polygon" and connected.is_valid
    mirror(ID+"_collision",dict(version=1,spawn=[2246-ORIGIN,-906],bounds=[0,144,-954],max_z=-830,
                                radius=.34,boundary=[[round(x,4),round(z,4)] for x,z in connected.exterior.coords[:-1]],boxes=boxes))
    garden=read(CLIENT,"jardim_coral")["meshes"][0]
    prior=read(CLIENT,"falesias_trovao_collision")
    join=old.union(poly(garden["coastal_outline"],2080),grid_size=.001).union(
        new.intersection(box(DIVIDE-ORIGIN-2,-955,180,-830)),grid_size=.001)
    assert join.geom_type=="Polygon" and join.is_valid
    prior["boundary"]=[[round(x+ORIGIN-2248,4),round(z,4)] for x,z in join.exterior.coords[:-1]]
    mirror("falesias_trovao_collision",prior)
    regions=read(CLIENT,"regions")
    districts=[d for d in regions["districts"] if d["id"]!=ID]
    index=next(i for i,d in enumerate(districts) if d["id"]=="falesias_trovao")
    districts.insert(index+1,dict(id=ID,origin=[ORIGIN,0],bounds=[ORIGIN,DIVIDE,-954,-830],
                                 title="Vale do Abismo · 50",pvp=True,island_part=True,
                                 shore_joins={"falesias_trovao":[DIVIDE,-955,2284,-830]}))
    regions["districts"]=districts
    mirror("regions",regions)
    mirror("npcs",npcs)
    mirror("resources",resources)
    save(SERVER,"mobs",mobs)


if __name__=="__main__":
    build()
