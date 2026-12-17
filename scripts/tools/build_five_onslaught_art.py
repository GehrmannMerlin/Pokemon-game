"""Build the original transparent sprites for the Stone Edge / Outrage VFX set.

Run with Python 3 + Pillow. Shapes are hand laid out; plasma and mineral
grain are generated arithmetically. No upstream sprites are copied.
"""
from pathlib import Path
import argparse
import math
import random

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
S = 3


def facets(size, paths):
    image = Image.new("RGBA", (size * S, size * S))
    pen = ImageDraw.Draw(image)
    for color, vertices in paths:
        pen.polygon([(round(x * S), round(y * S)) for x, y in vertices], fill=color)
    return image


def stone_blade():
    shape = [(0, [(18,109),(22,79),(35,68),(38,53),(86,8),(101,12),(91,34),(93,54),
                 (67,77),(55,103),(42,118),(25,116)]),
             (1, [(18,109),(22,79),(37,67),(46,80),(41,106),(42,118),(25,116)]),
             (2, [(35,68),(38,53),(86,8),(101,12),(80,48),(56,73),(46,80)]),
             (3, [(101,12),(91,34),(93,54),(67,77),(55,103),(42,118),(41,106),(56,73),(80,48)]),
             (4, [(26,94),(22,79),(36,68),(46,80),(41,95),(31,89)]),
             (5, [(39,54),(87,9),(99,12),(82,27),(51,53),(42,62)]),
             (6, [(89,26),(82,46),(56,73),(51,90),(48,91),(54,70),(74,55)]),
             (7, [(72,61),(81,58),(73,72),(61,81),(55,103),(50,107),(57,83),(57,74)]),
             (8, [(48,57),(60,43),(58,51),(52,57),(49,69),(46,72)]),
             (9, [(34,76),(42,80),(39,84),(31,80)]),
             (10, [(41,105),(46,92),(48,90),(46,102),(42,112)]),
             (11, [(67,54),(76,41),(87,29),(71,51)]),
             (1, [(74,75),(77,66),(86,60),(82,69)]),
             (6, [(26,104),(30,97),(32,97),(29,108)]),
             (10, [(54,73),(62,66),(59,71),(54,76)])]
    palette = ["#292329", "#514749", "#9b8b76", "#5e554f", "#72645b", "#c0a888",
               "#b19b82", "#453e41", "#726052", "#c3a788", "#7a6f6a", "#e3c8a3"]
    return facets(128, [(palette[i], v) for i, v in shape])


def cobble(n):
    """Three rounded boulders with lumped outlines and weathered strata."""
    rng = random.Random(31021 + n * 131)
    side = 144 * S
    outlines = [
        [(16,39),(31,19),(58,12),(85,11),(112,22),(129,42),(135,64),
         (133,88),(122,111),(98,128),(71,132),(42,123),(21,111),(9,89),(8,64)],
        [(15,46),(37,24),(58,15),(86,9),(110,16),(127,39),(137,63),
         (132,91),(112,118),(90,133),(67,134),(43,127),(20,108),(8,86),(7,65)],
        [(10,60),(21,38),(39,19),(62,12),(85,13),(105,19),(126,35),
         (134,57),(134,78),(125,99),(111,116),(89,130),(61,132),
         (39,122),(18,109),(9,86)],
    ]
    pts = outlines[n]
    outline = []
    # Smooth convex shoulders and visibly unequal worn edges, rather than
    # a pure circle or a regular faceted gemstone outline.
    for i, p1 in enumerate(pts):
        p0, p2, p3 = pts[i-1], pts[(i+1)%len(pts)], pts[(i+2)%len(pts)]
        for step in range(7):
            t = step/7
            h00, h10 = 2*t**3-3*t**2+1, t**3-2*t**2+t
            h01, h11 = -2*t**3+3*t**2, t**3-t**2
            outline.append(tuple(round(S*(h00*p1[k]+h10*(p2[k]-p0[k])*.41
                                          +h01*p2[k]+h11*(p3[k]-p1[k])*.41)) for k in (0,1)))
    mask = Image.new("L", (side, side))
    ImageDraw.Draw(mask).polygon(outline, fill=255)
    facets_map = Image.new("L",(side,side),128)
    fpen = ImageDraw.Draw(facets_map)
    face_layout = [
        (13,[(15,47),(40,20),(77,15),(101,27),(91,43),(70,50),(47,64),(22,59)]),
        (6,[(22,59),(47,64),(70,50),(91,43),(104,53),(97,68),(69,77),(45,84),(19,80)]),
        (-7,[(91,43),(101,27),(118,27),(134,48),(140,72),(122,79),(97,68),(104,53)]),
        (4,[(19,80),(45,84),(69,77),(97,68),(104,80),(101,89),(76,103),(43,105),(14,100)]),
        (-3,[(43,105),(76,103),(101,89),(122,91),(129,109),(96,132),(61,136),(30,124)]),
        (-12,[(122,79),(140,72),(143,94),(129,109),(122,91),(101,89),(104,80),(97,68)]),
    ]
    for shade, path in face_layout:
        polygon = [(round((x+(cy-70)*.045*(n-1))*S), round((cy+(x-70)*.04*(n-1))*S))
                   for x, cy in path]
        fpen.polygon(polygon, fill=128+shade)
    image = Image.new("RGBA",(side,side))
    mp, fp, px = mask.load(), facets_map.load(), image.load()
    base = [(133,113,94),(126,110,91),(137,118,97)][n]
    phi = (.1, 1.6, 3.2)[n]
    for y in range(side):
        sy = (y/S-71)/61
        for x in range(side):
            if mp[x,y] == 0:
                continue
            sx = (x/S-72)/65
            facing = math.sqrt(max(0, 1-sx*sx-sy*sy))
            light = 35.0*facing - 15.5*sx - 18.2*sy - 11.2
            # Layered sediment follows one uplift direction and is locally
            # offset across facets. Weathering fades the bands in and out.
            bend = .080*math.sin(sx*2.8+phi) + .055*math.sin(sx*6.4+sy*2.1)
            stratum = sy + .28*sx + bend + n*.062
            short = (1.7*math.sin(stratum*73+phi)+1.25*math.sin(stratum*110+1.2))
            veins = (max(0.0, math.sin(stratum*30+phi))**9*6.2-
                     max(0.0,math.sin(stratum*30+phi+.31))**8*4.5)
            wear = (math.sin(x*.035+y*.018+phi)*math.sin(y*.049-x*.027)*3.5+
                    math.cos(x*.082-y*.012)*math.cos(y*.035+x*.054)*2.4)
            shade = light + fp[x,y]-128 + veins + short + wear + rng.uniform(-4.6,4.6)
            edge = 1.0 if mp[max(0,x-S),y] and mp[min(side-1,x+S),y] and mp[x,max(0,y-S)] and mp[x,min(side-1,y+S)] else .77
            rgb = tuple(max(0,min(255,round((base[i]+shade*(1-.08*i))*edge))) for i in range(3))
            px[x,y] = (*rgb,255)
    return image

def flight_stone(n):
    """Three quarried-looking boulders; hand-cut profiles and large fracture planes."""
    rng = random.Random(31021 + n * 131)
    side = 144 * S
    hulls = [
        # Wide broken shoulder with a shallow notch and a wedge-shaped base.
        [(11,31),(28,17),(40,20),(64,16),(81,30),(99,30),(129,44),
         (138,64),(130,72),(141,82),(134,99),(117,110),(116,120),
         (100,126),(78,124),(62,132),(42,127),(24,128),(22,108),
         (14,99),(7,74)],
        # Tall lean, abrupt top cleavage, and a missing bite in the left wall.
        [(14,51),(33,24),(52,10),(75,8),(92,15),(108,12),(120,22),
         (126,44),(122,53),(134,67),(137,97),(127,118),(113,132),
         (85,137),(56,129),(35,114),(20,109),(11,95),(15,81),(7,73)],
        # Narrow, flat slab with the bottom corner torn off.
        [(5,74),(17,55),(29,51),(34,42),(66,30),(92,27),(102,31),
         (117,28),(131,40),(140,57),(134,63),(141,70),(130,91),
         (112,103),(96,109),(81,110),(70,118),(43,112),(20,102),
         (23,95),(9,89)],
    ]
    surfaces = [
        [
            (23,[(0,52),(32,19),(63,13),(84,16),(88,24),(111,25),(130,44),
                 (105,48),(97,46),(84,57),(66,55),(51,65),(37,62),(27,69)]),
            (2,[(0,52),(27,69),(37,62),(51,65),(66,55),(84,57),(97,46),
                (105,48),(107,73),(92,81),(89,90),(71,102),(55,107),
                (41,99),(26,101),(7,90)]),
            (-27,[(105,48),(129,44),(143,66),(142,111),(112,133),(64,142),
                  (41,125),(41,99),(55,107),(71,102),(89,90),(92,81),(107,73)]),
            (-12,[(2,85),(26,101),(41,99),(41,125),(11,117)]),
            (-19,[(90,91),(116,85),(132,89),(119,109),(92,125),(65,129),
                  (74,111)]),
            (11,[(23,44),(41,29),(63,23),(70,25),(59,31),(46,33),(40,39),(21,51)]),
        ],
        [
            (21,[(4,58),(33,22),(53,7),(98,7),(113,17),(119,28),
                 (98,42),(82,42),(72,52),(56,49),(46,63),(21,71)]),
            (-15,[(0,59),(21,71),(46,63),(56,49),(69,55),(65,74),(59,81),
                  (62,100),(53,130),(18,115),(2,110)]),
            (0,[(56,49),(72,52),(82,42),(98,42),(119,28),(132,48),(123,60),
                (121,77),(106,83),(95,80),(83,96),(62,100),(59,81),(65,74),(69,55)]),
            (-29,[(137,54),(143,101),(130,137),(92,144),(49,135),(62,100),
                  (83,96),(95,80),(106,83),(121,77),(123,60)]),
            (-12,[(83,96),(95,80),(106,83),(113,94),(102,114),(70,120),(62,113)]),
            (14,[(38,23),(52,14),(71,13),(76,16),(63,20),(51,19),(32,34),(36,25)]),
        ],
        [
            (25,[(5,72),(27,51),(39,40),(94,25),(117,26),(139,42),(136,55),
                 (123,62),(108,58),(96,66),(83,68),(71,78),(51,75),(40,84),(17,82)]),
            (-6,[(0,72),(17,82),(40,84),(51,75),(71,78),(83,68),(96,66),
                 (108,58),(123,62),(134,55),(143,58),(145,81),(126,87),(107,87),
                 (96,96),(77,92),(60,103),(40,96),(29,100),(10,96)]),
            (-30,[(0,90),(29,100),(40,96),(60,103),(77,92),(96,96),(107,87),
                  (126,87),(145,81),(144,114),(124,121),(64,132),(37,115),(0,107)]),
            (12,[(31,56),(50,47),(64,46),(75,40),(98,37),(92,44),
                 (72,49),(58,56),(41,59),(33,63),(21,65)]),
            (-11,[(63,85),(83,80),(84,74),(108,67),(122,69),(116,74),
                   (102,77),(90,87),(76,86),(63,94),(47,91)]),
        ],
    ]
    faults = [
        [[(22,66),(31,70),(43,62),(53,65),(61,59),(67,57),(81,59),(88,53),(95,52)],
         [(60,60),(54,72),(58,79),(55,86),(59,94),(53,103)],
         [(109,72),(100,84),(102,91),(92,104),(89,112),(78,117)],
         [(36,40),(42,38),(47,39),(55,33),(65,33)]],
        [[(50,22),(60,27),(61,38),(68,43),(66,51),(71,58),(66,72),(59,77)],
         [(65,51),(54,52),(47,62),(38,63),(29,69)],
         [(62,100),(71,100),(81,94),(84,86),(96,82),(108,83),(115,75)],
         [(77,104),(83,107),(89,106),(87,117),(97,123)]],
        [[(18,83),(33,81),(42,84),(51,76),(71,78),(81,70),(94,67),(104,62),(109,58),(122,61)],
         [(71,77),(69,85),(58,90),(55,98),(42,104),(38,103)],
         [(79,96),(96,98),(107,89),(122,88),(129,81)],
         [(40,62),(56,58),(68,58),(77,52),(97,51)]],
    ]
    def scale_path(path):
        return [(round(x*S),round(y*S)) for x,y in path]

    mask = Image.new("L", (side,side))
    ImageDraw.Draw(mask).polygon(scale_path(hulls[n]), fill=255)
    face = Image.new("L", (side,side),128)
    fpen = ImageDraw.Draw(face)
    for tint, path in surfaces[n]:
        fpen.polygon(scale_path(path),fill=128+tint)
    cracks = Image.new("L",(side,side),128)
    cpen = ImageDraw.Draw(cracks)
    for i, path in enumerate(faults[n]):
        width = (3.5,2,2.8,1.4)[i]
        cpen.line(scale_path([(x+.4,y+1.4) for x,y in path]), fill=(165,157,163,154)[i],
                  width=round((width+1.55)*S),joint="curve")
        cpen.line(scale_path(path),fill=(80,95,93,99)[i],
                  width=round(width*S),joint="curve")
    image = Image.new("RGBA",(side,side))
    mp, fp, cp, px = mask.load(), face.load(), cracks.load(), image.load()
    base = [(140,116,92),(126,114,96),(143,116,89)][n]
    phi = (.33,1.31,2.47)[n]
    for y in range(side):
        v = (y/S-72)/64
        for x in range(side):
            if mp[x,y] == 0:
                continue
            u = (x/S-72)/64
            fold = v+.35*u+.080*math.sin(u*3.4+phi)+.047*math.sin(u*7.1)
            # Broad mineral mottling remains visible at actual 39px battle
            # resolution; fine grains are only a secondary overlay.
            mottles = (math.sin(u*12.4-v*4.4+phi)*math.cos(v*11.5+u*6.8)*9.7+
                       math.sin(v*21.3+u*18.4)*math.cos(u*14.7-v*8.1+phi)*6.1)
            strata = (2.7*math.cos(fold*70)+max(0.0, math.sin(fold*31+phi))**8*8.7
                      -max(0.0,math.sin(fold*31+phi+.33))**8*7.2)
            edge = .86 if not (mp[max(0,x-S),y] and mp[min(side-1,x+S),y]
                               and mp[x,max(0,y-S)] and mp[x,min(side-1,y+S)]) else 1
            shade = fp[x,y]-128+cp[x,y]-128 + mottles+strata - 9*u-7*v+rng.uniform(-5,5)
            rgb = tuple(max(0,min(255,round((base[i]+shade*(1-.075*i))*edge))) for i in range(3))
            px[x,y] = (*rgb,255)
    return image


def scales():
    return facets(64, [
        ("#431424",[(6,32),(21,21),(31,9),(51,17),(59,28),(51,43),(33,52),(24,47)]),
        ("#99193d",[(9,32),(24,24),(32,12),(50,19),(57,28),(39,31),(26,45)]),
        ("#e44456",[(24,24),(32,12),(50,19),(45,23),(33,19),(27,28),(9,32)]),
        ("#c22b49",[(57,28),(49,41),(33,50),(26,45),(39,31)]),
        ("#611530",[(33,50),(38,40),(51,35),(49,42)]),
        ("#ff966c",[(31,13),(49,19),(38,19),(33,17),(26,26)]),
        ("#ff624d",[(19,33),(32,27),(39,28),(26,36),(22,37)]),
        ("#efada1",[(42,21),(48,21),(53,25),(48,24)]),
    ])


def zap_core():
    size = 112 * S
    image = Image.new("RGBA", (size,size))
    pix = image.load()
    colors = [(0.0,(255,255,242)),(.26,(183,244,255)),(.57,(57,159,255)),(.77,(54,99,229)),(.90,(111,220,255)),(1.0,(236,253,255))]
    for y in range(size):
        for x in range(size):
            u = (x + .5 - size / 2) / (42 * S)
            v = (y + .5 - size / 2) / (42 * S)
            q = math.atan2(v,u)
            r = math.hypot(u,v) / (1 + .012 * math.sin(13*q) + .02 * math.cos(7*q))
            if r >= 1.28:
                continue
            if r > 1:
                alpha = round(120 * (max(0,1 - (r - 1)/.28) ** 2))
                pix[x,y] = (29,105,255,alpha)
                continue
            n = math.sin(q*7 + r*13)+math.cos(q*9-r*14)+math.sin((v-u)*9.0)
            k = max(0,min(1,r + n * .046 * (1-r) - .07*(1-r)*u))
            for (a, c1), (b, c2) in zip(colors,colors[1:]):
                if k <= b:
                    f = (k - a) / (b - a)
                    pix[x,y] = tuple(round(m*(1-f)+n2*f) for m,n2 in zip(c1,c2)) + (253,)
                    break
    return image


def fx_seed(tone):
    bright, mid, shade = {
        "plasma": ("#fff0c1","#ffac4f","#c34937"),
        "ice": ("#eaffff","#68deff","#3688cd"),
        "spark": ("#fffacf","#f8e46e","#e8a629")
    }[tone]
    s = ([(30,5),(42,14),(43,27),(34,50),(23,46),(14,33),(14,19)] if tone == "ice"
         else [(29,4),(41,18),(50,22),(38,36),(40,46),(27,53),(16,46),(13,34),(9,26),(22,17)])
    return facets(58, [(shade,s),
                       (mid,[(29,7),(39,19),(42,25),(34,34),(35,44),(26,48),(16,36),(17,23)]),
                       (bright,[(32,14),(33,24),(31,26),(33,32),(27,42),(25,30),(20,32),(23,23)]),
                       ("#fffded",[(28,19),(29,26),(25,31),(24,28)])])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=ROOT/"assets/art/vfx/five_onslaught")
    out = parser.parse_args().out
    out.mkdir(parents=True, exist_ok=True)
    assets = {"shale_blade":stone_blade(),"wrath_scale":scales(),"cannon_nucleus":zap_core()}
    assets.update({f"round_cobble_{n}":cobble(n) for n in range(3)})
    assets.update({f"flight_stone_{n}":flight_stone(n) for n in range(3)})
    assets.update({f"tri_{tone}":fx_seed(tone) for tone in ("plasma","ice","spark")})
    for name, im in assets.items():
        im.resize((im.width//S,im.height//S),Image.Resampling.LANCZOS).save(out/f"{name}.png",optimize=True)


if __name__ == "__main__":
    main()
