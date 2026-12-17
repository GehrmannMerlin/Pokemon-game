"""Original transparency assets for Hyper Voice, Razor Shell, Sky Attack, and Wild Charge."""
from math import exp, hypot
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "assets/art/vfx/four_attacks"
OUT.mkdir(parents=True, exist_ok=True)


def glow(name, inner, outer):
    res = 96
    img = Image.new("RGBA", (res,res))
    for y in range(res):
        for x in range(res):
            r = hypot((x+.5)/res-.5,(y+.5)/res-.5)*2
            blend = min(1,max(0.0,r*1.58))
            rgb = tuple(round((1-blend)*a+blend*b) for a,b in zip(inner,outer))
            alpha = (.66 * exp(-r*r/.18) + .24 * exp(-r*r/.027)) * min(1,max(0,(1-r)*24))
            img.putpixel((x,y),(*rgb,round(255*alpha)))
    img.save(OUT/f"{name}.png",optimize=True)


def polygon_art(name, size, layers):
    aa=4
    img = Image.new("RGBA",(size*aa,size*aa))
    draw=ImageDraw.Draw(img)
    for p,color in layers:
        draw.polygon([(round(x*aa),round(y*aa)) for x,y in p],fill=color)
    img.resize((size,size),Image.Resampling.LANCZOS).save(OUT/f"{name}.png",optimize=True)


def conch():
    polygon_art("conch_blade",96,[
        ([(6,51),(5,42),(15,37),(18,28),(32,29),(39,23),(49,28),(60,20),(71,24),(91,21),(84,32),(81,40),(68,56),(52,63),(35,64),(22,59),(12,61)],"#416785"),
        ([(7,48),(12,42),(21,40),(25,34),(39,34),(41,29),(50,33),(63,25),(73,27),(90,22),(82,36),(68,50),(55,56),(38,61),(24,55),(13,58)],"#a8bfdc"),
        ([(23,38),(35,34),(41,31),(53,34),(63,27),(73,29),(89,23),(84,33),(74,43),(64,49),(53,52),(39,56),(32,50)],"#f9f3ee"),
        ([(18,48),(27,45),(31,52),(36,55),(28,54),(22,53),(15,56),(11,51)],"#7793b4"),
        ([(34,35),(39,36),(46,42),(48,47),(46,47),(41,43)],"#cfcee7"),
        ([(46,34),(50,34),(59,38),(60,43),(58,45),(56,40)],"#c8c7e4"),
        ([(60,30),(64,28),(72,34),(73,38),(70,39),(68,35)],"#e8d4e4"),
        ([(30,42),(43,48),(56,46),(68,41),(75,38),(68,46),(55,53),(43,55),(36,52)],"#e7dcef"),
        ([(53,34),(62,29),(72,31),(87,24),(84,29),(72,35),(64,35)],"#fffdf5"),
        ([(8,49),(12,50),(17,47),(21,48),(15,53),(11,54)],"#c7ebee"),
        ([(76,29),(83,24),(90,23),(87,27),(80,30)],"#ffffff"),
    ])


def feather():
    polygon_art("gold_indigo_feather",88,[
        ([(43,5),(51,13),(51,24),(63,21),(65,39),(58,55),(50,70),(28,83),(31,69),(23,65),(24,47),(27,28),(32,15)],"#45386c"),
        ([(44,7),(49,15),(46,29),(60,26),(60,40),(53,55),(43,67),(31,80),(35,64),(28,59),(28,47),(30,29),(34,17)],"#bb783c"),
        ([(43,10),(47,17),(43,34),(56,31),(55,40),(49,51),(39,59),(40,64),(34,72),(32,60),(31,51),(32,38),(35,24)],"#f2ad46"),
        ([(41,16),(44,20),(40,38),(52,35),(50,45),(42,50),(37,56),(37,65),(35,53),(34,44),(36,30)],"#fed27c"),
        ([(44,13),(45,21),(41,34),(40,45),(36,65),(30,79),(33,66),(37,44),(40,31)],"#fff6bc"),
        ([(39,39),(48,38),(45,42),(40,47),(36,50)],"#ffe59a"),
        ([(28,53),(30,62),(35,62),(31,66),(28,63)],"#75669a"),
    ])


if __name__=="__main__":
    glow("air_glow",(255,253,240),(206,232,245))
    glow("storm_glow",(255,253,248),(121,182,255))
    conch()
    feather()
