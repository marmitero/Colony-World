"""Bake the northern headland, its basalt arches and the trail from I06."""
import math
import random

from scipy.interpolate import PchipInterpolator
from shapely.geometry import Polygon, box

from build_ancoradouro import island_height, smooth, winding_trail
from build_archipelago import mesh
from build_coroa_ilha import fitted_trail
from build_recanto import CLIENT, SERVER, mirror, read, save

ID = "falesias_trovao"
ORIGIN = 2248
DIVIDE = -785
SEA = -.58
SECTIONS = [
    (-958,2301,2303),(-948,2285,2323),(-928,2262,2335),(-909,2254,2348),
    (-891,2268,2351),(-869,2255,2356),(-849,2252,2347),(-829,2267,2334),
    (-810,2260,2314),(-785,2258,2303),(-765,2260,2300),(-741,2269,2295),
]
BANKS = PchipInterpolator([p[0] for p in SECTIONS], [p[1:] for p in SECTIONS])
CROSS = [-.045,0,.018,.043,.073,.111,.153,.207,.271,.341,.42,.50,.58,.658,
         .727,.790,.847,.891,.929,.957,.981,1,1.042]
ROUTES = [
    [(2267,-705),(2274,-726),(2280,-746),(2280,-769),(2280,-787),(2283,-806),
     (2290,-824),(2294,-844),(2296,-863),(2298,-883),(2303,-905),(2300,-927),(2302,-941)],
    [(2290,-824),(2279,-830),(2271,-842),(2273,-853),(2279,-865),(2296,-875)],
    [(2296,-863),(2314,-856),(2330,-863),(2334,-878),(2327,-890),(2301,-893)],
]


def floor_mesh(previous):
    zs = [SECTIONS[0][0]]
    for a,b in zip(SECTIONS,SECTIONS[1:]):
        n = math.ceil((b[0]-a[0])/2.45)
        zs.extend(a[0]+(b[0]-a[0])*i/n for i in range(1,n+1))
    vertices,faces,west,east = [],[],[],[]
    for z in zs:
        left,right = BANKS(z)
        west.append([round(float(left)-ORIGIN,3),round(z,3)])
        east.append([round(float(right)-ORIGIN,3),round(z,3)])
        for cross in CROSS:
            x = float(left+(right-left)*cross)
            edge = min(x-left,right-x,z-zs[0])
            y = SEA+.34*edge
            if edge>=0:
                rise = 6.7+20.4*(1-smooth(-890,-769,z))
                rise += 1.8*math.sin(z*.09+x*.068) + 1.3*math.sin(x*.164)
                shelf = .78+.22*smooth(.13,.53,cross)
                y = SEA+rise*shelf*smooth(0,13,x-left)*smooth(0,15,right-x)*smooth(0,21,z-zs[0])
            if z>-769:
                old = island_height(previous,x,z,2080)
                if math.isfinite(old):
                    blend = smooth(-769,-743,z)*smooth(SEA+.2,2.5,old)
                    y += (old-.04-y)*blend
            vertices.append([round(x-ORIGIN,3),round(float(y),3),round(z,3)])
    width = len(CROSS)
    for row in range(len(zs)-1):
        for col in range(width-1):
            a=row*width+col
            b=a+width
            faces.extend([[a,a+1,b+1],[a,b+1,b]])
    outline=west+east[::-1]
    return mesh(ID+"_floor",vertices,faces,"#777b65",authored_relief=True,coastal_outline=outline,exposed_rock=True),outline


def arch(name, x, z, ground, width, angle):
    """A bent ring of basalt with independently collidable footings."""
    vertices,faces = [],[]
    radians = math.radians(angle)
    def ring(a,rise):
        end=abs(math.cos(a))
        y = ground-.55+(4.35+rise+.68*math.sin(a*9))*math.sin(a)
        r=width+rise
        for side in [-1,1]:
            lx=math.cos(a)*r
            lz=side*(1.10+.30*end+.15*math.sin(a*6))
            wx=x+lx*math.cos(radians)-lz*math.sin(radians)
            wz=z+lx*math.sin(radians)+lz*math.cos(radians)
            vertices.append([round(wx-ORIGIN,3),round(y+.18*side*math.cos(a*3),3),round(wz,3)])
    segments=18
    for step in range(segments+1):
        a=math.pi*step/segments
        ring(a,0)
        ring(a,1.62+.27*math.sin(a*7))
    for i in range(segments):
        for a,b in [(0,1),(1,3),(3,2),(2,0)]:
            j=4*i
            faces.extend([[j+a,j+b,j+b+4],[j+a,j+b+4,j+a+4]])
    return mesh(name,vertices,faces,"#716c63",stream=True,cast_shadow=True,visual_only=True,basalt=True)


def build():
    garden=read(CLIENT,"jardim_coral")["meshes"][0]
    floor,outline=floor_mesh(garden)
    meshes=[floor,fitted_trail([(floor,ORIGIN),(garden,2080)],ROUTES,ORIGIN,ID+"_trail","#a59c88")]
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

    place("divisa","banner",2276,-786,kind="landmark",label="Falésias do Trovão · PvP ativo",scale=1.29)
    place("marca_leste","banner",2284,-786,scale=1.25)
    place("posto","gazebo",2287,-802,kind="landmark",label="Posto dos Arcos",scale=1.35,rotation=14)
    place("garganta","banner",2291,-852,kind="landmark",label="Arco das Rajadas",scale=1.25)
    place("beiral","banner",2334,-880,kind="landmark",label="Beiral do Trovão",scale=1.27)
    place("fim","banner",2303,-935,kind="landmark",label="Ponta do Eco",scale=1.26)
    for i,(x,z,width,rotation) in enumerate([(2295,-850,4.0,2),(2300,-900,4.75,-9),(2333,-879,3.7,0)]):
        y=island_height(floor,x,z,ORIGIN)
        meshes.append(arch(f"{ID}_arco_{i:02d}",x,z,y,width,rotation))
        # The collision envelope covers the stone at either side, leaving
        # the full central passage clear under the raised ring.
        a=math.radians(rotation)
        for side in [-1,1]:
            radius=side*(width+.68)
            wx,wz=x+radius*math.cos(a),z+radius*math.sin(a)
            place(f"base_{i}_{side+1}","cliff_rock",wx,wz,source="rust",
                  scale=.94,rotation=-rotation,solid=(1.09,1.25,1.8))
    for i,(asset,x,z,yaw) in enumerate([
        ("bench",2288,-804,14),("fence",2289,-801,35),("crate",2286,-800,22),("barrel",2289,-799,28),
        ("bonfire",2288,-806,0),("fence",2272,-843,84),("fence",2277,-860,55),
        ("crate",2318,-859,20),("fence",2337,-875,90),("fence",2333,-883,95),
    ]):
        place(f"apoio_{i:02d}",asset,x,z,rotation=yaw)
    npc=place("dora","npc_rogue",2285,-800,kind="npc",label="Dora dos Arcos",solid=(.33,.33,1.75))
    npcs.append(dict(id=npc,name="Dora dos Arcos",role="Reparadora de marcos",x=2285,z=-800,asset="npc_rogue",
                     color="#e5cda9",bio="Mantém livres as trilhas sob os arcos e registra as fendas após cada tempestade.",
                     region=ID,dialog="Os veios claros marcam as pedras atingidas. Siga a prateleira oeste para ver os primeiros."))

    for i,(x,z) in enumerate([(2294,-817),(2275,-836),(2276,-853),(2284,-869),
                              (2318,-864),(2329,-881),(2316,-907),(2291,-924)]):
        id_=place(f"quartzo_{i:02d}","storm_quartz",x,z,kind="resource",label="Quartzo carregado",
                  rotation=i*43,solid=(.65,.60,.87))
        resources.append(dict(id=id_,name="Quartzo carregado",item="charged_quartz",tool="pickaxe",x=x,z=z,
                              tier=2,capacity=3,interval_ms=8400,respawn_ms=220000))
    for species,name,level,points in [
        ("storm_tern","Ave da Trovoada",49,[(2274,-809),(2272,-852),(2279,-881),(2308,-858),(2325,-892),(2290,-929)]),
        ("storm_golem","Golem de Fulgurita",50,[(2287,-834),(2285,-857),(2307,-880),(2322,-875),(2297,-917),(2311,-928)]),
    ]:
        for i,(x,z) in enumerate(points):
            id_=place(f"{species}_{i:02d}",species,x,z,kind="creature",label=name,rotation=i*41)
            placements[-1]["level"]=level
            mobs.append(dict(id=id_,name=name,species=species,level=level,x=x,z=z))

    rng=random.Random(907)
    trail_points=[p for route in ROUTES for p in winding_trail(route)]
    for i in range(170):
        z=rng.uniform(-945,-794)
        left,right=BANKS(z)
        x=rng.uniform(left+2,right-2)
        if any(math.hypot(x-p["x"]-ORIGIN,z-p["z"])<4.5 for p in placements):
            continue
        if any(math.dist((x,z),point)<3.7 for point in trail_points):
            continue
        edge=min(x-left,right-x)<15
        asset=rng.choice(["cliff_rock","boulder"]) if edge else rng.choice(["rock","grass","pine","fern","boulder"])
        source={"cliff_rock":"rust","boulder":"rust","pine":"forest","fern":"forest"}.get(asset,"")
        place(f"fosso_{i:03d}",asset,x,z,source=source,scale=round(rng.uniform(.65,1.85),2),rotation=round(rng.uniform(0,360),2))

    save(CLIENT,ID,dict(meshes=meshes,placements=placements))
    def poly(points,origin):
        return Polygon([(x+origin-ORIGIN,z) for x,z in points])

    new_land=Polygon(outline)
    garden_land=poly(garden["coastal_outline"],2080)
    coroa_land=poly(read(CLIENT,"coroa_ilha")["meshes"][0]["coastal_outline"],1880)
    whole=new_land.union(garden_land,grid_size=.001)
    assert whole.geom_type=="Polygon" and whole.is_valid
    mirror(ID+"_collision",dict(version=1,spawn=[2280-ORIGIN,-787],bounds=[0,115,-958],max_z=DIVIDE,
                                radius=.34,boundary=[[round(x,4),round(z,4)] for x,z in whole.exterior.coords[:-1]],boxes=boxes))
    prior=read(CLIENT,"jardim_coral_collision")
    land=garden_land.union(coroa_land,grid_size=.001).union(new_land.intersection(box(0,DIVIDE-2,115,-735)),grid_size=.001)
    prior["boundary"]=[[round(x+ORIGIN-2080,4),round(z,4)] for x,z in land.exterior.coords[:-1]]
    mirror("jardim_coral_collision",prior)
    regions=read(CLIENT,"regions")
    districts=[d for d in regions["districts"] if d["id"]!=ID]
    index=next(i for i,d in enumerate(districts) if d["id"]=="jardim_coral")
    districts[index]["bounds"][2]=DIVIDE
    districts[index]["extensions"]=[[2100,ORIGIN,-805,DIVIDE],[ORIGIN,2363,DIVIDE,-741]]
    districts.insert(index+1,dict(id=ID,origin=[ORIGIN,0],bounds=[ORIGIN,2363,-958,DIVIDE],
                                 title="Falésias do Trovão · 49–50",pvp=True,island_part=True,
                                 shore_joins={"jardim_coral":[DIVIDE,-735]}))
    regions["districts"]=districts
    mirror("regions",regions)
    mirror("npcs",npcs)
    mirror("resources",resources)
    save(SERVER,"mobs",mobs)


if __name__=="__main__":
    build()
