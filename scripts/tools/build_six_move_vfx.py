"""Original, reproducible translucent combat sprites. No source-game texture inputs."""
from pathlib import Path
from math import hypot, exp
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2] / "assets/art/vfx/six_moves"
ROOT.mkdir(parents=True, exist_ok=True)

def glow(name, color, ring=False):
    size = 96
    image = Image.new("RGBA", (size,size))
    for y in range(size):
        for x in range(size):
            nx, ny = (x+0.5-size/2)/(size/2),(y+0.5-size/2)/(size/2)
            radius = hypot(nx,ny)
            if ring:
                upper = max(0, 0.62+0.33*(-nx-ny))
                alpha = 0.65*exp(-((radius-0.82)/0.038)**2)*upper + 0.22*exp(-((radius-0.85)/0.11)**2) + 0.18*exp(-((nx+0.28)**2/0.10+(ny+0.40)**2/0.09))
            else:
                alpha = 0.58*exp(-radius**2/0.15)+0.31*exp(-radius**2/0.021)
            alpha *= max(0.0,min(1,(1-radius)*28))
            image.putpixel((x,y),(*color,min(255,round(alpha*255))))
    image.save(ROOT/f"{name}.png", optimize=True)

def sprite(name, layers):
    size=48
    img=Image.new("RGBA",(size*3,size*3))
    draw=ImageDraw.Draw(img)
    for vertices,color in layers:
        draw.polygon([(round(x*3),round(y*3)) for x,y in vertices],fill=color)
    img.resize((size,size),Image.Resampling.LANCZOS).save(ROOT/f"{name}.png",optimize=True)

glow("pink_prison_glass",(255,163,213),True)
glow("red_molten_core",(255,103,51))
glow("amber_punch_flash",(255,151,64))
glow("gunk_violet_glow",(180,108,221))
sprite("brave_white_feather", [
    ([(3,23),(14,18),(25,11),(38,9),(46,13),(44,22),(32,29),(25,28),(19,33),(10,30)],"#68a7d9"),
    ([(7,24),(18,20),(25,15),(38,11),(45,14),(40,20),(27,26),(24,24),(18,29),(13,27)],"#d5f2ff"),
    ([(8,24),(32,17),(45,14),(32,19),(15,26)],"#fff7ff"),
])
sprite("gunk_crushed_can", [
    ([(5,14),(11,9),(23,11),(27,8),(41,12),(43,27),(37,34),(19,34),(13,38),(6,32)],"#43314b"),
    ([(9,14),(20,13),(24,16),(32,12),(39,15),(40,24),(34,29),(22,31),(12,34),(9,28)],"#79b5a2"),
    ([(9,13),(13,11),(17,15),(16,30),(10,34),(7,27)],"#d4ded8"),
    ([(20,16),(30,15),(32,21),(25,23),(31,27),(23,29)],"#705471"),
    ([(9,16),(13,14),(14,26),(10,30)],"#687783"),
])
sprite("gunk_torn_wrapper", [
    ([(3,25),(7,12),(13,14),(17,10),(28,11),(42,7),(44,24),(41,28),(45,35),(35,39),(21,34),(15,41),(10,32)],"#614447"),
    ([(7,25),(11,15),(15,18),(20,13),(28,14),(40,11),(40,22),(35,27),(40,34),(33,35),(21,30),(16,36),(13,29)],"#d7c16f"),
    ([(15,18),(20,17),(27,25),(37,29),(33,30),(23,28)],"#fff0ac"),
    ([(9,23),(16,25),(21,21),(27,27),(17,30)],"#987689"),
])
sprite("gunk_torn_purple_bag", [
    ([(5,20),(13,14),(15,9),(20,9),(22,16),(31,13),(32,9),(38,7),(40,12),(36,19),(42,23),(43,33),(39,37),(29,37),(23,41),(14,37),(7,38),(3,31)],"#493450"),
    ([(7,22),(16,18),(17,12),(19,12),(21,20),(31,17),(35,11),(37,10),(35,19),(39,24),(40,31),(36,34),(29,34),(22,38),(15,32),(8,35),(6,28)],"#a97bb0"),
    ([(14,23),(21,21),(22,27),(31,24),(35,25),(34,29),(25,29),(19,32),(14,28)],"#774d92"),
    ([(9,22),(19,20),(19,24),(11,28)],"#d1a9cf"),
])

# Three original flame tongues with soft hot cores and hooked non-binary silhouettes.
# Built at high precision; art moves as overlapping tapered sprites along the tornado.
from math import cos, sin, pi

def mix_rgb(a,b,t):
    return tuple(round(x+(y-x)*t) for x,y in zip(a,b))

def smooth(lo, hi, x):
    u=max(0.0,min(1.0,(x-lo)/(hi-lo)))
    return u*u*(3-2*u)

def flame(name, curl, seed):
    res=128
    image=Image.new("RGBA",(res,res))
    for y in range(res):
        for x in range(res):
            u=(x+.5)/res
            v=(y+.5)/res
            height=(.92-v)/.84
            if height <= 0 or height >= 1:
                continue
            base=(.03+.30*(1-height)**.74)*smooth(0,.07,height)
            center=.48+curl*.30*height**1.65+.043*sin(height*10+seed)*(height**.6)
            jag=(.90+.076*sin(height*21+seed)+.035*sin(height*33+1.1))
            width=base*jag
            central=max(0.0, 1.0-abs(u-center)/max(.001,width))
            wisp_center=center-curl*.11*sin(height*pi)**2
            wisp=max(0.0,1.0-abs(u-wisp_center)/max(.001,width*.42))*smooth(.18,.41,height)*(1-smooth(.74,.94,height))
            plume=max(central,wisp*.65)
            silhouette=smooth(0,.22,plume)*smooth(0,.11,height)*(1-smooth(.90,1.0,height))
            if silhouette < .004:
                continue
            whiteness=smooth(.23,.91,central)*(.95-.72*height)**.72
            embers=smooth(.04,.58,central)
            rgb=mix_rgb((198,43,24),(255,134,35),embers)
            rgb=mix_rgb(rgb,(255,240,158),whiteness)
            if central>.78 and height<.48:
                rgb=mix_rgb(rgb,(255,253,222),smooth(.78,1.0,central)*(1-smooth(.32,.48,height)))
            image.putpixel((x,y),(*rgb,round(255*silhouette)))
    image.save(ROOT/f"{name}.png",optimize=True)

flame("fire_tongue_left", -.88, .14)
flame("fire_tongue_straight", .27, 2.1)
flame("fire_tongue_right", .95, 4.0)
