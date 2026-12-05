"""Author the western peninsula of the Farol da Vigília."""
import math
import random

from scipy.interpolate import PchipInterpolator
from shapely.geometry import Polygon

from build_archipelago import mesh
from build_recanto import CLIENT, SERVER, mirror, read, save, trail

ID = "ancoradouro_nevoa"
ORIGIN = 1680
FRONTIER = 1907
SEA = -.58
SECTIONS = [
    (1681, -492, -491), (1694, -520, -472), (1717, -539, -456),
    (1743, -562, -426), (1777, -568, -398), (1809, -553, -397),
    (1838, -557, -411), (1867, -543, -436), (1891, -527, -454),
    (1912, -511, -465), (1936, -500, -466),
]
BANKS = PchipInterpolator([p[0] for p in SECTIONS], [p[1:] for p in SECTIONS])
PROFILE = [-.11, -.04, 0, .027, .055, .09, .14, .20, .28, .38, .50, .62, .72,
           .80, .86, .91, .945, .973, 1, 1.04, 1.11]


def smooth(lo, hi, value):
    t = max(0, min(1, (value-lo)/(hi-lo)))
    return t*t*(3-2*t)


def elevation(x, z, north, south):
    edge = min(z-north, south-z, (x-SECTIONS[0][0])*.72)
    if edge < 0:
        return SEA + edge*.29
    dunes = (2.7 + .86*math.sin((x-1710)*.036)*math.cos((z+460)*.045)
             + 3.6*math.exp(-((x-1758)/39)**2-((z+531)/24)**2))
    return SEA + dunes*smooth(0, 23, edge)


def island_height(floor, x, z, origin=1840):
    height = -math.inf
    for face in floor["faces"]:
        a, b, c = (floor["vertices"][i] for i in face)
        ax, bx, cx = a[0]+origin, b[0]+origin, c[0]+origin
        abx, abz, acx, acz = bx-ax, b[2]-a[2], cx-ax, c[2]-a[2]
        den = abx*acz-abz*acx
        if abs(den) < 1e-6:
            continue
        u = ((x-ax)*acz-(z-a[2])*acx)/den
        v = (abx*(z-a[2])-abz*(x-ax))/den
        if u >= -1e-5 and v >= -1e-5 and u+v <= 1.00001:
            height = max(height, a[1]+u*(b[1]-a[1])+v*(c[1]-a[1]))
    return height


def floor_mesh(old_floor):
    steps = math.ceil((SECTIONS[-1][0]-SECTIONS[0][0])/3.5)
    stations = [SECTIONS[0][0]+i*(SECTIONS[-1][0]-SECTIONS[0][0])/steps for i in range(steps+1)]
    vertices, faces, north_edge, south_edge = [], [], [], []
    for x in stations:
        north, south = BANKS(x)
        north_edge.append([round(x-ORIGIN, 3), round(float(north), 3)])
        south_edge.append([round(x-ORIGIN, 3), round(float(south), 3)])
        for cross in PROFILE:
            z = float(north+(south-north)*cross)
            h = elevation(x,z,north,south)
            if x > 1908:
                old = island_height(old_floor,x,z)
                if math.isfinite(old):
                    mix = smooth(1908,1936,x)
                    h = (1-mix)*h+mix*(old-.035)
            vertices.append([round(x-ORIGIN, 3), round(float(h), 3), round(z, 3)])
    n = len(PROFILE)
    for row in range(steps):
        for col in range(n-1):
            a = row*n+col
            b = a+n
            faces.extend([[a,b,b+1],[a,b+1,a+1]])
    outline = north_edge+south_edge[::-1]
    return mesh(ID+"_floor",vertices,faces,"#7c8464",authored_relief=True,coastal_outline=outline), outline


def winding_trail(points):
    distances = [0.0]
    for a, b in zip(points, points[1:]):
        distances.append(distances[-1]+math.dist(a,b))
    line = PchipInterpolator(distances,points)
    count = math.ceil(distances[-1]/2.8)
    return [tuple(line(i*distances[-1]/count)) for i in range(count+1)]


def raft(name, x, z, degrees, length):
    angle = math.radians(degrees)
    tangent = (math.cos(angle),math.sin(angle))
    normal = (-tangent[1],tangent[0])
    vertices, faces = [], []
    # Parallel weathered beams with broken ends, crossed by the bindings.
    beams = [(-.08, v*.45, length*(.92+.13*math.cos(v*1.9)), .39) for v in range(-3,4)]
    beams += [(-length*.24,0,.38,3.2),(length*.25,0,.36,3.05)]
    for i,(along,across,sx,sz) in enumerate(beams):
        offset = len(vertices)
        for h in (-.045,.13 if i<7 else .23):
            for da,dz in [(-sx/2,-sz/2),(sx/2,-sz/2),(sx/2,sz/2),(-sx/2,sz/2)]:
                wx = x+(along+da)*tangent[0]+(across+dz)*normal[0]
                wz = z+(along+da)*tangent[1]+(across+dz)*normal[1]
                north,south = BANKS(wx)
                y = elevation(wx,wz,north,south)+h
                vertices.append([round(wx-ORIGIN,3),round(float(y),3),round(wz,3)])
        for face in [(4,5,6),(4,6,7),(0,1,5),(0,5,4),(1,2,6),(1,6,5),
                     (2,3,7),(2,7,6),(3,0,4),(3,4,7)]:
            faces.append([offset+v for v in face])
    return mesh(name, vertices, faces, "#8b694d")


def build():
    city = read(CLIENT,"farol_vigilia")
    old_floor = next(m for m in city["meshes"] if m["id"]=="farol_vigilia_floor")
    floor, outline = floor_mesh(old_floor)
    meshes = [floor]
    routes = [
        [(1943,-473),(1926,-478),(1907,-485),(1882,-482),(1851,-480),(1818,-483),(1796,-478),(1761,-465),(1725,-469)],
        [(1851,-480),(1823,-501),(1797,-526),(1764,-527),(1738,-507)],
        [(1818,-483),(1816,-455),(1809,-428),(1780,-428)],
    ]
    for i, points in enumerate(routes):
        meshes.append(trail(f"{ID}_trail_{i}",winding_trail(points),2.1 if i==0 else 1.25,"#9d8e6c",.065,ORIGIN))

    placements, boxes = [], []
    npcs = [n for n in read(CLIENT,"npcs") if n.get("region")!=ID]
    for existing in npcs:
        if existing["id"]=="farol_cartografa":
            existing["dialog"] = ("A estrada oeste, junto ao arco e aos estandartes, leva ao Ancoradouro da Névoa. "
                                  "A divisa abre o PvP. Tadeu do Resgate conhece as balsas ao sul.")

    resources = [r for r in read(CLIENT,"resources") if not r["id"].startswith(ID+"_")]
    mobs = [m for m in read(SERVER,"mobs") if not m["id"].startswith(ID+"_")]

    def place(name,asset,x,z,*,kind="decor",label="",scale=1,rotation=0,source="",solid=None):
        id_ = f"{ID}_{name}"
        placements.append(dict(id=id_,asset=asset,x=x-ORIGIN,z=z,y=0,scale=scale,
                               rotation=rotation,kind=kind,label=label,asset_source=source))
        if solid:
            hx,hz,height=solid
            boxes.append(dict(id=id_,x=x-ORIGIN,z=z,hx=hx,hz=hz,height=height,rot=rotation))
        return id_

    place("divisa","arch",1906,-485,kind="landmark",label="Ancoradouro da Névoa · PvP ativo",rotation=90,scale=1.35)
    place("galpao","gazebo",1849,-472,kind="landmark",label="Abrigo do Resgate",scale=1.65)
    place("balsas","boat",1783,-420,kind="landmark",label="Balsas Encalhadas",scale=2.2,rotation=118,solid=(2.3,3.8,1.5))
    place("balsa_partida","boat",1773,-413,scale=1.45,rotation=-55,solid=(1.6,2.5,1.4))
    place("balsa_norte","boat",1750,-527,scale=1.3,rotation=31,solid=(1.5,2.2,1.3))
    place("vigia","gazebo",1736,-498,kind="landmark",label="Vigia dos Destroços",scale=1.3)
    for i,(asset,x,z,rotation) in enumerate([
        ("fence",1843,-471,5),("fence",1855,-471,0),("barrel",1846,-469,17),
        ("crate",1852,-470,21),("cart",1841,-474,88),("bench",1847,-473,15),
        ("bonfire",1858,-474,0),("barrel",1779,-426,34),("crate",1776,-423,21),
        ("crate",1752,-522,11),("banner",1903,-489,96),("banner",1903,-481,85),
    ]):
        place(f"abrigo_{i:02d}",asset,x,z,rotation=rotation)

    # An open raised landing of old planks, beside the grounded hulls.
    x,z=1791,-425
    north,south=BANKS(x)
    y=round(elevation(x,z,north,south)+.14,3)
    deck=[[x-ORIGIN-2.0,y,z-1.35],[x-ORIGIN+2.0,y,z-1.35],
          [x-ORIGIN+2.0,y,z+1.35],[x-ORIGIN-2.0,y,z+1.35]]
    meshes.append(mesh(ID+"_deck_0",deck,[[0,1,2],[0,2,3]],"#806447",stream=True))
    meshes.append(raft(ID+"_deck_balsa_leste",1788,-426,31,6.0))
    meshes.append(raft(ID+"_deck_balsa_oeste",1776,-435,-24,5.4))

    npc=place("resgatador","npc_rogue",1853,-475,kind="npc",label="Tadeu do Resgate",solid=(.33,.33,1.75))
    npcs.append(dict(id=npc,name="Tadeu do Resgate",role="Resgatador de carga",x=1853,z=-475,asset="npc_rogue",
                     color="#e7c895",bio="Recupera a carga que a maré devolve.",region=ID,
                     dialog="A estrada é vigiada. Nas balsas ao sul há madeira boa para escorar o abrigo."))

    for i,(x,z) in enumerate([(1796,-433),(1788,-421),(1774,-425),(1808,-431),
                              (1744,-526),(1760,-532),(1745,-480),(1736,-477)]):
        id_=place(f"madeira_{i:02d}","pine_log",x,z,kind="resource",label="Madeira de naufrágio",
                  source="gather",scale=1.6,rotation=i*31,solid=(.75,.45,.7))
        resources.append(dict(id=id_,name="Madeira de naufrágio",item="pine_log",tool="axe",x=x,z=z,
                              tier=1,capacity=4,interval_ms=6500,respawn_ms=165000))

    for species,label,level,positions in [
        ("rust_raider","Saqueador da Névoa",46,[(1802,-510),(1789,-536),(1765,-542),(1755,-509),(1730,-494)]),
        ("rock_crab","Caranguejo dos Destroços",45,[(1812,-434),(1799,-443),(1789,-415),(1769,-434),(1735,-472)]),
    ]:
        for i,(x,z) in enumerate(positions):
            id_=place(f"{species}_{i:02d}",species,x,z,kind="creature",label=label,source="rust",rotation=i*37)
            placements[-1]["level"]=level
            mobs.append(dict(id=id_,name=label,species=species,level=level,x=x,z=z))

    rng=random.Random(901)
    for i in range(220):
        x=rng.uniform(1696,1899)
        north,south=BANKS(x)
        if south-north < 17:
            continue
        z=rng.uniform(north+5,south-5)
        if any(math.hypot(x-p["x"]-ORIGIN,z-p["z"]) < 4 for p in placements):
            continue
        asset=rng.choice(["pine","rock","grass","bush","fern","boulder"])
        if asset not in ("grass","fern") and abs(z+483)<8:
            continue
        source={"pine":"forest","fern":"forest","boulder":"rust"}.get(asset,"")
        place(f"marsh_{i:03d}",asset,round(x,2),round(z,2),source=source,scale=round(rng.uniform(.75,1.6),2),
              rotation=round(rng.uniform(0,360),2))

    save(CLIENT,ID,dict(meshes=meshes,placements=placements))
    city_boundary = read(CLIENT,"farol_vigilia_collision")["boundary"]
    with_city = Polygon(outline).union(Polygon([(x+1840-ORIGIN,z) for x,z in city_boundary]))
    boundary = [[round(x,3),round(z,3)] for x,z in with_city.exterior.coords[:-1]]
    mirror(ID+"_collision",dict(version=1,spawn=[FRONTIER-ORIGIN-4,-485],bounds=[0,256,-575],max_z=-380,
                               radius=.34,boundary=boundary,boxes=boxes))
    regions=read(CLIENT,"regions")
    districts=[d for d in regions["districts"] if d["id"]!=ID]
    farol=next(i for i,d in enumerate(districts) if d["id"]=="farol_vigilia")
    districts[farol]["bounds"][0] = FRONTIER
    districts.insert(farol,dict(id=ID,origin=[ORIGIN,0],bounds=[ORIGIN,FRONTIER,-575,-380],
                                title="Ancoradouro da Névoa · 45–46",pvp=True,island_part=True))
    regions["districts"]=districts
    mirror("regions",regions)
    mirror("npcs",npcs)
    mirror("resources",resources)
    save(SERVER,"mobs",mobs)


if __name__=="__main__":
    build()
