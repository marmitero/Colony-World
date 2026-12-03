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
from shapely.geometry import MultiPoint, Point, Polygon
from shapely.ops import orient

from build_recanto import CLIENT, read, save

LEVEL = -.58
PIXEL = 1.45
DISTANCE = 32.0


def coast_profile(profile, ox, oz):
    edge = [(x + ox, z + oz) for x, z, _, _ in profile["sections"]]
    return Polygon(edge + [(edge[-1][0], edge[-1][1] + 180),
                           (edge[0][0], edge[0][1] + 180)])


def vary_shoreline(polygon):
    edge = polygon.exterior
    count = max(8, math.ceil(edge.length/4.4))
    points = []
    for i in range(count):
        distance = i*edge.length/count
        point = edge.interpolate(distance)
        a = edge.interpolate((distance-3) % edge.length)
        b = edge.interpolate((distance+3) % edge.length)
        dx, dz = b.x-a.x, b.y-a.y
        length = math.hypot(dx,dz)
        curve = 2.8*math.sin(distance*.115) + 1.2*math.sin(distance*.29+.9) + 2.2*math.cos(distance*.037)
        points.append((point.x+dz*curve/max(length,.01), point.y-dx*curve/max(length,.01)))
    return Polygon(points, [h.coords for h in polygon.interiors]).buffer(0)


def continental_floor(regions):
    areas = {
        "bravamar": (0, 0),
        "forest": regions["forest_offset"],
        "prado": regions["prado_offset"],
        "rust": regions["rust_offset"],
    }
    areas.update({d["id"]: d["origin"] for d in regions["districts"] if d["id"] != "farol_vigilia"})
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
        raw.append(footprint)
    base = union_all(raw, grid_size=.01)
    # Close hairline gaps at district joins. The small outward margin rounds
    # convex corners without cutting into any existing playable floor.
    rounding = base.buffer(21, quad_segs=7).buffer(-12, quad_segs=7)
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
    return [orient(p) for p in get_parts(coast.simplify(.33, preserve_topology=True)) if p.area > 40]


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
    for district in regions["districts"]:
        ox, oz = district["origin"]
        for water in read(CLIENT,district["id"]+"_collision").get("waters", []):
            if water["mode"] not in ("river", "pond"):
                continue
            sections = water["sections"]
            if water["id"] == "varzea_curso":
                start, end = sections[0], sections[-1]
                sections = [[-14,*start[1:]], *sections, [414,*end[1:]]]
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
    steps = [(-25, -.13), (-9, -.095), (-3.4, -.23), (0, LEVEL),
             (3.8, -1.13), (11, -2.35), (23, -3.8)]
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


def bake_distance(coasts):
    left, top, right, bottom = (-1268, -700, 2170, 1220)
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


def main():
    regions = read(CLIENT,"regions")
    mainland = continental_floor(regions)
    coasts = mainland + [island_floor()]
    outlines = [
        [[round(x, 2), round(z, 2)] for x, z in poly.exterior.coords[:-1]]
        for poly in coasts
    ]
    save(CLIENT, "shoreline", dict(level=LEVEL, extent=bake_distance(coasts),
                                    distance=DISTANCE, outlines=outlines,
                                    lagoons=[[[round(x,2),round(z,2)] for x,z in h.coords[:-1]] for p in coasts for h in p.interiors if Polygon(h).area>1],
                                    apron=bake_apron(mainland,freshwater_channels(regions))))


if __name__ == "__main__":
    main()
