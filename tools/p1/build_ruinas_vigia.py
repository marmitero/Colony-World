"""Join the northern gate of C5 to Coroa da Ilha through I05."""
import math
import random

from scipy.interpolate import PchipInterpolator
from shapely.geometry import Polygon, box

from build_ancoradouro import island_height, smooth
from build_archipelago import mesh
from build_coroa_ilha import fitted_trail
from build_recanto import CLIENT, SERVER, mirror, read, save

ID = "ruinas_vigia"
ORIGIN = 1935
GATE = -593
PASS = -660
SEA = -.58
SECTIONS = [
    (-707,2011,2049),(-689,2012,2054),(-675,2001,2052),(-660,1984,2055),
    (-650,1964,2051),(-637,1949,2052),(-624,1955,2070),(-609,1952,2076),
    (-592,1963,2053),(-578,1975,2037),(-555,1980,2015),
]
BANKS = PchipInterpolator([p[0] for p in SECTIONS], [p[1:] for p in SECTIONS])
CROSS = [-.04,0,.023,.054,.09,.14,.196,.25,.31,.37,.43,.50,.57,.63,.69,
         .75,.805,.854,.902,.94,.972,1,1.045]
ROUTES = [
    [(1973,-507),(1984,-518),(1991,-533),(1997,-553),(2000,-574),(2001,-594),
     (2000,-608),(2003,-618),(2005,-628),(2005,-637),(2010,-644),(2017,-652),
     (2021,-665),(2026,-676),(2025,-689),(2024,-700)],
    [(2001,-613),(1988,-620),(1979,-637),(1981,-648),(1994,-653),(2013,-649)],
    [(2005,-637),(2018,-637),(2028,-628),(2035,-625)],
]


def floor_mesh(coroa,city):
    knots = sorted({point[0] for point in SECTIONS} | {GATE,PASS})
    zs = [knots[0]]
    for a,b in zip(knots,knots[1:]):
        steps = math.ceil((b-a)/2.45)
        zs.extend(a+(b-a)*i/steps for i in range(1,steps+1))
    vertices,faces,west_edge,east_edge = [],[],[],[]
    for z in zs:
        west,east = BANKS(z)
        west_edge.append([round(float(west)-ORIGIN,3),round(z,3)])
        east_edge.append([round(float(east)-ORIGIN,3),round(z,3)])
        for cross in CROSS:
            x = float(west+(east-west)*cross)
            edge = min(x-west,east-x)
            height = SEA+edge*.33
            if edge >= 0:
                rise = 1.95+10.3*(1-smooth(-638,-560,z))+1.1*math.sin(x*.113+z*.087)
                court = 1-smooth(11,28,math.dist((x,z),(2006,-635)))
                height = SEA+(rise+(12.2-rise)*court)*smooth(0,15,x-west)*smooth(0,21,east-x)
            if z < -672:
                old = island_height(coroa,x,z,1880)
                if math.isfinite(old):
                    mix = 1-smooth(-703,-674,z)
                    height = height+(old-.05-height)*mix
            if z > -580:
                old = island_height(city,x,z,1840)
                if math.isfinite(old):
                    blend = smooth(-580,-556,z)
                    height = height+(old-.05-height)*blend
            vertices.append([round(x-ORIGIN,3),round(float(height),3),round(z,3)])
    size = len(CROSS)
    for row in range(len(zs)-1):
        for col in range(size-1):
            a = row*size+col
            b = a+size
            faces.extend([[a,a+1,b+1],[a,b+1,b]])
    outline = west_edge+east_edge[::-1]
    return mesh(ID+"_floor",vertices,faces,"#7c825f",authored_relief=True,coastal_outline=outline,exposed_rock=True),outline


def stone_piece(name,x,z,sx,sz,base,top,angle=0):
    # Uneven courses and a tapered broken crown give each wall its silhouette.
    rng = random.Random(name)
    vertices,faces = [],[]
    corners = [(-1,-1),(1,-1),(1,1),(-1,1)]
    breaks = [rng.uniform(-.25,.34) for _ in corners]
    for layer,inset in [(0,1),(.36,1),(.44,.89),(1,.82)]:
        for i,(a,b) in enumerate(corners):
            dx,dz = a*sx*.5*inset,b*sz*.5
            wx = x+dx*math.cos(angle)-dz*math.sin(angle)
            wz = z+dx*math.sin(angle)+dz*math.cos(angle)
            y = base+(top-base)*layer+(breaks[i] if layer==1 else 0)
            vertices.append([round(wx-ORIGIN,3),round(y,3),round(wz,3)])
    for layer in range(3):
        for i in range(4):
            a,b = layer*4+i,layer*4+(i+1)%4
            faces.extend([[a,b,b+4],[a,b+4,a+4]])
    faces.extend([[12,13,14],[12,14,15]])
    return mesh(name,vertices,faces,"#888475",masonry=True,cast_shadow=True,stream=True)


def build():
    city = read(CLIENT,"farol_vigilia")
    city_floor = next(m for m in city["meshes"] if m["id"]=="farol_vigilia_floor")
    coroa_floor = read(CLIENT,"coroa_ilha")["meshes"][0]
    floor,outline = floor_mesh(coroa_floor,city_floor)
    floors = [(floor,ORIGIN),(coroa_floor,1880),(city_floor,1840)]
    meshes = [floor,fitted_trail(floors,ROUTES,ORIGIN,ID+"_trail","#aa9981")]
    npcs = [n for n in read(CLIENT,"npcs") if n.get("region")!=ID]
    resources = [r for r in read(CLIENT,"resources") if not r["id"].startswith(ID+"_")]
    mobs = [m for m in read(SERVER,"mobs") if not m["id"].startswith(ID+"_")]
    placements,boxes = [],[]

    def place(name,asset,x,z,*,kind="decor",label="",scale=1,rotation=0,source="",solid=None):
        id_ = f"{ID}_{name}"
        placements.append(dict(id=id_,asset=asset,x=round(x-ORIGIN,3),z=round(z,3),y=0,
                               scale=scale,rotation=rotation,kind=kind,label=label,asset_source=source))
        if solid:
            hx,hz,height = solid
            boxes.append(dict(id=id_,x=round(x-ORIGIN,3),z=round(z,3),hx=hx,hz=hz,height=height,rot=rotation))
        return id_

    def wall(name,x,z,sx,sz,height,angle=0):
        y = island_height(floor,x,z,ORIGIN)
        id_ = f"{ID}_{name}"
        meshes.append(stone_piece(id_,x,z,sx,sz,y-.85,y+height,angle))
        boxes.append(dict(id=id_,x=x-ORIGIN,z=z,hx=sx*.5,hz=sz*.5,height=height,rot=-math.degrees(angle)))

    place("limite","banner",1997,-593.8,kind="landmark",label="Ruínas da Vigia · PvP ativo",scale=1.33)
    place("limite_leste","banner",2005,-593.8,scale=1.33)
    place("pouso","gazebo",1995,-609,kind="landmark",label="Abrigo dos Anais",scale=1.27)
    place("patio","watch_bell",2000,-633,kind="landmark",label="Pátio do Sino Partido",scale=1.13,rotation=14,solid=(1.14,1.02,1.63))
    place("galeria","banner",2033,-629,kind="landmark",label="Galeria das Inscrições",scale=1.17)
    place("passo","banner",2018,-658.3,kind="landmark",label="Subida ao Pouso da Vigia",scale=1.29)
    # Two southern gate piers with a lintel, and partial walls with two exits.
    for name,x,z,sx,sz,h,angle in [
        ("portao_oeste",2001,-625,2.2,2.2,4.8,0),("portao_leste",2009,-625,2.2,2.2,4.65,0),
        ("muralha_sudoeste",1995,-625,8,1.8,2.45,0),("muralha_oeste",1991,-634,1.7,14,4.1,-.07),
        ("torre_caida",1993,-643,4.5,4.0,5.9,.13),("muralha_norte",2001,-645,9.5,1.7,3.1,-.06),
        ("muralha_nordeste",2019,-645,7.5,1.7,2.6,.08),("muralha_leste",2021,-641,1.8,6.4,2.65,0),
        ("torre_leste",2018,-628,4.2,4.5,5.5,0),("galeria_pilar",2033,-630,2.1,2.05,3.2,.13),
        ("galeria_lateral",2033,-635,1.83,6,2.2,.05),("bloco_caido",1999,-640,2.4,1.45,1.16,.25),
    ]:
        wall(name,x,z,sx,sz,h,angle)
    y = max(island_height(floor,x,-625,ORIGIN) for x in (2001,2009))
    lintel = stone_piece(ID+"_lintel",2005,-625,9.2,1.9,y+3.45,y+4.62)
    lintel["visual_only"] = True
    meshes.append(lintel)

    for i,(asset,x,z,yaw) in enumerate([
        ("bonfire",1997,-606,0),("crate",1997,-608,14),("barrel",1994,-607,9),
        ("bench",1995,-612,50),("boulder",1989,-642,33),("rock",1998,-638,19),
        ("bench",2003,-632,92),("crate",2030,-625,30),("boulder",2036,-631,78),
        ("fence",2022,-658,6),("fence",2028,-655,24),
    ]):
        place(f"apoio_{i:02d}",asset,x,z,rotation=yaw,source="rust" if asset=="boulder" else "")

    npc = place("isadora","npc_wizard",1998,-612,kind="npc",label="Isadora dos Anais",solid=(.33,.33,1.75))
    npcs.append(dict(id=npc,name="Isadora dos Anais",role="Arqueóloga",x=1998,z=-612,asset="npc_wizard",
                     color="#e6d1a9",bio="Documenta as inscrições da fortificação que protegia o cais.",
                     region=ID,dialog="As inscrições da galeria contam como era a vigia antes da reconstrução do Farol."))
    for other in npcs:
        if other["id"]=="farol_cartografa":
            other["dialog"] = "A estrada oeste leva ao Ancoradouro. Ao norte, siga a trilha por trás do farol até a antiga vigia."

    for i,(x,z) in enumerate([(1996,-635),(1997,-650),(2003,-640),(2015,-640),(2027,-633),(2035,-627),(1983,-641)]):
        id_ = place(f"fragmento_{i:02d}","watch_fragment",x,z,kind="resource",label="Fragmentos antigos",rotation=i*43,
                    solid=(.53,.51,.60))
        resources.append(dict(id=id_,name="Fragmentos antigos",item="watch_fragment",tool="hand",x=x,z=z,
                              tier=1,capacity=3,interval_ms=7400,respawn_ms=180000))
    for species,name,level,points in [
        ("watch_sentinel","Sentinela da Vigia",46,[(1986,-618),(1990,-651),(2002,-634),(2023,-619),(2017,-647),(2031,-640)]),
        ("watch_wraith","Espectro dos Anais",47,[(1984,-635),(2008,-633),(2014,-636),(2037,-627),(2027,-647),(1979,-644)]),
    ]:
        for i,(x,z) in enumerate(points):
            id_ = place(f"{species}_{i:02d}",species,x,z,kind="creature",label=name,rotation=i*51)
            placements[-1]["level"] = level
            mobs.append(dict(id=id_,name=name,species=species,level=level,x=x,z=z))

    rng = random.Random(905)
    for i in range(145):
        z = rng.uniform(-653,-576)
        west,east = BANKS(z)
        x = rng.uniform(west+3,east-3)
        if 1989<x<2041 and -648<z<-622:
            continue
        if any(math.hypot(x-p["x"]-ORIGIN,z-p["z"])<3.9 for p in placements):
            continue
        if any(math.dist((x,z),point)<5 for route in ROUTES for point in route):
            continue
        shore = min(x-west,east-x)
        asset = rng.choice(["rock","boulder","cliff_rock"]) if shore<13 else rng.choice(["grass","fern","pine","rock"])
        source = {"boulder":"rust","cliff_rock":"rust","fern":"forest","pine":"forest"}.get(asset,"")
        place(f"mato_{i:03d}",asset,x,z,source=source,scale=round(rng.uniform(.65,1.45),2),rotation=round(rng.uniform(0,360),2))

    save(CLIENT,ID,dict(meshes=meshes,placements=placements))
    new = Polygon(outline)
    def poly(points,origin):
        return Polygon([(x+origin-ORIGIN,z) for x,z in points])

    def patch_owner(name,origin,old,extra):
        geometry = read(CLIENT,name+"_collision")
        joined = old.union(extra,grid_size=.001)
        assert joined.geom_type=="Polygon" and joined.is_valid
        geometry["boundary"] = [[round(x+ORIGIN-origin,4),round(z,4)] for x,z in joined.exterior.coords[:-1]]
        mirror(name+"_collision",geometry)

    city_outline = poly([(v[0],v[2]) for v in city_floor["vertices"][480:560]],1840)
    coroa_outline = poly(coroa_floor["coastal_outline"],1880)
    escarpa_outline = poly(read(CLIENT,"escarpa_vento")["meshes"][0]["coastal_outline"],1660)
    patch_owner("farol_vigilia",1840,city_outline,new.intersection(box(0,GATE-2,165,-548)))
    patch_owner("coroa_ilha",1880,coroa_outline.union(escarpa_outline,grid_size=.001),new.intersection(box(0,-708,165,PASS+2)))
    full = new.union(city_outline,grid_size=.001).union(coroa_outline,grid_size=.001)
    assert full.geom_type=="Polygon" and full.is_valid
    boundary = [[round(x,4),round(z,4)] for x,z in full.exterior.coords[:-1]]
    mirror(ID+"_collision",dict(version=1,spawn=[2002-ORIGIN,-608],bounds=[0,165,PASS],max_z=GATE,
                                 radius=.34,boundary=boundary,boxes=boxes))
    regions = read(CLIENT,"regions")
    districts = [d for d in regions["districts"] if d["id"]!=ID]
    index = next(i for i,d in enumerate(districts) if d["id"]=="farol_vigilia")
    districts[index]["bounds"][2]=GATE
    districts.insert(index+1,dict(id=ID,origin=[ORIGIN,0],bounds=[ORIGIN,2100,PASS,GATE],
                                 title="Ruínas da Vigia · 46–47",pvp=True,island_part=True,
                                 shore_joins={"coroa_ilha":[-708,PASS],"farol_vigilia":[GATE,-550]}))
    regions["districts"]=districts
    mirror("regions",regions)
    mirror("npcs",npcs)
    mirror("resources",resources)
    save(SERVER,"mobs",mobs)


if __name__=="__main__":
    build()
