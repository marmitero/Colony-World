"""Bake the daylight panorama and the seamless dynamic cloud density map."""

from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]


def ramp(low, high, value):
    t = np.clip((value-low)/(high-low),0,1)
    return t*t*(3-2*t)


def fract(x):
    return x-np.floor(x)


def noise_hash(x,z):
    a,b,c = fract(x*.1031),fract(z*.1031),fract(x*.1031)
    dot = a*(b+33.33)+b*(c+33.33)+c*(a+33.33)
    return fract((a+b+2*dot)*(c+dot))


def noise(x,z,period=None):
    a,b = np.floor(x),np.floor(z)
    f,g = ramp(0,1,fract(x)),ramp(0,1,fract(z))
    next_a,next_b = a+1,b+1
    if period is not None:
        a,b,next_a,next_b = (np.mod(cell,period) for cell in (a,b,next_a,next_b))
    lo = noise_hash(a,b)*(1-f)+noise_hash(next_a,b)*f
    hi = noise_hash(a,next_b)*(1-f)+noise_hash(next_a,next_b)*f
    return lo*(1-g)+hi*g


def main():
    u,v = np.meshgrid(np.arange(1024)/1024,(np.arange(512)+.5)/512)
    longitude = u*2*np.pi
    latitude = (.5-v)*np.pi
    x,y,z = np.cos(latitude)*np.sin(longitude),np.sin(latitude),np.cos(latitude)*np.cos(longitude)
    up = np.maximum(y,0)
    blue = ramp(0,.76,up)[...,None]
    color = np.array([.67,.78,.78])*(1-blue)+np.array([.14,.36,.57])*blue
    sun = np.array([-.45,.58,-.68])
    sun /= np.linalg.norm(sun)
    facing = np.maximum(x*sun[0]+y*sun[1]+z*sun[2],0)
    color += facing[...,None]**13*np.array([.32,.20,.10])
    px,pz = x/(up+.22)*5.8+6.1,z/(up+.22)*5.8+4.2
    clouds = (noise(px,pz)*.72+noise(px*2.1,pz*2.1)*.28
              +.105*noise(px*5.3,pz*5.3)+.045*noise(px*12.2,pz*12.2)-.065)
    cover = (.91*ramp(.55,.75,clouds)*ramp(.02,.19,up))[...,None]
    light = ramp(.50,.78,clouds+facing*.15)[...,None]
    shade = np.array([.61,.69,.72])*(1-light)+np.array([1,.98,.90])*light
    color = color*(1-cover)+shade*cover
    color += ramp(.9991,.9996,facing)[...,None]*np.array([1,.82,.51])
    Image.fromarray(np.rint(np.clip(color,0,1)*255).astype(np.uint8)).save(
        ROOT/"client/world/visual/day_sky.png", optimize=True)


def bake_cloud_density():
    size = 256
    u,v = np.meshgrid((np.arange(size)+.5)/size,(np.arange(size)+.5)/size)
    density = (
        .58*noise(u*12+2,v*12+7,12)
        + .25*noise(u*24+5,v*24+11,24)
        + .12*noise(u*48+9,v*48+3,48)
        + .05*noise(u*96+17,v*96+13,96)
    )
    Image.fromarray(np.rint(density*255).astype(np.uint8)).save(
        ROOT/"client/world/visual/cloud_density.png", optimize=True)


if __name__=="__main__":
    main()
    bake_cloud_density()
