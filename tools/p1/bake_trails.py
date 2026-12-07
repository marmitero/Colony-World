"""Bake authored dirt paths into a smooth, world-space atlas with padded tiles."""
from pathlib import Path
import csv
import json
import math

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
WORLD = ROOT / "client/world"
OUT = WORLD / "visual/trail_assets"
TILE_METERS = 32
PIXELS = 64
PAD = 2
ATLAS_COLUMNS = 32
BRAVAMAR_DIRT = {"north_loop", "market_lane", "work_lane", "guild_lane", "farm_lane",
                 "plaza_west_lane", "plaza_east_lane", "plaza_north_lane", "plaza_south_lane"}

# Join the walkable centerlines where the authored earth strips end on different axes.
# Each tuple is two anchors on the incoming paths and a shared crossing point.
JOINS = [
    ((-146,-4),(-142.5,-4),(-133,-4.7),1.65),
    ((-241,-7),(-237.5,-6.8),(-234,-6.5),1.50),
    ((-294,-18.8),(-290,-19.15),(-286,-19.35),1.50),
    ((-344,-30.3),(-340,-30.3),(-335,-30.1),1.55),
    ((-407,-40),(-402,-40),(-395,-40),1.60),
    ((-108.5,37.5),(-108.1,41.5),(-106.4,46),1.35),
    ((2090,-770),(2099,-771.6),(2106,-774),1.65),
]


def dirt_path(name):
    return any(token in name for token in ("road", "trail", "trilha")) or (
        name in BRAVAMAR_DIRT or name == "prado_connector"
    )


def layouts():
    regions = json.loads((WORLD / "regions.json").read_text())
    return [
        ("bravamar", "bravamar", [0, 0]),
        ("bosque", "forest", regions["forest_offset"]),
        ("prado", "prado", regions["prado_offset"]),
        ("ferrugem", "rust", regions["rust_offset"]),
        *((r["id"], r["id"], r["origin"]) for r in regions["districts"]),
    ]


def triangles():
    result = {}
    for region, filename, (x, z) in layouts():
        mesh = json.loads((WORLD / (filename + ".json")).read_text())
        result[region] = []
        for surface in mesh["meshes"]:
            if not dirt_path(surface["id"]):
                continue
            vertices = [(px+x, pz+z) for px, _, pz in surface["vertices"]]
            result[region].extend([vertices[i] for i in face] for face in surface["faces"])
    return result


def smooth_join(draw, rows, origin):
    for start, crossing, end, half_width in rows:
        # Subdivide a Hermite curve with a shared, collinear tangent at the crossing.
        start, crossing, end = map(np.asarray, (start, crossing, end))
        tangent = (end-start)*.5
        for a, b, da, db in ((start, crossing, crossing-start, tangent),
                             (crossing, end, tangent, end-crossing)):
            for t in np.linspace(0, 1, 37):
                point = ((2*t**3-3*t**2+1)*a + (t**3-2*t**2+t)*da
                         + (-2*t**3+3*t**2)*b + (t**3-t**2)*db)
                x,z = pixel(point,origin)
                r = half_width*PIXELS/TILE_METERS
                draw.ellipse((x-r,z-r,x+r,z+r),fill=255)


def pixel(point, origin):
    return tuple((v-o)*PIXELS/TILE_METERS-.5 for v,o in zip(point,origin))


def audit(regions):
    with (ROOT/"docs/embelezamento/e01-divisas.csv").open() as stream:
        for row in csv.DictReader(stream):
            center = np.array([float(row["x"]),float(row["z"])])
            origin = center-24
            output = []
            for region in (row["regiao_a"],row["regiao_b"]):
                mask = Image.new("L",(96,96))
                draw = ImageDraw.Draw(mask)
                for tri in regions[region]:
                    draw.polygon([pixel(v,origin) for v in tri],fill=255)
                points = np.argwhere(np.asarray(mask)>0)[:,::-1]*.5+.25+origin
                if len(points)==0:
                    output.append(None)
                    continue
                distances = np.linalg.norm(points-center,axis=1)
                close = points[distances<min(distances)+1.25]
                output.append((np.round(close.mean(axis=0),2).tolist(),round(min(distances),2)))
            print(row["divisa"], row["caminhaveis"],center.tolist(),*output)


def main():
    by_region = triangles()
    tris = [triangle for region in by_region.values() for triangle in region]
    flat = np.array(tris).reshape(-1,2)
    origin = (np.floor(flat.min(axis=0)/TILE_METERS).astype(int)-1)*TILE_METERS
    high = (np.ceil(flat.max(axis=0)/TILE_METERS).astype(int)+1)*TILE_METERS
    width, height = (high-origin)//TILE_METERS
    mask = Image.new("L",(width*PIXELS,height*PIXELS))
    draw = ImageDraw.Draw(mask)
    for face in tris:
        draw.polygon([pixel(v,origin) for v in face],fill=255)
    smooth_join(draw, JOINS, origin)
    raw = gaussian_filter(np.asarray(mask), 1.65, mode="constant")
    raw[raw < 8] = 0
    padded = np.pad(raw,PAD)
    index = np.zeros((height,width,3),dtype=np.uint8)
    size = PIXELS+2*PAD
    tiles = []
    for z in range(height):
        for x in range(width):
            tile = padded[z*PIXELS:z*PIXELS+size, x*PIXELS:x*PIXELS+size]
            if not tile.any():
                continue
            col,row = len(tiles)%ATLAS_COLUMNS, len(tiles)//ATLAS_COLUMNS
            index[z,x] = col,row,255
            tiles.append(tile)
    sheet = Image.new("L",(ATLAS_COLUMNS*size,math.ceil(len(tiles)/ATLAS_COLUMNS)*size))
    for i,tile in enumerate(tiles):
        sheet.paste(Image.fromarray(tile),(i%ATLAS_COLUMNS*size,i//ATLAS_COLUMNS*size))
    OUT.mkdir(exist_ok=True)
    sheet.save(OUT/"trail_atlas.png",optimize=True)
    Image.fromarray(index).save(OUT/"trail_tiles.png",optimize=True)
    (OUT/"extent.json").write_text(json.dumps({"origin":origin.tolist(),"tile_meters":TILE_METERS,
        "pixels":PIXELS,"pad":PAD},separators=(",",":"))+"\n")
    print(f"{len(tris)} triangles, {len(tiles)} atlas tiles, {len(JOINS)} joins")


if __name__=="__main__":
    import sys
    audit(triangles()) if "--audit" in sys.argv else main()
