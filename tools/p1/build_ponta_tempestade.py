"""Bake I09's headland, headland paths, lighthouse ruins and link to I08."""
import math
import random

from scipy.interpolate import PchipInterpolator
from shapely.geometry import Polygon, box

from build_ancoradouro import island_height, smooth
from build_archipelago import mesh
from build_coroa_ilha import fitted_trail
from build_recanto import CLIENT, SERVER, mirror, read, save

ID = "ponta_tempestade"
ORIGIN, DIVIDE, VALE_ORIGIN = 1960, 2104, 2104
SEA = -.58
SECTIONS = [
    (1963,-992,-991),(1974,-1004,-976),(1993,-1019,-963),(2018,-1027,-946),
    (2036,-1017,-937),(2053,-1004,-930),(2070,-991,-929),(2088,-961,-925),
    (2104,-922,-894),(2115,-916,-884),(2126,-910,-886),
]
BANKS = PchipInterpolator([p[0] for p in SECTIONS], [p[1:] for p in SECTIONS])
CROSS = [-.055,0,.025,.06,.105,.155,.22,.29,.36,.43,.5,.57,.64,.71,.78,.845,.895,.94,.975,1,1.055]
ROUTES = [
    [(2128,-896),(2120,-901),(2113,-905),(2104,-907),(2095,-922),(2084,-936),
     (2067,-949),(2052,-952),(2037,-965),(2022,-980),(2008,-984),(1992,-992)],
    [(2052,-952),(2040,-945),(2027,-953),(2015,-963),(2005,-973),(1992,-992)],
]


def headland(previous):
    samples = [SECTIONS[0][0]]
    for a,b in zip(SECTIONS,SECTIONS[1:]):
        steps = math.ceil((b[0]-a[0])/2)
        samples.extend(a[0]+(b[0]-a[0])*i/steps for i in range(1,steps+1))
    vertices, faces, north, south = [], [], [], []
    for x in samples:
        a,b = BANKS(x)
        north.append([round(x-ORIGIN,3),round(float(a),3)])
        south.append([round(x-ORIGIN,3),round(float(b),3)])
        for p in CROSS:
            z = float(a+(b-a)*p)
            shore = min(z-a,b-z,x-samples[0])
            top = 7.6+13*smooth(2102,2011,x)+1.25*math.sin(x*.116+z*.073)
            y = SEA+top*smooth(0,13,shore) if shore>=0 else SEA+.33*shore
            shelter = (1-smooth(3.5,8,abs(x-2084)))*(1-smooth(2.8,6.2,abs(z+933)))
            y += (4.9-y)*shelter
            if x > DIVIDE:
                old = island_height(previous,x,z,VALE_ORIGIN)
                if math.isfinite(old):
                    y += (old-.06-y)*smooth(DIVIDE,2126,x)*smooth(SEA+.12,3.2,old)
            vertices.append([round(x-ORIGIN,3),round(float(y),3),round(z,3)])
    width = len(CROSS)
    for row in range(len(samples)-1):
        for col in range(width-1):
            a = row*width+col
            b = a+width
            faces.extend([[a,b,b+1],[a,b+1,a+1]])
    outline = north+south[::-1]
    return mesh(ID+"_floor",vertices,faces,"#726d65",authored_relief=True,coastal_outline=outline,
                exposed_rock=True,bare_ground=True), outline


def lighthouse(floor):
    """A shattered masonry drum with missing seaward wall and uneven courses."""
    rng = random.Random(909)
    x,z = 1989,-999
    base = island_height(floor,x,z,ORIGIN)-.7
    vertices, faces = [], []
    heights = [4.3,7.4,9.1,8.4,6.8,3.4,2.2,2.1,0,0,1.2,2.2]
    for i,h in enumerate(heights):
        if h == 0:
            continue
        first = len(vertices)
        a = (i+.018)*math.tau/len(heights)
        b = (i+.982)*math.tau/len(heights)
        for level in [0,.25,.62,1]:
            for angle,radius in [(a,4.2),(b,4.2),(b,3.42),(a,3.42)]:
                r = radius*(1-.12*level)+rng.uniform(-.026,.026)
                y = base+h*level+(rng.uniform(-.38,.38) if level==1 else 0)
                vertices.append([round(x-ORIGIN+math.cos(angle)*r,3),round(y,3),
                                 round(z+math.sin(angle)*r,3)])
        for row in range(3):
            for side in range(4):
                a = first+row*4+side
                b = first+row*4+(side+1)%4
                faces.extend([[a,b,a+4],[b,b+4,a+4]])
        a = first+12
        faces.extend([[a,a+1,a+2],[a,a+2,a+3]])
    return mesh(ID+"_farol",vertices,faces,"#756d65",masonry=True,stream=True,
                cast_shadow=True,visual_only=True)


def build():
    vale = read(CLIENT,"vale_abismo")["meshes"][0]
    floor,outline = headland(vale)
    trail = fitted_trail([(floor,ORIGIN),(vale,VALE_ORIGIN)],ROUTES,ORIGIN,ID+"_trail","#aba28e",
                          widths=[1.8,1.25])
    old = Polygon([(x+VALE_ORIGIN-ORIGIN,z) for x,z in vale["coastal_outline"]])
    connected = Polygon(outline).union(old,grid_size=.001)
    assert connected.geom_type=="Polygon" and connected.is_valid
    placements, boxes = [], []
    npcs = [n for n in read(CLIENT,"npcs") if n.get("region")!=ID]
    mobs = [m for m in read(SERVER,"mobs") if not m["id"].startswith(ID+"_")]

    def place(key,asset,x,z,kind="decor",label="",scale=1,rotation=0,source=""):
        id_ = f"{ID}_{key}"
        placements.append(dict(id=id_,asset=asset,x=x-ORIGIN,z=z,y=0,kind=kind,label=label,
                               scale=scale,rotation=rotation,asset_source=source))
        return id_

    def solid(id_,x,z,hx,hz,height,rotation=0):
        boxes.append(dict(id=id_,x=x-ORIGIN,z=z,hx=hx,hz=hz,height=height,rot=rotation))

    place("divisa","banner",2101,-907,"landmark","Ponta da Tempestade · PvP ativo",1.32)
    place("abrigo","gazebo",2084,-932,"landmark","Abrigo dos Náufragos",1.1,-17)
    place("mirante","banner",2040,-945,"landmark","Beiral das Velas",1.25)
    place("farol_marker","banner",1993,-993.5,"landmark","Farol Quebrado",1.34)
    place("campo","banner",2014,-978,"landmark","Pátio do Relâmpago",1.20)
    # Guard the collapsed drum at its actual outer rim, leaving the clearing open.
    for i in [0,1,2,3,4,5,6,7,10,11]:
        a = (i+.5)*math.tau/12
        solid(f"{ID}_muralha_{i}",1989+3.81*math.cos(a),-999+3.81*math.sin(a),.52,1.06,3,-math.degrees(a))

    x,z = 2080,-937
    name = "Inês dos Destrossos"
    role = "Sobrevivente da expedição"
    id_ = place("ines","npc_rogue",x,z,"npc",name)
    solid(id_,x,z,.33,.33,1.75)
    npcs.append(dict(id=id_,name=name,role=role,x=x,z=z,asset="npc_rogue",color="#dfcbb5",
                     bio=role,region=ID,dialog="A expedição chegou até o farol. Só eu voltei ao abrigo."))

    for i,(asset,x,z,yaw,scale,source) in enumerate([
        ("bonfire",2081,-932,0,1,""),("crate",2086,-932,18,1,""),("barrel",2088,-936,16,1,""),
        ("bench",2078,-933,76,1,""),("fence",2083,-929,12,1,""),("fence",2086,-929,11,1,""),
        ("rock",2041,-943,29,1.45,""),("cliff_rock",2039,-977,37,1.72,"rust"),
        ("cliff_rock",2026,-969,-60,1.38,"rust"),("boulder",2017,-997,61,1.9,"rust"),
        ("boulder",1997,-978,44,2.22,"rust"),("rock",1986,-988,65,1.3,""),
        ("barrel",1990,-991,40,.85,""),("crate",1992,-991,62,.85,""),
        ("cliff_rock",1982,-1001,38,2.2,"rust"),("cliff_rock",1969,-994,19,1.7,"rust"),
        ("dead_tree",2060,-972,51,1.2,"rust"),("dead_tree",2047,-943,82,.92,"rust"),
        ("dead_tree",2021,-996,67,1.24,"rust"),("dead_tree",2000,-974,35,1.04,"rust"),
    ]):
        id_ = place(f"vestigio_{i:02d}",asset,x,z,scale=scale,rotation=yaw,source=source)
        if asset=="cliff_rock":
            solid(id_,x,z,.55*scale,.61*scale,1.55*scale,yaw)

    for i,(x,z) in enumerate([(2055,-959),(2032,-953),(2020,-993),(2009,-969),(1995,-1006)]):
        id_ = place(f"batedor_{i:02d}","storm_tern",x,z,"creature","Andorinha da Tormenta",rotation=i*45)
        placements[-1]["level"] = 50
        mobs.append(dict(id=id_,name="Andorinha da Tormenta",species="storm_tern",level=50,x=x,z=z))
    id_ = place("elite","storm_warden",2005,-987.2,"creature","Regente da Tempestade",rotation=65)
    placements[-1]["level"] = 50
    mobs.append(dict(id=id_,name="Regente da Tempestade",species="storm_warden",level=50,x=2005,z=-987.2))

    save(CLIENT,ID,dict(meshes=[floor,trail,lighthouse(floor)],placements=placements))
    bounds = [ORIGIN,DIVIDE,-1030,-893]
    boundary = [[round(x,4),round(z,4)] for x,z in connected.exterior.coords[:-1]]
    mirror(ID+"_collision",dict(version=1,spawn=[2103-ORIGIN,-909],bounds=[0,DIVIDE-ORIGIN,-1030],
                                max_z=-893,radius=.34,boundary=boundary,boxes=boxes))
    prior = read(CLIENT,"vale_abismo_collision")
    previous_boundary = Polygon([(x+VALE_ORIGIN-ORIGIN,z) for x,z in prior["boundary"]])
    joint = previous_boundary.union(Polygon(outline).intersection(box(DIVIDE-ORIGIN-2,-954,166,-830)),grid_size=.001)
    assert joint.geom_type=="Polygon" and joint.is_valid
    prior["boundary"] = [[round(x+ORIGIN-VALE_ORIGIN,4),round(z,4)] for x,z in joint.exterior.coords[:-1]]
    mirror("vale_abismo_collision",prior)
    regions = read(CLIENT,"regions")
    districts = [d for d in regions["districts"] if d["id"]!=ID]
    index = next(i for i,d in enumerate(districts) if d["id"]=="vale_abismo")
    districts.insert(index+1,dict(id=ID,origin=[ORIGIN,0],bounds=bounds,
                                 title="Ponta da Tempestade · 50",pvp=True,island_part=True,
                                 shore_joins={"vale_abismo":[DIVIDE,-925,2130,-877]}))
    regions["districts"] = districts
    mirror("regions",regions)
    voyage = read(CLIENT,"voyage")
    voyage["bounds"][2] = min(voyage["bounds"][2],-1100)
    mirror("voyage",voyage)
    mirror("npcs",npcs)
    save(SERVER,"mobs",mobs)


if __name__ == "__main__":
    build()
