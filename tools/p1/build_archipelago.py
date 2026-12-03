"""Build the C5 port from one shoreline shared by client, map and server."""
import math
import random

from build_recanto import CLIENT, mirror, read, save, trail

CITY = "farol_vigilia"
CX, CZ = 1970, -480
X0 = 1840
COUNT = 80
# Clockwise in the Godot X/Z plane. The south cove opens near x=1970.
def shore(a):
    width = (1+.13*math.sin(3*a+.1)+.09*math.cos(5*a)+.045*math.sin(9*a))
    return CX + 98*width*math.cos(a), CZ + 90*width*math.sin(a)

def rounded(*values):
    return [round(v, 4) for v in values]

def ring(f, height):
    vertices = []
    for index in range(COUNT):
        a = math.tau*index/COUNT
        x, z = shore(a)
        vertices.append(rounded(CX+(x-CX)*f-X0,height(a),CZ+(z-CZ)*f))
    return vertices

def bands(n):
    faces = []
    for level in range(n-1):
        for index in range(COUNT):
            a, b = level*COUNT+index, level*COUNT+(index+1)%COUNT
            faces.extend([[a,b+COUNT,b],[a,a+COUNT,b+COUNT]])
    return faces

def mesh(id_, vertices, faces, color, **kwargs):
    return dict(id=id_,vertices=vertices,faces=faces,color=color,variation=True,**kwargs)

def main():
    rings = [
        ring(.19,lambda a:4.8+.8*math.cos(a)),
        ring(.33,lambda a:3.4+1.7*math.sin(a+2)**2),
        ring(.49,lambda a:3.0+1.2*math.cos(2*a)),
        ring(.65,lambda a:1.9+.5*math.sin(3*a)),
        ring(.83,lambda a:1.25+.37*math.sin(a*5)),
        ring(.955,lambda a:.12+.10*math.sin(a*4)),
        ring(1,lambda _: -.48),
        ring(1.30,lambda _: -4.1),
    ]
    land_faces = bands(len(rings))
    land_faces.extend([[COUNT*len(rings), i,(i+1)%COUNT] for i in range(COUNT)])
    land = mesh(CITY+"_floor",[v for r in rings for v in r]+[[CX-X0,5.2,CZ]],land_faces,"#728b55",authored_relief=True)
    # A small skirt samples the same beach for depth and shore foam.
    overlay = []
    uv = []
    for f,depth in ((.985,0),(1.015,.18),(1.055,.62),(1.13,1.9),(1.225,3.3),(1.31,4.3)):
        ring_ = ring(f,lambda _: -.58)
        overlay.extend(ring_)
        for i,v in enumerate(ring_):
            uv.append(rounded(v[0],v[2],max(0,(f-1)*90),depth))
    water = mesh(CITY+"_shore",overlay,bands(6),"#285960",water=True,hydro="sea",water_uv=uv,hide_from_map=True)
    pier = mesh(CITY+"_deck_0",[[126,.48,-412],[134,.48,-412],[134,.48,-387],[126,.48,-387]],[[0,1,2],[0,2,3]],"#8f714f",stream=True)
    meshes=[land,water,pier]
    for j,points in enumerate((
        [(1970,-413),(1970,-430),(1967,-452),(1969,-474),(1969,-510)],
        [(1967,-452),(1957,-450),(1948,-449)],
        [(1969,-474),(1981,-468),(1986,-460)],
    )):
        meshes.append(trail(f"{CITY}_trail_{j}",points,2.6 if j==0 else 1.6,"#b59b73",.035,X0))

    # Low coastline patches stay rendered offshore without a copy per visual cell.
    for i,(left,right,top,bottom) in enumerate(((-510,1740,1123,1460),(1740,2360,-880,1460),(-475,-275,1100,1123),(1600,1740,860,1123))):
        # A coarse tessellation is only needed for the open-sea swell.
        count_x,count_z=math.ceil((right-left)/24),math.ceil((bottom-top)/24)
        verts=[[left+(right-left)*i/count_x-X0,-.84,top+(bottom-top)*j/count_z] for j in range(count_z+1) for i in range(count_x+1)]
        faces=[]
        for j in range(count_z):
            for k in range(count_x):
                a=j*(count_x+1)+k
                b=a+count_x+1
                faces.extend([[a,a+1,b+1],[a,b+1,b]])
        meshes.append(mesh(f"oceano_vigilia_{i}",verts,faces,"#23535d",water=True,hydro="ocean",hide_from_map=True))
    placements, boxes = [], []
    def place(id_, asset, x, z, scale, rotation=0, kind="prop", label="", footprint=None, source=""):
        placements.append(dict(id=id_,asset=asset,x=x-X0,z=z,y=0,scale=scale,rotation=rotation,kind=kind,label=label,asset_source=source))
        if footprint:
            hx,hz,height=footprint
            boxes.append(dict(id=id_,x=x-X0,z=z,hx=hx,hz=hz,height=height,rot=rotation))
    place("farol_c5","tower",1969,-516,2.3,0,"landmark","Farol da Vigília",(3.2,3.2,7))
    place("c5_casa_cartas","house2",1952,-459,2.05,20,"house","Casa das Cartas",(4,3.6,6))
    place("c5_pousada","inn",1986,-470,2.1,-22,"house","Pousada das Lanternas",(5.5,4.2,6))
    place("c5_estaleiro","smith",1987,-423,1.75,82,"house","Oficina do Cais",(4,3.3,4))
    place("c5_posto","gazebo",1960,-421,1.9,0,"prop")
    place("c5_bonfire","bonfire",1969,-474,1.0)
    for i in range(6):
        place(f"c5_pier_rail_{i}","fence",1966.25 if i%2==0 else 1973.75,-406+(i//2)*5,1,90)
    for j,(asset,x,z,scale,rotation) in enumerate([
        ("barrel",1967,-397,1.0,15),("barrel",1973,-400,1.15,32),
        ("bench",1964,-428,1.2,20),("barrel",1980,-424,1.1,8),
        ("bench",1976,-455,1.2,90),("hay",1949,-452,1.18,5),
        ("barrel",1981,-466,1.1,65),("bench",1962,-477,1.3,24),
        ("rock",1948,-414,2.25,91),("rock",1991,-405,2.75,18),
        ("rock",1996,-417,2.1,4),("fern",1981,-410,1.75,80),
    ]):
        place(f"c5_harbor_detail_{j}",asset,x,z,scale,rotation,"decor",source="forest" if asset=="fern" else "")
    rng=random.Random(5027)
    for i in range(175):
        a=rng.uniform(0,math.tau)
        f=rng.uniform(.38,.925)
        x,z=shore(a)
        x,z=CX+(x-CX)*f,CZ+(z-CZ)*f
        if abs(x-CX)<26 and z>-527:continue
        assets=[("pine","forest"),("rock",""),("fern","forest"),("grass",""),("flowers",""),("bush","")]
        asset,source=rng.choice(assets)
        place(f"c5_flora_{i}",asset,x,z,rng.uniform(.7,1.55),rng.randrange(360),"decor",source=source)
    outline = [rounded(v[0],v[2]) for v in rings[5]]
    pier_box=dict(id="c5_quay",x=130,z=-399.5,hx=3.95,hz=12.5,height=0,rot=0)
    geometry=dict(version=1,spawn=[130,-451],bounds=[0,260,-620],max_z=-365,radius=.34,piers=[pier_box],boxes=boxes,boundary=outline)
    mirror(CITY+"_collision",geometry)

    route = [[-375,1023],[-375,1110],[-340,1230],[1500,1230],[1825,1110],[1910,870],[1930,170],[1970,-382.8]]
    voyage=dict(waypoints=route,half_width=80,island=CITY,piers=[
        dict(id="junco",region="porto_junco",quay=[-375,1017.8],berth=[-375,1023],heading=0,name="Porto Junco"),
        dict(id="vigilia",region=CITY,quay=[1970,-388.5],berth=[1970,-382.8],heading=math.pi,name="Farol da Vigília"),
    ])
    mirror("voyage",voyage)
    regions=read(CLIENT,"regions")
    regions["districts"]=[d for d in regions["districts"] if d["id"]!=CITY]+[
        dict(id=CITY,origin=[X0,0],bounds=[X0,2100,-620,-365],title="Farol da Vigília · 45–50",zone="safe")]
    mirror("regions",regions)
    npcs=read(CLIENT,"npcs")
    npcs=[npc for npc in npcs if npc.get("region")!=CITY]
    for id_, name, job, x,z,asset,dialog in [
        ("farol_mestre","Maitê","Mestre do cais",1974,-415,"npc_ranger","Bem-vindo ao Farol da Vigília. Registre a chegada, repare o casco no cais e confira a carta antes do retorno."),
        ("farol_cartografa","Nerea","Cartógrafa do Farol",1957,-449,"npc_wizard","Os resgatadores estudam os baixios de oeste. A próxima expedição seguirá ao Ancoradouro da Névoa."),
        ("farol_curandeiro","Tomé","Curandeiro da Vigília",1980,-460,"npc_cleric","A cidade é um pouso seguro. O sino do farol anuncia as tempestades que chegam pelo norte."),
        ("farol_intendente","Alda","Intendente da Ilha",1971,-493,"npc_rogue","Guardamos as cartas e o registro das tripulações na praça superior."),
    ]:
        npcs.append(dict(id=id_,name=name,role=job,x=x,z=z,asset=asset,dialog=dialog,color="#edcc9a",bio=job,region=CITY))
        place(id_,asset,x,z,1.0,90,"npc",name)
    save(CLIENT,CITY,dict(meshes=meshes,placements=placements))
    mirror("npcs",npcs)

if __name__=="__main__":
    main()
