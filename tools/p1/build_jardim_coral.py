"""Generate the tide terraces and their connection to the eastern Coroa."""
import math
import random

from scipy.interpolate import PchipInterpolator
from shapely.geometry import Polygon, box

from build_ancoradouro import island_height, smooth, winding_trail
from build_archipelago import mesh
from build_coroa_ilha import fitted_trail
from build_recanto import CLIENT, SERVER, mirror, read, save

ID = "jardim_coral"
ORIGIN = 2080
DIVIDE = 2100
SEA = -.58
# The concave southern bank leaves a navigable arm between the terraces.
SECTIONS = [
    (2083,-791,-745),(2094,-794,-733),(2100,-795,-724),(2118,-794,-702),
    (2135,-793,-674),(2164,-786,-638),(2186,-790,-636),(2204,-786,-660),
    (2222,-785,-697),(2241,-779,-704),(2254,-779,-673),(2274,-761,-651),
    (2290,-747,-663),(2304,-713,-686),(2313,-698,-697),
]
BANKS = PchipInterpolator([p[0] for p in SECTIONS], [p[1:] for p in SECTIONS])
CROSS = [-.055,-.028,0,.015,.036,.066,.11,.155,.22,.28,.34,.42,.50,.57,
         .64,.70,.76,.81,.86,.905,.94,.968,.986,1,1.023,1.051,1.085]
ROUTES = [
    [(2095,-770),(2108,-768),(2128,-755),(2147,-741),(2164,-726),
     (2182,-716),(2205,-720),(2227,-726),(2248,-717),(2267,-705),(2292,-700)],
    [(2158,-731),(2162,-707),(2174,-686),(2186,-672),(2185,-655)],
    [(2248,-717),(2255,-697),(2267,-681),(2284,-677)],
    [(2164,-726),(2159,-751),(2168,-769),(2181,-775)],
]


def floor_mesh(previous):
    stations = [SECTIONS[0][0]]
    for left,right in zip(SECTIONS,SECTIONS[1:]):
        a,b = left[0],right[0]
        steps = math.ceil((b-a)/2.7)
        stations.extend(a+(b-a)*i/steps for i in range(1,steps+1))
    vertices,faces,north_edge,south_edge = [],[],[],[]
    for x in stations:
        north,south = BANKS(x)
        north_edge.append([round(x-ORIGIN,3),round(float(north),3)])
        south_edge.append([round(x-ORIGIN,3),round(float(south),3)])
        for cross in CROSS:
            z = float(north+(south-north)*cross)
            edge = min(z-north,south-z,stations[-1]-x)
            height = SEA + edge*.29
            if edge >= 0:
                # Low beach, upper shelf and a sloping crest. Vary the shelf
                # edges alongshore so they follow the shape of the inlet.
                back = south-z
                curl = 4.2*math.sin(x*.051) + 1.3*math.sin(x*.184+z*.063)
                shelf = (1.7*smooth(0,10,back) + 2.55*smooth(8,19,back+curl)
                         + 3.85*smooth(25,47,back+curl))
                ridge = 4.2 + 2.0*math.sin(x*.069+z*.054)
                height = SEA+(shelf+ridge*smooth(32,65,back))*smooth(0,18,z-north)*smooth(0,24,stations[-1]-x)
            if x < 2105:
                old = island_height(previous,x,z,1880)
                if math.isfinite(old):
                    carry = (1-smooth(2084,2105,x))*smooth(SEA+.2,2.6,old)
                    height += carry*(old-.045-height)
            vertices.append([round(x-ORIGIN,3),round(float(height),3),round(z,3)])
    size=len(CROSS)
    for row in range(len(stations)-1):
        for col in range(size-1):
            a=row*size+col
            b=a+size
            faces.extend([[a,b,b+1],[a,b+1,a+1]])
    outline=north_edge+south_edge[::-1]
    return mesh(ID+"_floor",vertices,faces,"#828c67",authored_relief=True,coastal_outline=outline,exposed_rock=True,tide_terrace=True),outline


def build():
    coroa=read(CLIENT,"coroa_ilha")
    previous=next(m for m in coroa["meshes"] if m["id"]=="coroa_ilha_floor")
    floor,outline=floor_mesh(previous)
    meshes=[floor,fitted_trail([(floor,ORIGIN),(previous,1880)],ROUTES,ORIGIN,ID+"_trail","#b9a787")]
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

    place("limite","banner",2101,-775,kind="landmark",label="Jardim de Coral · PvP ativo",scale=1.3)
    place("limite_sul","banner",2101,-761,scale=1.24)
    place("mirante","gazebo",2141,-738,kind="landmark",label="Mirante da Água Clara",scale=1.48,rotation=12)
    place("terracos","banner",2178,-681,kind="landmark",label="Terraços de Maré",scale=1.26)
    place("canal","cliff_rock",2229,-708,kind="landmark",label="Canal das Conchas",source="rust",scale=2.0)
    place("enseada","banner",2270,-672,kind="landmark",label="Enseada das Conchas",scale=1.22)
    place("fim","banner",2293,-701,kind="landmark",label="Mirante das Espumas",scale=1.25)
    for i,(asset,x,z,yaw) in enumerate([
        ("bench",2142,-740,104),("fence",2144,-736,25),("fence",2145,-738,70),("barrel",2139,-739,11),
        ("crate",2142,-736,23),("bonfire",2144,-734,0),("fence",2180,-661,24),("bench",2182,-660,95),
        ("crate",2174,-689,18),("barrel",2175,-687,25),("fence",2264,-675,81),("fence",2273,-675,89),
    ]):
        place(f"apoio_{i:02d}",asset,x,z,rotation=yaw)
    npc=place("nina","npc_ranger",2141,-744,kind="npc",label="Nina dos Terraços",solid=(.33,.33,1.75))
    npcs.append(dict(id=npc,name="Nina dos Terraços",role="Naturalista",x=2141,z=-744,asset="npc_ranger",
                     color="#e7d1a9",bio="Registra os recifes que a maré expõe e as jazidas fossilizadas.",
                     region=ID,dialog="O recife vivo pertence à maré. Procure coral fossilizado nas prateleiras secas."))
    for npc_entry in npcs:
        if npc_entry["id"]=="coroa_ilha_alda":
            npc_entry["dialog"]="Os veios ficam na encosta leste. Depois do mirante, a trilha desce até o Jardim de Coral."

    for i,(x,z) in enumerate([(2167,-696),(2182,-679),(2178,-662),(2196,-680),(2218,-712),
                              (2240,-733),(2261,-689),(2279,-684)]):
        id_=place(f"fossil_{i:02d}","coral_deposit",x,z,kind="resource",label="Coral fossilizado",
                   rotation=i*43,solid=(.64,.58,.87))
        resources.append(dict(id=id_,name="Coral fossilizado",item="coral_fossil",tool="pickaxe",x=x,z=z,
                              tier=2,capacity=3,interval_ms=8000,respawn_ms=210000))

    for species,name,level,points in [
        ("tide_crab","Caranguejo dos Terraços",48,[(2160,-684),(2173,-669),(2191,-671),(2206,-700),(2257,-683),(2286,-694)]),
        ("tide_elemental","Elemental de Salmoura",49,[(2157,-719),(2188,-701),(2213,-728),(2234,-719),(2258,-713),(2280,-711)]),
    ]:
        for i,(x,z) in enumerate(points):
            id_=place(f"{species}_{i:02d}",species,x,z,kind="creature",label=name,rotation=i*51)
            placements[-1]["level"]=level
            mobs.append(dict(id=id_,name=name,species=species,level=level,x=x,z=z))

    # The coral beds read as colonies along the lower terrace, without
    # adding gatherable nodes to the living reef.
    for i,x in enumerate([2162,2169,2174,2180,2190,2195,2200,2208,2213,2227,2233,2242,2245,2253,2266,2275]):
        _,south=BANKS(x)
        z=south-(2.9+1.6*math.sin(i*1.95))
        place(f"coral_vivo_{i:02d}","coral_colony",x,float(z),kind="reef",rotation=i*39,scale=round(.96+.46*math.sin(i*1.47)**2,2))
        if i%2==0:
            nx=x+1.25
            _,water_bank=BANKS(nx)
            place(f"coral_mare_{i:02d}","coral_colony",nx,float(water_bank+.86),kind="reef",
                  rotation=i*41,scale=1.32)

    rng=random.Random(906)
    path=[p for route in ROUTES for p in winding_trail(route)]
    for i in range(200):
        x=rng.uniform(2109,2299)
        north,south=BANKS(x)
        z=rng.uniform(north+4,south-4)
        if any(math.hypot(x-p["x"]-ORIGIN,z-p["z"])<3.9 for p in placements):
            continue
        if any(math.dist((x,z),p)<3.8 for p in path):
            continue
        beach=south-z<17 or z-north<15
        asset=rng.choice(["rock","boulder","rock"]) if beach else rng.choice(["rock","grass","pine","fern","bush"])
        source={"boulder":"rust","pine":"forest","fern":"forest"}.get(asset,"")
        place(f"duna_{i:03d}",asset,x,z,source=source,scale=round(rng.uniform(.60,1.64),2),rotation=round(rng.uniform(0,360),2))

    save(CLIENT,ID,dict(meshes=meshes,placements=placements))
    new_land=Polygon(outline)
    def polygon(points,origin):
        return Polygon([(x+origin-ORIGIN,z) for x,z in points])

    coroa_land=polygon(previous["coastal_outline"],1880)
    escarpa=read(CLIENT,"escarpa_vento")["meshes"][0]
    ruinas=read(CLIENT,"ruinas_vigia")["meshes"][0]
    coroa_base=coroa_land.union(polygon(escarpa["coastal_outline"],1660),grid_size=.001)
    coroa_base=coroa_base.union(polygon(ruinas["coastal_outline"],1935).intersection(box(0-ORIGIN,-708,2500-ORIGIN,-658)),grid_size=.001)
    combined=coroa_base.union(new_land.intersection(box(0,-805,DIVIDE-ORIGIN+2,-590)),grid_size=.001)
    assert combined.geom_type=="Polygon" and combined.is_valid
    prior=read(CLIENT,"coroa_ilha_collision")
    prior["boundary"]=[[round(x+ORIGIN-1880,4),round(z,4)] for x,z in combined.exterior.coords[:-1]]
    mirror("coroa_ilha_collision",prior)
    connected=new_land.union(coroa_land,grid_size=.001)
    assert connected.geom_type=="Polygon" and connected.is_valid
    boundary=[[round(x,4),round(z,4)] for x,z in connected.exterior.coords[:-1]]
    mirror(ID+"_collision",dict(version=1,spawn=[2102-ORIGIN,-769],bounds=[0,235,-805],max_z=-626,
                                radius=.34,boundary=boundary,boxes=boxes))
    regions=read(CLIENT,"regions")
    districts=[d for d in regions["districts"] if d["id"]!=ID]
    index=next(i for i,d in enumerate(districts) if d["id"]=="coroa_ilha")
    districts[index]["bounds"][1]=DIVIDE
    districts.insert(index+1,dict(id=ID,origin=[ORIGIN,0],bounds=[DIVIDE,2318,-805,-626],
                                 title="Jardim de Coral · 48–49",pvp=True,island_part=True,
                                 shore_joins={"coroa_ilha":[2080,-850,DIVIDE,-620]}))
    regions["districts"]=districts
    mirror("regions",regions)
    mirror("npcs",npcs)
    mirror("resources",resources)
    save(SERVER,"mobs",mobs)


if __name__=="__main__":
    build()
