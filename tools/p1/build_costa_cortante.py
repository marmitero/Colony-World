"""Build the cliffs north of the Ancoradouro in world coordinates."""
import math
import random

from scipy.interpolate import PchipInterpolator
from shapely.geometry import Polygon, box

from build_ancoradouro import island_height, smooth, winding_trail
from build_archipelago import mesh
from build_recanto import CLIENT, SERVER, mirror, read, save, trail

ID = "costa_cortante"
ORIGIN = 1650
DIVIDE = -568
SEA = -.58
# Z, west cliff foot, east banks.
SECTIONS = [
    (-762, 1743, 1745), (-752, 1718, 1775), (-735, 1688, 1797),
    (-713, 1671, 1811), (-691, 1692, 1824), (-673, 1679, 1818),
    (-654, 1683, 1800), (-639, 1702, 1816), (-620, 1709, 1826),
    (-602, 1734, 1822), (-585, 1744, 1804), (-571, 1757, 1797),
    (-558, 1763, 1795), (-549, 1770, 1792),
]
BANKS = PchipInterpolator([p[0] for p in SECTIONS], [p[1:] for p in SECTIONS])
PROFILE = [-.035, 0, .02, .038, .057, .077, .10, .13, .17, .22, .28,
           .35, .42, .49, .56, .63, .69, .75, .81, .86, .91, .95, 1, 1.035]
ROUTES = [
    [(1797,-526),(1785,-540),(1778,-552),(1776,-572),(1772,-592),
     (1760,-609),(1768,-628),(1757,-650),(1745,-671),(1751,-699),(1757,-723)],
    [(1770,-594),(1787,-608),(1799,-625),(1796,-640),(1784,-650)],
    [(1751,-699),(1735,-686),(1716,-670),(1702,-659)],
]


def floor_mesh(old_floor):
    # Include all sculpting stations and the district join, then subdivide.
    knots = sorted({p[0] for p in SECTIONS} | {DIVIDE})
    zs = [knots[0]]
    for a, b in zip(knots, knots[1:]):
        steps = math.ceil((b-a)/3.0)
        zs.extend(a+(b-a)*i/steps for i in range(1,steps+1))

    vertices, faces, west_edge, east_edge = [], [], [], []
    for z in zs:
        west, east = BANKS(z)
        west_edge.append([round(float(west)-ORIGIN,3),round(z,3)])
        east_edge.append([round(float(east)-ORIGIN,3),round(z,3)])
        for cross in PROFILE:
            x = float(west+(east-west)*cross)
            edge = min(x-west,east-x,z-zs[0])
            height = SEA + edge*.30
            if edge >= 0:
                crest = 7.9+1.5*math.sin(z*.128)+2.1*math.sin(z*.047+.8)
                cliff = crest*(1-smooth(.12,.70,cross))
                turf = 4.8+1.9*math.sin((z+673)*.038)+1.15*math.cos((x-1745)*.073)
                ramp = 1-smooth(-635,-563,z)
                height = SEA+(2.5+ramp*(turf+cliff))*smooth(0,8,x-west)*smooth(0,29,east-x)*smooth(0,15,z-zs[0])
            if z > -569:
                old = island_height(old_floor,x,z,1680)
                if math.isfinite(old):
                    blend = smooth(-569,-550,z)
                    height = (1-blend)*height+blend*(old-.04)
            vertices.append([round(x-ORIGIN,3),round(float(height),3),round(z,3)])
    size = len(PROFILE)
    for row in range(len(zs)-1):
        for col in range(size-1):
            a = row*size+col
            b = a+size
            faces.extend([[a,a+1,b+1],[a,b+1,b]])
    outline = west_edge+east_edge[::-1]
    return mesh(ID+"_floor",vertices,faces,"#7d875c",authored_relief=True,coastal_outline=outline,exposed_rock=True), outline


def build():
    landing = read(CLIENT,"ancoradouro_nevoa")
    old_floor = next(m for m in landing["meshes"] if m["id"]=="ancoradouro_nevoa_floor")
    floor, outline = floor_mesh(old_floor)
    meshes = [floor]
    for i, points in enumerate(ROUTES):
        meshes.append(trail(f"{ID}_trail_{i}",winding_trail(points),1.6 if i==0 else 1.1,"#a59576",.065,ORIGIN))
    placements, boxes = [], []
    npcs = [n for n in read(CLIENT,"npcs") if n.get("region")!=ID]
    resources = [r for r in read(CLIENT,"resources") if not r["id"].startswith(ID+"_")]
    mobs = [m for m in read(SERVER,"mobs") if not m["id"].startswith(ID+"_")]

    def place(name,asset,x,z,*,kind="decor",label="",scale=1,rotation=0,source="",solid=None):
        id_ = f"{ID}_{name}"
        placements.append(dict(id=id_,asset=asset,x=round(x-ORIGIN,3),z=round(z,3),y=0,scale=scale,
                               rotation=rotation,kind=kind,label=label,asset_source=source))
        if solid:
            hx,hz,height=solid
            boxes.append(dict(id=id_,x=round(x-ORIGIN,3),z=round(z,3),hx=hx,hz=hz,height=height,rot=rotation))
        return id_

    place("divisa","banner",1773,-569,kind="landmark",label="Costa Cortante · PvP ativo",rotation=80,scale=1.3)
    place("sinal","banner",1779,-569,rotation=100,scale=1.3)
    place("vigia","gazebo",1747,-725,kind="landmark",label="Vigia do Vento",scale=1.45,rotation=16)
    place("mirante","rock",1728,-700,kind="landmark",label="Falésia do Gume",scale=2.4)
    place("salinas","rock",1793,-625,kind="landmark",label="Veios da Maré",scale=1.75)
    for i,(asset,x,z,rotation) in enumerate([
        ("fence",1744,-724,9),("fence",1746,-728,85),("barrel",1749,-725,17),
        ("crate",1749,-723,21),("bench",1745,-723,18),("bonfire",1751,-725,0),
        ("fence",1726,-702,96),("fence",1725,-697,100),("banner",1728,-698,20),
        ("barrel",1792,-622,30),("crate",1794,-622,10),("fence",1795,-621,22),
    ]):
        place(f"apoio_{i:02d}",asset,x,z,rotation=rotation)

    npc = place("vigia_lidia","npc_rogue",1750,-720,kind="npc",label="Lídia das Falésias",solid=(.33,.33,1.75))
    npcs.append(dict(id=npc,name="Lídia das Falésias",role="Vigia da costa",x=1750,z=-720,asset="npc_rogue",
                     color="#e7c895",bio="Mantém os sinais da falésia acesos para quem vem do mar.",region=ID,
                     dialog="A trilha leste desce até os veios de sal. Ao oeste, as gaivotas defendem os ninhos."))

    for i,(x,z) in enumerate([(1788,-614),(1802,-626),(1799,-631),(1791,-643),
                              (1788,-650),(1779,-661),(1790,-681),(1793,-698)]):
        id_ = place(f"sal_{i:02d}","salt_vein",x,z,kind="resource",label="Sal cristalino",
                    source="rust",scale=1.15,rotation=i*43,solid=(.62,.55,.8))
        resources.append(dict(id=id_,name="Sal cristalino",item="rock_salt",tool="pickaxe",x=x,z=z,
                              tier=2,capacity=4,interval_ms=6800,respawn_ms=170000))

    for species,label,level,positions in [
        ("rock_crab","Siri da Falésia",47,[(1786,-604),(1800,-622),(1795,-641),(1783,-648),(1798,-676),(1798,-701)]),
        ("cliff_gull","Gaivota do Gume",48,[(1749,-631),(1730,-658),(1711,-666),(1732,-698),(1736,-719),(1758,-738)]),
    ]:
        for i,(x,z) in enumerate(positions):
            id_ = place(f"{species}_{i:02d}",species,x,z,kind="creature",label=label,
                        source="rust" if species=="rock_crab" else "",rotation=i*37)
            placements[-1]["level"] = level
            mobs.append(dict(id=id_,name=label,species=species,level=level,x=x,z=z))

    rng = random.Random(902)
    route_points = [p for route in ROUTES for p in winding_trail(route)]
    for i in range(245):
        z = rng.uniform(-748,-581)
        west,east = BANKS(z)
        x = rng.uniform(west+2,east-2)
        if any(math.hypot(x-p["x"]-ORIGIN,z-p["z"]) < 4 for p in placements):
            continue
        if any(math.dist((x,z),p)<3.6 for p in route_points):
            continue
        if x-west < 21:
            asset = rng.choice(["rock","boulder","boulder","grass"])
            scale = rng.uniform(1.1,3.5)
        elif east-x < 17:
            asset = rng.choice(["rock","rock","grass"])
            scale = rng.uniform(.45,1.5)
        else:
            asset = rng.choice(["pine","rock","grass","bush","fern"])
            scale = rng.uniform(.65,1.5)
        source = {"pine":"forest","fern":"forest","boulder":"rust"}.get(asset,"")
        place(f"campo_{i:03d}",asset,x,z,source=source,scale=round(scale,2),rotation=round(rng.uniform(0,360),2))

    save(CLIENT,ID,dict(meshes=meshes,placements=placements))
    old = read(CLIENT,"ancoradouro_nevoa_collision")
    new_land = Polygon(outline)
    landing_outline = Polygon([(x+1680-ORIGIN,z) for x,z in old_floor["coastal_outline"]])
    city_outline = read(CLIENT,"farol_vigilia_collision")["boundary"]
    old_land = landing_outline.union(Polygon([(x+1840-ORIGIN,z) for x,z in city_outline]),grid_size=.001)
    connected = new_land.union(old_land,grid_size=.001)
    # Give I01's side of the saddle the same continuous footing at the join.
    south = old_land.union(new_land.intersection(box(0,DIVIDE-2,200,-540)),grid_size=.001)
    assert south.geom_type=="Polygon" and south.is_valid
    old["boundary"] = [[round(x+ORIGIN-1680,3),round(z,3)] for x,z in south.exterior.coords[:-1]]
    mirror("ancoradouro_nevoa_collision",old)
    assert connected.geom_type=="Polygon" and connected.is_valid
    boundary = [[round(x,3),round(z,3)] for x,z in connected.exterior.coords[:-1]]
    # The existing district still owns coordinates south of the join.
    mirror(ID+"_collision",dict(version=1,spawn=[1776-ORIGIN,-572],bounds=[0,187,-762],max_z=DIVIDE,
                               radius=.34,boundary=boundary,boxes=boxes))
    regions = read(CLIENT,"regions")
    districts = [d for d in regions["districts"] if d["id"]!=ID]
    index = next(i for i,d in enumerate(districts) if d["id"]=="ancoradouro_nevoa")
    districts[index]["bounds"][2] = DIVIDE
    districts.insert(index+1,dict(id=ID,origin=[ORIGIN,0],bounds=[ORIGIN,1837,-762,DIVIDE],
                                  title="Costa Cortante · 47–48",pvp=True,island_part=True))
    regions["districts"] = districts
    for npc in npcs:
        if npc["id"]=="ancoradouro_nevoa_resgatador":
            npc["dialog"] = ("A estrada é vigiada. Ao sul há madeira nas balsas. "
                             "A trilha ao norte sobe para a Costa Cortante e o posto de Lídia.")
    mirror("regions",regions)
    mirror("npcs",npcs)
    mirror("resources",resources)
    save(SERVER,"mobs",mobs)


if __name__=="__main__":
    build()
