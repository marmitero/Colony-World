"""Bake the shared visual shoreline, seabed apron and signed distance texture.

Requires Shapely 2.1+, scipy, numpy and Pillow. Runtime uses only the baked data.
"""
import base64
import json
import math
import zlib

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt
from shapely import constrained_delaunay_triangles, get_parts, union_all
from shapely.geometry import MultiPoint, Point, Polygon, box
from shapely.ops import orient

from build_recanto import CLIENT, mirror, read, save

LEVEL = -.58
PIXEL = 1.45
DISTANCE = 32.0


def coast_profile(profile, ox, oz):
    edge = [(x + ox, z + oz) for x, z, _, _ in profile["sections"]]
    return Polygon(edge + [(edge[-1][0], edge[-1][1] + 180),
                           (edge[0][0], edge[0][1] + 180)])


def vary_shoreline(polygon):
    edge = polygon.exterior
    count = max(8, math.ceil(edge.length/2.7))
    points = []
    for i in range(count):
        distance = i*edge.length/count
        point = edge.interpolate(distance)
        a = edge.interpolate((distance-3) % edge.length)
        b = edge.interpolate((distance+3) % edge.length)
        dx, dz = b.x-a.x, b.y-a.y
        length = math.hypot(dx,dz)
        curve = 2.9*math.sin(distance*.086) + .78*math.sin(distance*.23+.9) + 2.4*math.cos(distance*.035)
        points.append((point.x+dz*curve/max(length,.01), point.y-dx*curve/max(length,.01)))
    return Polygon(points, [h.coords for h in polygon.interiors]).buffer(0)


def continental_floor(regions, owners):
    areas = {
        "bravamar": (0, 0),
        "forest": regions["forest_offset"],
        "prado": regions["prado_offset"],
        "rust": regions["rust_offset"],
    }
    areas.update({d["id"]: d["origin"] for d in regions["districts"] if d["id"] != "farol_vigilia" and not d.get("island_part")})
    raw, preserved = [], []
    for name, (ox, oz) in areas.items():
        layout = read(CLIENT, name)
        footprint = union_all([
            Polygon([(x+ox,z+oz) for x,z in m["coastal_outline"]]) if "coastal_outline" in m
            else MultiPoint([(v[0] + ox, v[2] + oz) for v in m["vertices"]]).convex_hull
            for m in layout["meshes"]
            if m["id"] == "terrain" or m["id"].endswith("_floor") or m["id"].startswith("baixio_floor_norte_")
        ], grid_size=.01)
        if name == "bravamar":
            edge = [(x, 26.5 + 1.8 * math.sin(x * .12) + .9 * math.sin(x * .26 + 1.2)) for x in range(-50, 51)]
            wet = Polygon(edge + [(50, 48), (-50, 48)])
            footprint = footprint.difference(wet)
            preserved.append(wet)
        elif name in ("porto_junco", "costa_mares"):
            profiles = read(CLIENT, name + "_collision")["waters"]
            wet = coast_profile(next(p for p in profiles if p["mode"] == "sea"), ox, oz)
            footprint = footprint.difference(wet)
        region_id = "bosque" if name=="forest" else "ferrugem" if name=="rust" else name
        owners.append((region_id,footprint))
        raw.append(footprint)
    base = union_all(raw, grid_size=.01)
    # Close hairline gaps at district joins. The small outward margin rounds
    # convex corners without cutting into any existing playable floor.
    rounding = base.buffer(24, quad_segs=9).buffer(-15, quad_segs=9)
    rippled = [vary_shoreline(orient(p)) for p in get_parts(rounding) if p.area > 40]
    coast = union_all(rippled).union(base.buffer(2.0, quad_segs=4))
    # Preserve the enclosed water between the two walkable banks. The
    # mainland closing radius would otherwise divide it at the narrow neck.
    if any(d.get("coastal_land") for d in regions["districts"] if d["id"]=="varzea"):
        origin = Point(-118, 409)
        for component in get_parts(base):
            for ring in component.interiors:
                pocket = Polygon(ring)
                if pocket.covers(origin):
                    pool = pocket.buffer(-3.3, quad_segs=6).buffer(2.1, quad_segs=6)
                    coast = coast.difference(pool)
    # Reserve the old channel alongside the Bravamar deck.
    for wet in preserved:
        coast = coast.difference(wet)
    return [orient(p) for p in get_parts(coast.simplify(.23, preserve_topology=True)) if p.area > 40]


def island_floor():
    layout = read(CLIENT, "farol_vigilia")
    floor = next(m for m in layout["meshes"] if m["id"] == "farol_vigilia_floor")
    shoreline = []
    for i in range(80):
        x, y, z = floor["vertices"][480 + i]
        bx, by, bz = floor["vertices"][560 + i]
        ratio = (LEVEL - y) / (by - y)
        shoreline.append((1840 + x + (bx - x) * ratio, z + (bz - z) * ratio))
    return orient(Polygon(shoreline))


def freshwater_channels(regions):
    channels = []
    for district in [*regions["districts"],dict(id="forest",origin=regions["forest_offset"])]:
        ox, oz = district["origin"]
        for water in read(CLIENT,district["id"]+"_collision").get("waters", []):
            if water["mode"] not in ("river", "pond"):
                continue
            sections = water["sections"]
            sides = []
            for sign in (-1, 1):
                edge = []
                for station, center, width, _ in sections:
                    lateral = center + sign * (width+.06)
                    edge.append((station+ox,lateral+oz) if water["axis"]=="x" else (lateral+ox,station+oz))
                sides.append(edge)
            channels.append(Polygon(sides[0]+sides[1][::-1]).buffer(.10))
    return union_all(channels)


def bake_apron(coasts, channels):
    chunks = {}
    steps = [(-25, -.06), (-13, -.065), (-7, -.125), (-3.2, -.29), (0, LEVEL),
             (3.5, -1.09), (11, -2.35), (23, -3.8)]
    for coast in coasts:
        buffers = [coast.buffer(d, quad_segs=4).segmentize(7.5) for d, _ in steps]
        for j, (_, outer_y) in enumerate(steps[1:], start=1):
            _, inner_y = steps[j-1]
            band = buffers[j].difference(buffers[j-1]).difference(channels)
            inner, outer = buffers[j-1].boundary, buffers[j].boundary
            for polygon in get_parts(band):
                if polygon.geom_type != "Polygon" or polygon.area < .004:
                    continue
                for tri in constrained_delaunay_triangles(polygon).geoms:
                    center = tri.centroid
                    zone = (math.floor(center.x / 128), math.floor(center.y / 128))
                    vertices, faces, indices = chunks.setdefault(zone, ([], [], {}))
                    face = []
                    for x, z in orient(tri).exterior.coords[:-1]:
                        key = (round(x, 2), round(z, 2))
                        if key not in indices:
                            point = Point(x, z)
                            a, b = inner.distance(point), outer.distance(point)
                            h = inner_y + (outer_y-inner_y)*a/max(.0001,a+b)
                            if h > -.42:
                                t = min(1,channels.distance(point)/5)
                                h = -.42 + (h+.42)*t*t*(3-2*t)
                            indices[key] = len(vertices)
                            vertices.append([key[0], round(h, 4), key[1]])
                        face.append(indices[key])
                    if len(set(face)) == 3:
                        faces.append(face)
    data = [
        dict(id=f"Praia_{x}_{z}", vertices=verts, faces=faces,
             color="#af9a70", variation=True, littoral=True)
        for (x,z), (verts,faces,_) in sorted(chunks.items()) if faces
    ]
    raw = json.dumps(data, separators=(",", ":")).encode()
    return dict(size=len(raw), deflate=base64.b64encode(zlib.compress(raw, 9)).decode())


def padded_extent(coasts, baseline, step, padding):
    """Expand the old grid without shifting its existing sample centers."""
    left,top,right,bottom = baseline
    boxes = [part.bounds for part in coasts]
    west = max(0,math.ceil((left-min(b[0] for b in boxes)+padding)/step))
    north = max(0,math.ceil((top-min(b[1] for b in boxes)+padding)/step))
    east = max(0,math.ceil((max(b[2] for b in boxes)+padding-right)/step))
    south = max(0,math.ceil((max(b[3] for b in boxes)+padding-bottom)/step))
    return left-west*step,top-north*step,right+east*step,bottom+south*step


def bake_distance(coasts):
    left,top,right,bottom = padded_extent(coasts,(-1268,-700,2170,1220),PIXEL,DISTANCE+PIXEL*3)
    columns = math.ceil((right-left)/PIXEL)
    rows = math.ceil((bottom-top)/PIXEL)
    width, height = columns*PIXEL, rows*PIXEL
    mask = Image.new("L", (columns, rows))
    draw = ImageDraw.Draw(mask)
    to_image = lambda points: [((x-left)/PIXEL-.5, (z-top)/PIXEL-.5) for x,z in points]
    for poly in coasts:
        draw.polygon(to_image(poly.exterior.coords), fill=255)
        for hole in poly.interiors:
            draw.polygon(to_image(hole.coords), fill=0)
    sea = np.asarray(mask) == 0
    signed = np.where(sea, distance_transform_edt(sea)-.5, .5-distance_transform_edt(~sea))*PIXEL
    image = np.uint8(np.rint(np.clip(.5+signed/(2*DISTANCE), 0, 1)*255))
    Image.fromarray(image).save(CLIENT / "shore_distance.png", optimize=True)
    return [left, top, width, height]


def bake_access(coasts, owners, outlines, holes):
    # Only the coastal band needs assignments. Classification inside existing
    # playable land remains authoritative. The polygon rejects water subcell.
    cell = 2.0
    left,top,right,bottom = padded_extent(coasts,(-1268,-700,2172,1220),cell,cell*4)
    cols,rows = math.ceil((right-left)/cell),math.ceil((bottom-top)/cell)

    def paint(entries):
        image = Image.new("L", (cols, rows))
        draw = ImageDraw.Draw(image)
        def pixels(coords):
            return [((x-left)/cell-.5,(z-top)/cell-.5) for x,z in coords]
        for color, area in entries:
            for poly in get_parts(area):
                if poly.geom_type!="Polygon":
                    continue
                draw.polygon(pixels(poly.exterior.coords), fill=color)
                for hole in poly.interiors:
                    draw.polygon(pixels(hole.coords),fill=0)
        return np.asarray(image)

    labels = paint((i+1,p) for i,(_,p) in enumerate(owners))
    land = paint((1,p) for p in coasts)>0
    near = distance_transform_edt(land)<=13
    seam = distance_transform_edt(~land)<=2
    nearest = distance_transform_edt(labels==0,return_distances=False,return_indices=True)
    selected = np.where(near & seam,labels[tuple(nearest)],0).astype(np.uint8)
    mirror("shore_access",dict(origin=[left,top],cell=cell,width=cols,height=rows,
                               ids=[i for i,_ in owners],rings=outlines+holes,
                               deflate=base64.b64encode(zlib.compress(selected.tobytes(),9)).decode()))


def main():
    regions = read(CLIENT,"regions")
    owners = []
    mainland = continental_floor(regions, owners)
    island = island_floor()
    owners.append(("farol_vigilia",island))
    island_parts = [island]
    for district in regions["districts"]:
        if not district.get("island_part"):
            continue
        ox, oz = district["origin"]
        layout = read(CLIENT,district["id"])
        outline = next(m["coastal_outline"] for m in layout["meshes"] if "coastal_outline" in m)
        part = Polygon([(x+ox,z+oz) for x,z in outline])
        island_parts.append(part)
        # At a land join the neighboring district owns its end of the beach.
        for owner, limits in district.get("shore_joins",{}).items():
            indices = [i for i,(name,_) in enumerate(owners) if name==owner]
            assert len(indices)==1, owner
            i = indices[0]
            if len(limits)==2:
                limits=[part.bounds[0],limits[0],part.bounds[2],limits[1]]
            linked = part.intersection(box(*limits))
            owners[i] = (owner,owners[i][1].union(linked,grid_size=.01))
            part = part.difference(linked)
        owners.append((district["id"],part))
    connected = [orient(p) for p in get_parts(union_all(island_parts,grid_size=.01))]
    coasts = mainland + connected
    outlines = [
        [[round(x, 2), round(z, 2)] for x, z in poly.exterior.coords[:-1]]
        for poly in coasts
    ]
    holes = [[[round(x,2),round(z,2)] for x,z in h.coords[:-1]] for p in coasts for h in p.interiors if Polygon(h).area>1]
    bake_access(coasts,owners,outlines,holes)
    save(CLIENT, "shoreline", dict(level=LEVEL, extent=bake_distance(coasts),
                                    distance=DISTANCE, outlines=outlines,
                                    lagoons=holes,
                                    apron=bake_apron(mainland,freshwater_channels(regions))))


if __name__ == "__main__":
    main()
