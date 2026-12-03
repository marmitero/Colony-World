"""Share authored water cross-sections with the renderer and both collision queries."""
from build_recanto import CLIENT, mirror, read

# Axes, sections [station, center/shore, half-width/offshore reach, depth],
# and crossings [first station, last station, last dry lateral for a quay].
BAIXIO = [[-70,3,0,0],[-66,3.2,2.55,1.15],[-61,2.28,2.8,1.55],
          [-52,3.3,3.12,1.78],[-46,3,2.9,1.55],[-42,3,2.88,1.45],
          [-32,3.72,3.22,1.92],[-21,4.15,3.26,1.83],[-10,2.8,3.38,1.74],
          [0,3,2.9,1.63],[7,3,2.94,1.52],[16,1.85,3.22,1.81],
          [26,2.32,3.49,2.1],[36,3.8,3.23,1.84],[44,3,2.92,1.61],
          [47,3,2.92,1.6],[53,3.78,3.46,1.85],[59,2.8,3.84,2.15],
          [66,2.95,4.12,2.2],[73,4.6,5.66,2.65],[85,6,6.6,3.2],[102,8,7.2,3.4]]

VARZEA = [[0,224,4.0,1.55],[34,226,4.7,1.8],[72,225,5.2,2.1],[108,222.8,4.5,1.8],
          [135,224,4.1,1.65],[145,224,4,1.52],[151,224,4,1.52],[178,222,4.9,2.1],
          [216,224.5,5.4,2.3],[245,226,4.7,2],[286,224,5.3,2.3],
          [322,221.8,4.2,1.9],[363,223.5,5.1,2.3],[400,225,5.6,2.5]]

CHARCO = [[123,614,0,0],[131,615,6,1.05],[148,617,10.3,1.72],[174,616,11.2,2.1],
          [199,616,11.8,1.88],[209,616,11.9,1.86],[240,619,10,1.7],
          [270,615.5,10.8,1.9],[295,615,7,1.4],[305,615,0,0]]


def water(id, axis, mode, level, sections, crossings=(), current=0.48):
    return dict(id=id,axis=axis,mode=mode,level=level,sections=sections,crossings=crossings,current=current)


WATERS = {
    "baixio": [water("baixio_riacho", "z", "river", -.30, BAIXIO, [(-46.3,-41.7),(1.7,6.3),(42.7,47.3)], .71)],
    "varzea": [water("varzea_curso", "x", "river", -.36, VARZEA, [(145,151)], .61)],
    "charco": [
        water("charco_curso", "x", "river", -.25, CHARCO, [(202,208)], .25),
        water("charco_lagoa_oeste", "x", "pond", -.2, [[34,682,0,0],[43,683,10,1.25],[58,684,14,1.75],
                                                       [75,684,12,1.68],[90,682,5,.8],[93,682,0,0]], current=0),
        water("charco_lagoa_leste", "x", "pond", -.24, [[342,667,0,0],[349,666,10,1.12],[361,668,16,1.8],
                                                       [372,668,11,1.25],[379,667,0,0]], current=0),
    ],
    "porto_junco": [water("porto_junco_mar", "x", "sea", -.47,
        [[-35,1009,128,5],[21,1006,128,6],[42,1002,128,6],[65,1000.8,128,7],
         [92,1002,128,7],[108,1002,128,7],[134,1002.9,128,8],[171,1001.6,128,7],[207,1006,128,7],[230,1011,128,8]],
        [(97,103,1019)])],
    "costa_mares": [water("costa_mares_costao", "x", "sea", -.52,
        [[0,975,130,6],[29,977,130,6],[45,981,130,7],[70,985,130,7],[86,988,130,8],
         [97,1004,130,8],[109,1030,130,8],[125,1046,130,8],[160,1051,130,8],
         [195,1053,130,9],[228,1049,130,9],[268,1052,130,10],[287,1047,130,9],
         [299,1034,130,9],[311,1020,130,9],[333,1019,130,8],[350,1020,130,8],[365,1026,130,8]])],
}


def main():
    for name, channels in WATERS.items():
        key = name + "_collision"
        geometry = read(CLIENT,key)
        prefix = "baixio_riacho" if name=="baixio" else name+"_water_"
        geometry["boxes"] = [b for b in geometry["boxes"] if not b["id"].startswith(prefix) and b["id"]!="porto_junco_quay_end"]
        geometry["waters"] = channels
        mirror(key,geometry)


if __name__=="__main__":
    main()
