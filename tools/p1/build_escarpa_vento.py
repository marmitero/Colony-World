"""Sculpt the windward ridge and its continuous trail from Costa Cortante."""
import math
import random

from scipy.interpolate import PchipInterpolator
from shapely.geometry import Polygon, box

from build_ancoradouro import island_height, smooth, winding_trail
from build_archipelago import mesh
from build_recanto import CLIENT, SERVER, mirror, read, save, trail

ID = "escarpa_vento"
ORIGIN = 1660
DIVIDE = -750
SEA = -.58
SECTIONS = [
    (-925, 1842, 1844), (-916, 1813, 1880), (-897, 1790, 1919),
    (-878, 1768, 1907), (-855, 1735, 1883), (-832, 1747, 1863),
    (-811, 1719, 1830), (-789, 1708, 1818), (-770, 1725, 1788),
    (-750, 1730, 1774), (-737, 1738, 1771),
]
BANKS = PchipInterpolator([p[0] for p in SECTIONS], [p[1:] for p in SECTIONS])
CROSS = [-.05, -.021, 0, .018, .04, .068, .10, .14, .18, .23, .29,
         .36, .44, .52, .60, .67, .74, .80, .85, .90, .94, .97, 1, 1.038]
ROUTES = [
    [(1757,-723),(1757,-738),(1752,-751),(1757,-768),(1762,-783),
     (1747,-801),(1764,-818),(1776,-836),(1768,-850),(1793,-861),
     (1802,-878),(1828,-884),(1849,-883),(1862,-883)],
    [(1753,-789),(1776,-797),(1785,-808),(1800,-801)],
    [(1795,-866),(1821,-858),(1844,-859),(1860,-867),(1881,-886),(1900,-895)],
    [(1802,-878),(1809,-900),(1825,-907),(1848,-903)],
]


def floor_mesh(old_floor):
    knots = sorted({p[0] for p in SECTIONS} | {DIVIDE})
    zs = [knots[0]]
    for a, b in zip(knots, knots[1:]):
        count = math.ceil((b-a)/2.65)
        zs.extend(a+(b-a)*i/count for i in range(1,count+1))
    vertices, faces, west_edge, east_edge = [], [], [], []
    for z in zs:
        west,east = BANKS(z)
        west_edge.append([round(float(west)-ORIGIN,3),round(z,3)])
        east_edge.append([round(float(east)-ORIGIN,3),round(z,3)])
        inland = 1-smooth(-866,-749,z)
        for cross in CROSS:
            x = float(west+(east-west)*cross)
            edge = min(x-west,east-x,z-zs[0])
            height = SEA + edge*.32
            if edge >= 0:
                crest = 19.9+3.5*math.cos((z+868)*.095)+1.5*math.cos((x-1810)*.12)
                shoulder = 5.0*math.exp(-((x-1775)/26)**2-((z+844)/29)**2)
                rise = 1.9+inland*(crest+shoulder)
                height = SEA+rise*smooth(0,13,x-west)*smooth(0,31,east-x)*smooth(0,17,z-zs[0])
            if z > -770:
                old = island_height(old_floor,x,z,1650)
                if math.isfinite(old):
                    blend = smooth(-770,-748,z)
                    height = (1-blend)*height+blend*(old-.035)
            # Keep the old headland's tip from forming a steep dip at the join.
            saddle = smooth(-799,-774,z)*(1-smooth(-747,-738,z))
            bank = smooth(0,10,x-west)*smooth(0,14,east-x)
            support = SEA+7.6*bank
            height = max(height, height+saddle*(support-height))
            vertices.append([round(x-ORIGIN,3),round(float(height),3),round(z,3)])
    size = len(CROSS)
    for row in range(len(zs)-1):
        for col in range(size-1):
            a=row*size+col
            b=a+size
            faces.extend([[a,a+1,b+1],[a,b+1,b]])
    outline = west_edge+east_edge[::-1]
    return mesh(ID+"_floor",vertices,faces,"#7d835b",authored_relief=True,coastal_outline=outline,exposed_rock=True),outline


def tower_segments(cx, cz, floor):
    # The west approach passes through the missing section of the ring.
    blocks = []
    for i,top in enumerate([5.4, 6.6, 7.0, 6.2, 4.3, 2.8, 0, 0, 2.4, 3.8, 5.3, 5.8]):
        if not top:
            continue
        angle = 2*math.pi*i/12
        x,z = cx+6.4*math.cos(angle),cz+6.4*math.sin(angle)
        yaw = -angle
        hx,hz = .81,1.92
        vertices,faces = [],[]
        for level, inset in ((0,0),(.34,0),(.37,.16),(1,.23)):
            for corner,(dx,dz) in enumerate([(-hx,-hz),(hx,-hz),(hx,hz),(-hx,hz)]):
                dx *= 1-inset
                dz *= 1-inset*.45
                wx,wz = x+dx*math.cos(angle)-dz*math.sin(angle),z+dx*math.sin(angle)+dz*math.cos(angle)
                base = island_height(floor,wx,wz,ORIGIN)
                y = base-.15+top*level + (0.0 if level<1 else .48*math.sin(i*1.4+corner*2.1))
                vertices.append([round(wx-ORIGIN,3),round(y,3),round(wz,3)])
        for course in range(3):
            for corner in range(4):
                a=course*4+corner
                b=course*4+(corner+1)%4
                faces.extend([[a,b,b+4],[a,b+4,a+4]])
        faces.extend([[12,13,14],[12,14,15]])
        id_=f"{ID}_muralha_{i:02d}"
        blocks.append((mesh(id_,vertices,faces,"#8f8b7d" if i%2 else "#817d70",stream=True,cast_shadow=True,masonry=True),
                       dict(id=id_,x=round(x-ORIGIN,3),z=round(z,3),hx=hx,hz=hz,height=round(top,1),rot=math.degrees(yaw))))
    return blocks


def build():
    costa = read(CLIENT,"costa_cortante")
    old_floor = next(m for m in costa["meshes"] if m["id"]=="costa_cortante_floor")
    floor,outline = floor_mesh(old_floor)
    meshes = [floor]
    for i,points in enumerate(ROUTES):
        meshes.append(trail(f"{ID}_trail_{i}",winding_trail(points),1.6 if i==0 else 1.15,"#a99a7c",.07,ORIGIN))
    npcs = [n for n in read(CLIENT,"npcs") if n.get("region")!=ID]
    resources = [r for r in read(CLIENT,"resources") if not r["id"].startswith(ID+"_")]
    mobs = [m for m in read(SERVER,"mobs") if not m["id"].startswith(ID+"_")]
    placements,boxes = [],[]

    def place(name,asset,x,z,*,kind="decor",label="",scale=1,rotation=0,source="",solid=None):
        id_=f"{ID}_{name}"
        placements.append(dict(id=id_,asset=asset,x=round(x-ORIGIN,3),z=round(z,3),y=0,scale=scale,
                               rotation=rotation,kind=kind,label=label,asset_source=source))
        if solid:
            hx,hz,height = solid
            boxes.append(dict(id=id_,x=round(x-ORIGIN,3),z=round(z,3),hx=hx,hz=hz,height=height,rot=rotation))
        return id_

    place("divisa","banner",1748,-751,kind="landmark",label="Escarpa do Vento · PvP ativo",scale=1.35)
    place("sinal","banner",1756,-751,scale=1.35)
    place("abrigo","gazebo",1764,-779,kind="landmark",label="Abrigo das Cordas",scale=1.55,rotation=16)
    place("terraco","rock",1792,-810,kind="landmark",label="Terraços de Fibra",scale=1.55)
    place("crista","banner",1883,-890,kind="landmark",label="Crista Norte",scale=1.2)
    place("torre","banner",1866,-888,kind="landmark",label="Torre Caída",scale=1.3)
    for surface,collision in tower_segments(1866,-883,floor):
        meshes.append(surface)
        boxes.append(collision)
    for i,(asset,x,z,rotation) in enumerate([
        ("fence",1762,-776,9),("fence",1765,-776,85),("barrel",1766,-779,17),
        ("crate",1767,-781,21),("bench",1765,-783,18),("bonfire",1761,-784,0),
        ("fence",1791,-808,55),("fence",1798,-803,32),("barrel",1798,-806,21),
        ("crate",1863,-881,5),("barrel",1864,-880,19),("bonfire",1863,-885,0),
        ("cliff_rock",1855,-876,38),("cliff_rock",1875,-892,120),("boulder",1871,-889,120),
    ]):
        place(f"apoio_{i:02d}",asset,x,z,rotation=rotation,
              source="rust" if asset in ("cliff_rock","boulder") else "",
              solid=(.9,.85,1.7) if asset in ("cliff_rock","boulder") else None)

    people = [
        ("celina","Celina das Cordas","Montanhista",1760,-779,"O vento arrancou os marcos do caminho. Bento está no alto junto à torre."),
        ("bento","Bento da Torre","Batedor",1867,-884,"Daqui avisto as embarcações e a trilha de volta ao abrigo."),
    ]
    for key,name,role,x,z,dialog in people:
        npc = place(key,"npc_rogue",x,z,kind="npc",label=name,solid=(.33,.33,1.75))
        npcs.append(dict(id=npc,name=name,role=role,x=x,z=z,asset="npc_rogue",color="#e2c7a3",bio=role,
                         region=ID,dialog=dialog))
    for npc in npcs:
        if npc["id"]=="costa_cortante_vigia_lidia":
            npc["dialog"] = "Ao norte, siga os estandartes até o Abrigo das Cordas. Celina conhece a subida para a Torre Caída."

    for i,(x,z) in enumerate([(1775,-792),(1780,-801),(1783,-812),(1787,-800),(1800,-797),
                              (1804,-804),(1795,-813),(1801,-816),(1817,-863)]):
        id_ = place(f"fibra_{i:02d}","wheat",x,z,kind="resource",label="Fibra de escarpa",
                    scale=1.22,rotation=35*i)
        resources.append(dict(id=id_,name="Fibra de escarpa",item="meadow_fiber",tool="hand",x=x,z=z,
                              tier=1,capacity=4,interval_ms=6400,respawn_ms=165000))

    for species,label,level,positions in [
        ("ridge_harpy","Harpia das Rajadas",50,[(1797,-855),(1817,-870),(1827,-894),(1840,-900),(1882,-893),(1885,-879)]),
        ("ridge_cat","Felino da Escarpa",49,[(1748,-795),(1738,-810),(1770,-819),(1767,-840),(1782,-851),(1841,-865)]),
    ]:
        for i,(x,z) in enumerate(positions):
            id_=place(f"{species}_{i:02d}",species,x,z,kind="creature",label=label,rotation=i*47)
            placements[-1]["level"] = level
            mobs.append(dict(id=id_,name=label,species=species,level=level,x=x,z=z))

    rng = random.Random(903)
    route_points = [p for route in ROUTES for p in winding_trail(route)]
    for i in range(260):
        z = rng.uniform(-913,-764)
        west,east = BANKS(z)
        x = rng.uniform(west+2,east-2)
        if math.dist((x,z),(1866,-883))<13 or any(math.dist((x,z),p)<3.3 for p in route_points):
            continue
        if any(math.hypot(x-p["x"]-ORIGIN,z-p["z"])<3.7 for p in placements):
            continue
        cliff = (x-west<21 or east-x<17)
        asset = rng.choice(["cliff_rock","rock","boulder"]) if cliff else rng.choice(
            ["pine","rock","grass","fern","grass","boulder"])
        source = {"pine":"forest","fern":"forest","cliff_rock":"rust","boulder":"rust"}.get(asset,"")
        place(f"mato_{i:03d}",asset,x,z,source=source,
              scale=round(rng.uniform(.6,2.15 if cliff else 1.5),2),rotation=round(rng.uniform(0,360),2))

    save(CLIENT,ID,dict(meshes=meshes,placements=placements))
    def poly(points, origin):
        return Polygon([(x+origin-ORIGIN,z) for x,z in points])

    new_land=Polygon(outline)
    costa_land=poly(old_floor["coastal_outline"],1650)
    full=new_land.union(costa_land,grid_size=.001)
    assert full.geom_type=="Polygon" and full.is_valid
    boundary=[[round(x,3),round(z,3)] for x,z in full.exterior.coords[:-1]]
    mirror(ID+"_collision",dict(version=1,spawn=[1752-ORIGIN,-753],bounds=[0,273,-925],max_z=DIVIDE,
                                 radius=.34,boundary=boundary,boxes=boxes))
    previous=read(CLIENT,"costa_cortante_collision")
    landing=read(CLIENT,"ancoradouro_nevoa_collision")
    old_land=costa_land.union(poly(landing["boundary"],1680),grid_size=.001)
    south=old_land.union(new_land.intersection(box(0,DIVIDE-2,273,-730)),grid_size=.001)
    assert south.geom_type=="Polygon" and south.is_valid
    previous["boundary"]=[[round(x+ORIGIN-1650,3),round(z,3)] for x,z in south.exterior.coords[:-1]]
    mirror("costa_cortante_collision",previous)
    regions=read(CLIENT,"regions")
    districts=[d for d in regions["districts"] if d["id"]!=ID]
    index=next(i for i,d in enumerate(districts) if d["id"]=="costa_cortante")
    districts[index]["bounds"][2]=DIVIDE
    districts.insert(index+1,dict(id=ID,origin=[ORIGIN,0],bounds=[ORIGIN,1933,-925,DIVIDE],
                                 title="Escarpa do Vento · 49–50",pvp=True,island_part=True))
    regions["districts"]=districts
    mirror("regions",regions)
    mirror("npcs",npcs)
    mirror("resources",resources)
    save(SERVER,"mobs",mobs)


if __name__=="__main__":
    build()
