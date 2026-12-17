"""Rebuild original transparent sprites for the seven-attack art module."""
from math import cos, exp, hypot, pi, sin, tau
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "assets/art/vfx/seven_attacks"
OUT.mkdir(parents=True, exist_ok=True)


def glow(name, dims, base, rim):
    image = Image.new("RGBA", (dims, dims))
    for y in range(dims):
        for x in range(dims):
            r = hypot((x + .5) / dims - .5, (y + .5) / dims - .5) * 2
            power = .6 * exp(-r * r / .15) + .40 * exp(-r * r / .026)
            power *= max(0.0, min(1.0, (1 - r) * 32))
            tint = min(1.0, r * 1.5)
            rgb = tuple(round(a * (1 - tint) + b * tint) for a, b in zip(base, rim))
            image.putpixel((x, y), (*rgb, round(power * 255)))
    image.save(OUT / f"{name}.png", optimize=True)


def lip():
    dims, aa = 64, 4
    image = Image.new("RGBA", (dims * aa, dims * aa))
    draw = ImageDraw.Draw(image)
    def poly(points, color):
        draw.polygon([(round(x * aa), round(y * aa)) for x, y in points], fill=color)
    poly([(3,33),(11,27),(20,22),(26,20),(34,25),(40,21),(48,23),(61,31),(57,36),(46,42),(37,46),(26,46),(15,42),(7,38)], "#a22462")
    poly([(4,32),(14,28),(22,23),(26,22),(33,27),(41,23),(49,25),(61,31),(51,34),(45,32),(34,32),(24,34),(13,35)], "#f6539b")
    poly([(8,35),(19,35),(27,34),(35,33),(45,33),(51,35),(58,33),(51,39),(44,43),(35,44),(24,45),(16,41)], "#ec4b8b")
    poly([(13,34),(25,32),(34,31),(44,31),(51,33),(45,35),(33,35),(27,36),(20,35)], "#5e284d")
    poly([(11,31),(19,27),(26,25),(29,26),(25,26),(17,30)], "#fbb1d0")
    poly([(19,39),(27,40),(38,37),(45,37),(39,40),(30,43),(25,42)], "#ffc6de")
    image.resize((dims, dims), Image.Resampling.LANCZOS).save(OUT / "rose_lip.png", optimize=True)


def star():
    dims, aa = 80, 4
    image = Image.new("RGBA", (dims * aa, dims * aa))
    draw = ImageDraw.Draw(image)
    center = (40,40)
    points = []
    for i in range(10):
        q = i * tau / 10 - pi / 2
        r = 34 if i % 2 == 0 else 13.8
        points.append((40 + r * cos(q),40 + r * sin(q)))
    shades = ("#fcfdff","#b9d8ea","#e6f7ff","#a4c3d5","#d3e4ec","#9ab3c9")
    def poly(vertices,color):
        draw.polygon([(round(x * aa),round(y * aa)) for x,y in vertices],fill=color)
    poly(points,"#638297")
    for i in range(10):
        j = (i+1)%10
        a = tuple(40 + (v-40)*.93 for v in points[i])
        b = tuple(40 + (v-40)*.93 for v in points[j])
        poly([center,a,b],shades[i%len(shades)])
    image.resize((dims,dims),Image.Resampling.LANCZOS).save(OUT / "metal_star.png",optimize=True)


def clamp(t):
    return max(0.0,min(1.0,t))


def orchid():
    res = 112
    image = Image.new("RGBA",(res,res))
    for y in range(res):
        for x in range(res):
            u,v = (x+.5)/res,(y+.5)/res
            z = (.93-v)/.90
            if not 0 < z < 1:
                continue
            mid = .45+.36*z**1.5 + .045*sin(9*z) * z
            span = (.06+.34*(1-z)**.88)*clamp(z*10) * (.94+.068*sin(z*20))
            strength = clamp(1-abs(u-mid)/max(.001,span))
            opacity = clamp(strength*5) * clamp(z*10) * clamp((1-z)*9)
            if opacity>0:
                mix = clamp(strength*1.23) * (.9-.61*z)
                hue = tuple(round(a*(1-mix)+b*mix) for a,b in zip((158,41,188),(255,212,248)))
                image.putpixel((x,y),(*hue,round(opacity*255)))
    image.save(OUT / "orchid_flame.png",optimize=True)


if __name__ == "__main__":
    glow("opal_particle",96,(255,255,255),(219,232,255))
    glow("amber_nucleus",112,(255,251,219),(255,133,61))
    lip()
    star()
    orchid()
