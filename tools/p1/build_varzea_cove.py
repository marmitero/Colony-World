"""Author the walkable shore connecting the Salgueiros and Lanternas banks."""
import math

from shapely import constrained_delaunay_triangles, get_parts, union_all
from shapely.geometry import Point, Polygon, box
from shapely.ops import orient

from build_recanto import CLIENT, mirror, read, save, trail

# The outer sweep meets both existing shores. The return curve encloses a
# shallow basin while the old inland route remains available.
BANK = [
    (-168,327),(-100,324),(-24,321),(34,324),(59,337),(68,354),
    (57,379),(38,405),(9,431),(-30,459),(-76,492),(-114,514),
    (-153,523),(-185,518),(-200,501),(-191,479),(-169,469),
    (-148,455),(-132,440),(-108,424),(-85,410),(-69,390),(-64,374),
    (-73,362),(-96,360),(-122,369),(-140,384),(-163,405),(-180,414),
    (-195,403),(-199,374),(-188,343),
]
# Fill around the old square field corner with a rounded inner bank.
INNER_BANK = [
    (-167,369),(-143,368),(-127,375),(-123,384),(-123,394),(-126,402),
    (-134,408),(-145,416),(-162,426),(-176,427),(-190,413),(-199,391),
]
PATH = [(20,333),(30,348),(33,370),(21,394),(-3,418),(-31,440),
        (-62,464),(-95,487),(-129,502),(-159,503),(-178,491)]


def smooth_ring(points):
    outline = []
    for i, (b, c) in enumerate(zip(points, points[1:]+points[:1])):
        a, d = points[i-1], points[(i+2) % len(points)]
        count = math.ceil(math.dist(b,c)/3.5)
        for j in range(count):
            t = j/count
            outline.append(tuple(round(.5*(2*y+(-x+z)*t+(2*x-5*y+4*z-w)*t*t+(-x+3*y-3*z+w)*t**3),3)
                                 for x,y,z,w in zip(a,b,c,d)))
    return outline


def make_ground(land, old_land, origin):
    x0, z0 = origin
    playable = land.difference(old_land.buffer(-2.4))
    mesh = {"id":"varzea_enseada_floor","vertices":[],"faces":[],"color":"#81965c",
            "variation":True,"authored_relief":True,
            "coastal_outline":[[round(x-x0,3),round(z-z0,3)] for x,z in land.exterior.coords[:-1]]}
    vertices = {}
    for iz in range(320,533,7):
        for ix in range(-205,73,7):
            cell = playable.intersection(box(ix, iz, ix+7, iz+7))
            for part in get_parts(cell):
                if part.geom_type != "Polygon" or part.area < .005:
                    continue
                for triangle in constrained_delaunay_triangles(part).geoms:
                    face = []
                    for xy in orient(triangle).exterior.coords[:-1]:
                        x,z = (round(v,4) for v in xy)
                        key = (x,z)
                        if key not in vertices:
                            p = Point(x,z)
                            # Keep the lip close to the old ground at the overlaps,
                            # then introduce low dunes along the middle of the bank.
                            edge = min(1, p.distance(land.boundary)/8)
                            blend = min(1, p.distance(old_land)/10)
                            dune = .17 + .17*math.sin(x*.087 + z*.056)
                            y = -.035 + dune*edge*blend
                            vertices[key] = len(mesh["vertices"])
                            mesh["vertices"].append([round(x-x0,4),round(y,4),round(z-z0,4)])
                        face.append(vertices[key])
                    if len(set(face)) == 3:
                        mesh["faces"].append(face)
    return mesh


def main():
    regions = read(CLIENT,"regions")
    by_id = {d["id"]:d for d in regions["districts"]}
    varzea = by_id["varzea"]
    origin = varzea["origin"]
    old_land = union_all([box(x1,z1,x2,z2) for area in (varzea,by_id["charco"])
                         for x1,x2,z1,z2 in [area["bounds"],*area["extensions"]]])
    outline = smooth_ring(BANK)
    land = orient(Polygon(outline).union(Polygon(smooth_ring(INNER_BANK))))
    assert land.is_valid
    varzea["coastal_land"] = [list(point) for point in land.exterior.coords[:-1]]
    varzea["coastal_bounds"] = [land.bounds[0],land.bounds[2],land.bounds[1],land.bounds[3]]
    mirror("regions",regions)
    collision = read(CLIENT,"varzea_collision")
    collision["bounds"][1] = max(400,land.bounds[2]-origin[0])
    collision["max_z"] = max(441.5,land.bounds[3])
    mirror("varzea_collision",collision)
    layout = read(CLIENT,"varzea")
    meshes = [m for m in layout["meshes"] if not m["id"].startswith("varzea_enseada_")]
    meshes.append(make_ground(land,old_land,origin))
    meshes.append(trail("varzea_enseada_trail", PATH, 1.65,"#a79368",.036,origin[0]))
    layout["meshes"] = meshes
    props = [p for p in layout["placements"] if not p["id"].startswith("varzea_enseada_")]
    for i, (asset,x,z,scale,source) in enumerate([
        ("boulder",-72,367,1.1,"rust"),("rock",-67,376,1.25,""),("rock",-73,387,1.35,""),
        ("pine",-37,371,1.45,"forest"),("tree",-60,376,1.28,""),("bush",-57,379,1.24,""),
        ("rock",-72,396,.76,""),("fern",-77,398,.84,"forest"),("bush",-13,387,.9,""),("fern",-58,401,1.2,"forest"),
        ("boulder",-95,427,1.2,"rust"),("rock",-122,453,1.2,""),("fern",-110,451,1.1,"forest"),
        ("tree",-134,489,1.25,""),("bush",-156,485,1.0,""),("rock",-167,496,.8,""),
        ("bench",-10,428,1.08,""),("flowers",24,369,1.15,""),("tree",-96,439,1.25,""),
        ("fern",-88,436,1.1,"forest"),("rock",-112,469,.95,""),("pine",-105,481,1.2,"forest"),
        ("bush",-104,464,1.15,""),("tree",-160,470,1.25,""),("fern",-157,475,1.18,"forest"),
    ]):
        if land.covers(Point(x,z)):
            props.append(dict(id=f"varzea_enseada_prop_{i}",asset=asset,asset_source=source,
                              x=x-origin[0],y=0,z=z,scale=scale,rotation=(i*57)%360,kind="decor"))
    props.append(dict(id="varzea_enseada_mirante",asset="bench",x=-52-origin[0],y=0,z=403,
                      scale=1,rotation=25,kind="landmark",label="Enseada dos Salgueiros"))
    layout["placements"] = props
    save(CLIENT,"varzea",layout)


if __name__ == "__main__":
    main()
