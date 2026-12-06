"""Generate the summit, ridge pass and southern trailhead of Coroa da Ilha."""
import math
import random

from scipy.interpolate import PchipInterpolator
from shapely import constrained_delaunay_triangles, get_parts, union_all
from shapely.geometry import Polygon, box
from shapely.prepared import prep

from build_ancoradouro import island_height, smooth, winding_trail
from build_archipelago import mesh
from build_recanto import CLIENT, SERVER, mirror, read, save, trail

ID = "coroa_ilha"
ORIGIN = 1880
DIVIDE = 1900
SEA = -.58
# Each station has a northern and a southern shore point.
SECTIONS = [
    (1880,-903,-881),(1891,-905,-874),(1900,-909,-868),(1915,-918,-856),
    (1932,-922,-832),(1955,-920,-804),(1977,-912,-763),(1994,-903,-712),
    (2012,-895,-677),(2031,-886,-665),(2050,-860,-677),(2074,-821,-712),
    (2096,-791,-733),(2118,-765,-745),(2128,-757,-756),
]
BANKS = PchipInterpolator([point[0] for point in SECTIONS], [point[1:] for point in SECTIONS])
CROSS = [-.035,0,.018,.044,.080,.121,.174,.233,.295,.358,.423,.485,.545,
         .604,.667,.728,.791,.845,.889,.926,.953,.979,1,1.034]
SUMMIT = (1990,-829)
ROUTES = [
    [(1900,-895),(1918,-888),(1938,-869),(1961,-860),(1980,-850),
     (1989,-838),(1990,-829)],
    [(1990,-829),(2005,-823),(2017,-813),(2028,-791),(2025,-770),(2019,-743),
     (2026,-718),(2024,-700)],
    [(2017,-813),(2038,-801),(2056,-786),(2073,-781),(2095,-770)],
    [(1956,-861),(1970,-879),(1989,-885),(2005,-873),(2014,-853),(2005,-823)],
]


def floor_mesh(previous):
    xs = [SECTIONS[0][0]]
    for left,right in zip(SECTIONS,SECTIONS[1:]):
        a,b = left[0],right[0]
        count = math.ceil((b-a)/2.6)
        xs.extend(a+(b-a)*i/count for i in range(1,count+1))
    vertices, faces, north_edge, south_edge = [], [], [], []
    for x in xs:
        north,south = BANKS(x)
        north_edge.append([round(x-ORIGIN,3),round(float(north),3)])
        south_edge.append([round(x-ORIGIN,3),round(float(south),3)])
        for cross in CROSS:
            z = float(north+(south-north)*cross)
            edge = min(z-north,south-z,xs[-1]-x)
            height = SEA+edge*.32
            if edge >= 0:
                crest = 7.4 + 12.0*math.exp(-((z+855)/66)**2) + 15.5*math.exp(-((x-1990)/48)**2-((z+829)/53)**2)
                relief = crest + 1.55*math.sin(x*.13)*math.cos(z*.087)
                plateau = 1-smooth(12,34,math.dist((x,z),SUMMIT))
                rise = relief+(32.5-relief)*plateau
                height = SEA+rise*smooth(0,18,z-north)*smooth(0,25,south-z)*smooth(0,21,xs[-1]-x)
            if x < 1920:
                old = island_height(previous,x,z,1660)
                if math.isfinite(old):
                    join = smooth(1884,1916,x)
                    height = old-.045+join*(height-old+.045)
            vertices.append([round(x-ORIGIN,3),round(float(height),3),round(z,3)])
    size = len(CROSS)
    for row in range(len(xs)-1):
        for col in range(size-1):
            a = row*size+col
            b = a+size
            faces.extend([[a,b,b+1],[a,b+1,a+1]])
    outline = north_edge+south_edge[::-1]
    return mesh(ID+"_floor",vertices,faces,"#858468",authored_relief=True,coastal_outline=outline,exposed_rock=True),outline


def fitted_trail(floors, routes=ROUTES, origin=ORIGIN, name=ID+"_trail", color="#b09d7f", widths=None):
    ribbons = []
    for i,points in enumerate(routes):
        width = widths[i] if widths is not None else (1.7 if i<2 else 1.28)
        strip = trail("strip",winding_trail(points),width,color,0,origin)
        for face in strip["faces"]:
            polygon = Polygon([(strip["vertices"][j][0],strip["vertices"][j][2]) for j in face])
            if polygon.area > 1e-8:
                ribbons.append(polygon)
    route = union_all(ribbons,grid_size=.001)
    extents = prep(route)
    vertices,faces = [],[]
    for ground,floor_origin in floors:
        for face in ground["faces"]:
            a,b,c = [(x+floor_origin-origin,y,z) for x,y,z in (ground["vertices"][j] for j in face)]
            polygon = Polygon([(a[0],a[2]),(b[0],b[2]),(c[0],c[2])])
            if polygon.area < 1e-6 or not extents.intersects(polygon):
                continue
            bx,bz,cx,cz = b[0]-a[0],b[2]-a[2],c[0]-a[0],c[2]-a[2]
            den = bx*cz-bz*cx
            for patch in get_parts(polygon.intersection(route)):
                if patch.geom_type!="Polygon" or patch.area < 1e-6:
                    continue
                for triangle in get_parts(constrained_delaunay_triangles(patch)):
                    start = len(vertices)
                    for x,z in list(triangle.exterior.coords)[:3]:
                        u = ((x-a[0])*cz-(z-a[2])*cx)/den
                        v = (bx*(z-a[2])-bz*(x-a[0]))/den
                        y = a[1]+u*(b[1]-a[1])+v*(c[1]-a[1])+.06
                        vertices.append([round(x,4),round(y,4),round(z,4)])
                    faces.append([start,start+2,start+1])
    return mesh(name,vertices,faces,color,stream=True,baked_overlay=True)


def monument(name,x,z,ground,radius,height,lean,angle):
    vertices,faces = [],[]
    seed = random.Random(name)
    radii = [seed.uniform(.82,1.16) for _ in range(7)]
    for fraction,size in [(0,1.0),(.18,1.03),(.81,.78),(1,.51)]:
        for i,r in enumerate(radii):
            bearing = angle+i*math.tau/len(radii)
            wx = x+math.cos(bearing)*r*radius*size+lean*fraction
            wz = z+math.sin(bearing)*r*radius*size*.82
            y = ground-.22+height*fraction+(0 if not fraction else .24*math.sin(bearing*2))
            vertices.append([round(wx-ORIGIN,3),round(y,3),round(wz,3)])
    n = len(radii)
    for ring in range(3):
        for i in range(n):
            a,b = ring*n+i,ring*n+(i+1)%n
            faces.extend([[a,b,b+n],[a,b+n,a+n]])
    faces.extend([[3*n,3*n+i,3*n+i+1] for i in range(1,n-1)])
    return mesh(name,vertices,faces,"#888573",stream=True,cast_shadow=True,masonry=True)


def build():
    previous = read(CLIENT,"escarpa_vento")
    escarpa_floor = next(m for m in previous["meshes"] if m["id"]=="escarpa_vento_floor")
    floor,outline = floor_mesh(escarpa_floor)
    meshes = [floor,fitted_trail([(floor,ORIGIN),(escarpa_floor,1660)])]
    npcs = [n for n in read(CLIENT,"npcs") if n.get("region")!=ID]
    resources = [r for r in read(CLIENT,"resources") if not r["id"].startswith(ID+"_")]
    creatures = [m for m in read(SERVER,"mobs") if not m["id"].startswith(ID+"_")]
    placements,boxes = [],[]

    def place(name,asset,x,z,*,kind="decor",label="",scale=1,rotation=0,source="",solid=None):
        id_ = f"{ID}_{name}"
        placements.append(dict(id=id_,asset=asset,x=round(x-ORIGIN,3),z=round(z,3),y=0,
                               scale=scale,rotation=rotation,kind=kind,label=label,asset_source=source))
        if solid:
            hx,hz,height = solid
            boxes.append(dict(id=id_,x=round(x-ORIGIN,3),z=round(z,3),hx=hx,hz=hz,height=height,rot=rotation))
        return id_

    place("divisa","banner",1901,-898,kind="landmark",label="Coroa da Ilha · PvP ativo",scale=1.24)
    place("sinal_oeste","banner",1902,-891,scale=1.24)
    place("marco","banner",1987,-828,kind="landmark",label="Marco do Cume",scale=1.38)
    place("veios","cliff_rock",2056,-791,kind="landmark",label="Veios do Coração",source="rust",scale=1.6)
    place("pouso","gazebo",2029,-702,kind="landmark",label="Pouso da Vigia",scale=1.45,rotation=13)
    place("mirante","banner",2092,-767,kind="landmark",label="Mirante da Coroa",scale=1.2)
    for i,(x,z,radius,height,lean) in enumerate([
        (1994,-829,1.68,8.0,-.41),(1999,-837,1.12,5.4,.38),(1988,-840,1.06,4.3,-.46),
        (1980,-835,1.05,3.2,.55),(1981,-822,1.12,4.7,.50),(1999,-817,1.03,3.9,-.47),
    ]):
        id_ = f"{ID}_pedra_{i:02d}"
        y = island_height(floor,x,z,ORIGIN)
        meshes.append(monument(id_,x,z,y,radius,height,lean,.56*i))
        boxes.append(dict(id=id_,x=x-ORIGIN,z=z,hx=radius*.91,hz=radius*.79,height=height,rot=0))

    for i,(asset,x,z,yaw) in enumerate([
        ("fence",2029,-699,22),("fence",2031,-705,79),("bench",2030,-701,12),("barrel",2027,-701,18),
        ("crate",2030,-704,35),("bonfire",2031,-699,0),("bench",1987,-832,16),("banner",1991,-817,-12),
        ("barrel",2050,-784,14),("crate",2051,-785,23),("fence",2057,-791,110),
    ]):
        place(f"apoio_{i:02d}",asset,x,z,rotation=yaw)

    npc = place("alda","npc_rogue",1987,-825,kind="npc",label="Alda do Marco",solid=(.33,.33,1.75))
    npcs.append(dict(id=npc,name="Alda do Marco",role="Guardiã do cume",x=1987,z=-825,asset="npc_rogue",
                     color="#e5c9a0",bio="Registra quem cruza a crista da ilha e cuida das inscrições.",
                     region=ID,dialog="Os veios ficam na encosta leste. Os guardiões despertam quando alguém invade o círculo de pedras."))
    for other in npcs:
        if other["id"]=="escarpa_vento_bento":
            other["dialog"] = "A trilha sul contorna a torre e segue pelos estandartes até o Marco do Cume."

    for i,(x,z) in enumerate([(2026,-804),(2043,-795),(2052,-783),(2065,-789),(2077,-771)]):
        id_ = place(f"veio_{i:02d}","crown_vein",x,z,kind="resource",label="Veio da Coroa",rotation=i*53,
                    solid=(.64,.61,.82))
        resources.append(dict(id=id_,name="Veio da Coroa",item="crown_ore",tool="pickaxe",x=x,z=z,
                              tier=2,capacity=3,interval_ms=8300,respawn_ms=240000))
    for i,(x,z) in enumerate([(1956,-877),(1973,-867),(1980,-853),(2007,-842),
                              (2038,-792),(2057,-782),(2071,-778),(2010,-809)]):
        id_ = place(f"guardiao_{i:02d}","crown_guardian",x,z,kind="creature",label="Guardião do Marco",rotation=i*45)
        placements[-1]["level"] = 50
        creatures.append(dict(id=id_,name="Guardião do Marco",species="crown_guardian",level=50,x=x,z=z))

    rng = random.Random(904)
    trail_points = [p for route in ROUTES for p in winding_trail(route)]
    for i in range(230):
        x = rng.uniform(1906,2111)
        north,south = BANKS(x)
        z = rng.uniform(north+2,south-2)
        if math.dist((x,z),SUMMIT)<16 or any(math.dist((x,z),p)<3.4 for p in trail_points):
            continue
        if any(math.hypot(x-p["x"]-ORIGIN,z-p["z"])<4.2 for p in placements):
            continue
        rocky = (z-north<19 or south-z<18)
        asset = rng.choice(["rock","boulder","cliff_rock"]) if rocky else rng.choice(
            ["rock","boulder","grass","grass","pine","fern"])
        source = {"pine":"forest","fern":"forest","boulder":"rust","cliff_rock":"rust"}.get(asset,"")
        place(f"campo_{i:03d}",asset,x,z,source=source,scale=round(rng.uniform(.64,1.95 if rocky else 1.52),2),
              rotation=round(rng.uniform(0,360),2))

    save(CLIENT,ID,dict(meshes=meshes,placements=placements))
    escarpa_land = Polygon([(x+1660-ORIGIN,z) for x,z in escarpa_floor["coastal_outline"]])
    costa_floor = read(CLIENT,"costa_cortante")["meshes"][0]
    costa_land = Polygon([(x+1650-ORIGIN,z) for x,z in costa_floor["coastal_outline"]])
    new_land = Polygon(outline)
    combined = new_land.union(escarpa_land,grid_size=.001)
    assert combined.geom_type=="Polygon" and combined.is_valid
    boundary = [[round(x,3),round(z,3)] for x,z in combined.exterior.coords[:-1]]
    mirror(ID+"_collision",dict(version=1,spawn=[DIVIDE+2-ORIGIN,-895],bounds=[0,253,-925],max_z=-660,
                                radius=.34,boundary=boundary,boxes=boxes))
    prior = read(CLIENT,"escarpa_vento_collision")
    extended = escarpa_land.union(costa_land,grid_size=.001).union(
        new_land.intersection(box(0,-926,DIVIDE+2-ORIGIN,-660)),grid_size=.001)
    assert extended.geom_type=="Polygon" and extended.is_valid
    prior["boundary"] = [[round(x+ORIGIN-1660,3),round(z,3)] for x,z in extended.exterior.coords[:-1]]
    mirror("escarpa_vento_collision",prior)
    regions = read(CLIENT,"regions")
    districts = [d for d in regions["districts"] if d["id"]!=ID]
    index = next(i for i,d in enumerate(districts) if d["id"]=="escarpa_vento")
    districts[index]["bounds"][1] = DIVIDE
    districts.insert(index+1,dict(id=ID,origin=[ORIGIN,0],bounds=[DIVIDE,2133,-925,-660],
                                 title="Coroa da Ilha · 50",pvp=True,island_part=True))
    regions["districts"] = districts
    mirror("regions",regions)
    mirror("npcs",npcs)
    mirror("resources",resources)
    save(SERVER,"mobs",creatures)


if __name__=="__main__":
    build()
