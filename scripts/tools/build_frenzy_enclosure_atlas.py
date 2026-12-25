"""Original bark mosaic and cut-out fragments for Frenzy Plant enclosure V2.
No canopy asset is included. Bark is a tall UV strip for deformable trunks;
the grain, seams and knots bend in the same continuous mesh as the trunk.
"""
from pathlib import Path
from PIL import Image, ImageDraw
from math import sin,cos,pi
import random
out=Path(__file__).resolve().parents[2]/'assets/effects/frenzy_enclosure'
out.mkdir(parents=True,exist_ok=True)
W,H=128,256
bark=Image.new('RGBA',(W,H));d=ImageDraw.Draw(bark);rnd=random.Random(338)
pal=['#443026','#563925','#6e4b30','#855a38','#a0754a','#b99365','#c5a271']
# Thick interlocking bark plates, seams are tortuous and longitudinal.
for x in range(0,W,7):
    r=rnd.randint(5,13);shift=rnd.uniform(0,2*pi)
    row=[]
    for y in range(0,H+8,8):
        jitter=2.8*sin(y*.043+shift)+1.4*sin(y*.112+shift*2)
        row.append((x+jitter,y))
    right=[(px+r+1.6*sin(yy*.047+shift*3),yy) for px,yy in row]
    d.polygon(row+right[::-1],rnd.choice(pal[1:5]))
    d.line(row,fill=pal[0],width=rnd.choice([1,2,2,3]))
    lit=[(px+2.1,yy) for px,yy in row]
    d.line(lit,fill=rnd.choice(pal[4:6]),width=1)
    for j in range(5):
        y=rnd.randint(2,H-22);v=rnd.randint(3,13)
        px=x+r*.5+sin(y*.057+shift)*2
        d.line([(px,y),(px+1.5,y+v*.35),(px-1,y+v)],fill=rnd.choice(pal[0:5]),width=rnd.choice([1,1,2]))
# Broken cross-grain around irregular knot eyes embedded in the bark.
for x,y,rx,ry in [(25,58,8,20),(92,140,11,25),(58,211,8,16),(109,39,6,12)]:
    for j in range(4):
        rrx=rx*(1-j*.18);rry=ry*(1-j*.17)
        pts=[]
        for i in range(30):
            a=2*pi*i/29;r=1+.08*sin(3*a+j*.8)+.08*cos(5*a)
            pts.append((x+cos(a)*rrx*r,y+sin(a)*rry*r))
        d.polygon(pts,fill=[pal[3],pal[0],pal[4],pal[0]][j])
    d.line([(x-1,y-ry*.42),(x+1,y),(x-2,y+ry*.49)],fill=pal[5],width=1)
# Coarse natural grain fragments add texture without horizontal striping.
for j in range(116):
    x=rnd.randrange(W);y=rnd.randrange(H);h=rnd.randint(1,6)
    d.line([(x,y),(x+rnd.randint(-1,1),y+h)],fill=rnd.choice(pal[1:6]),width=1)
bark.save(out/'bark-grain.png',optimize=True)
S=96;atlas=Image.new('RGBA',(3*S,2*S))
def cell(fn):
    im=Image.new('RGBA',(S,S));fn(ImageDraw.Draw(im));return im
def chip(d):
    d.polygon([(7,64),(22,42),(38,37),(46,14),(63,6),(83,13),(90,26),(79,48),(62,57),(52,83),(35,90),(18,82)],'#493026')
    d.polygon([(12,65),(25,45),(39,40),(50,19),(63,10),(81,18),(86,26),(75,46),(57,54),(49,79),(35,85),(21,80)],'#795032')
    d.polygon([(15,65),(27,49),(41,44),(54,22),(63,14),(77,21),(67,34),(49,43),(44,61),(32,76),(22,76)],'#a3784a')
    d.polygon([(29,77),(44,60),(47,48),(61,40),(78,30),(72,45),(56,56),(44,80)],'#58382b')
    d.line([(18,70),(29,54),(43,47),(57,24),(64,20)],fill='#d1a569',width=2)
    d.line([(24,79),(39,62),(52,47),(68,41)],fill='#433026',width=2)
def dirt(d):
    d.polygon([(5,55),(12,38),(24,33),(35,17),(48,15),(61,20),(72,16),(84,32),(90,46),(86,65),(73,79),(62,83),(49,80),(37,85),(25,73),(13,71)],'#513e2e')
    d.polygon([(9,53),(15,40),(28,35),(37,21),(48,18),(59,24),(71,20),(81,34),(86,45),(80,63),(69,76),(59,79),(49,76),(36,81),(27,70),(15,67)],'#896a48')
    d.polygon([(13,51),(28,40),(41,24),(53,27),(61,31),(77,26),(83,44),(70,48),(60,56),(39,52),(26,59)],'#b69a71')
    d.line([(16,59),(26,63),(36,60),(48,64),(57,77)],fill='#634c36',width=2)
    d.polygon([(23,34),(25,31),(30,29),(34,33),(30,37)],'#d0b084')
def leaf(d):
    d.polygon([(4,79),(14,64),(15,44),(30,25),(46,18),(62,6),(87,3),(92,8),(88,20),(85,41),(70,63),(51,82),(27,87),(21,83),(8,88)],'#3f6942')
    d.polygon([(17,76),(20,45),(34,29),(49,22),(63,11),(87,7),(86,26),(81,42),(67,59),(48,77),(28,83),(20,80)],'#7eb450')
    d.polygon([(24,68),(26,43),(40,32),(61,21),(84,12),(70,35),(54,50),(37,65)],'#badb72')
    d.line([(8,85),(34,63),(54,46),(76,20),(87,8)],fill='#f3e6a1',width=2)
    for x,y in [(34,63),(51,48),(66,33)]:
        d.line([(x,y),(x-1,y-9),(x+3,y-16)],fill='#afd470',width=1)
        d.line([(x,y),(x+12,y),(x+18,y-5)],fill='#518e4a',width=2)
def mote(d):
    d.polygon([(47,3),(53,29),(64,39),(91,47),(65,54),(55,64),(48,93),(40,65),(29,55),(4,48),(30,40),(41,30)],(117,173,67,196))
    d.polygon([(47,11),(51,35),(62,43),(80,47),(62,52),(51,62),(48,80),(43,61),(34,51),(16,48),(33,44),(43,35)],'#e3ec91')
    d.polygon([(48,24),(51,43),(68,47),(51,51),(48,69),(45,52),(27,48),(44,45)],'#fff7c8')
def dust(d):
    r=random.Random(22)
    for j in range(23):
        x=r.randint(18,78);y=r.randint(30,78);w=r.randint(5,15);h=r.randint(5,11)
        pts=[(x+cos(i*pi/5)*w*(.75+.25*r.random()),y+sin(i*pi/5)*h*(.8+.2*r.random())) for i in range(10)]
        d.polygon(pts,r.choice([(81,62,44,110),(151,118,78,148),(196,161,105,165),(226,197,145,124)]))
def seed(d):
    # Living leaf motif over a forked wooden rune, useful in sigils.
    d.polygon([(44,91),(39,70),(34,54),(17,39),(8,16),(24,22),(38,30),(43,53),(42,21),(48,4),(54,21),(55,50),(67,28),(89,15),(83,34),(73,52),(57,69),(51,91)],(76,145,72,200))
    d.line([(47,89),(47,18)],fill='#d4eb86',width=3)
    d.line([(47,71),(34,54),(19,35),(12,22)],fill='#c6ea86',width=3)
    d.line([(48,72),(60,57),(76,34),(84,22)],fill='#c6ea86',width=3)
    d.polygon([(13,24),(28,31),(37,48),(23,43)],'#b2db68');d.polygon([(80,25),(65,34),(59,50),(73,43)],'#a2d565')
for i,fn in enumerate([chip,dirt,leaf,mote,dust,seed]):atlas.paste(cell(fn),((i%3)*S,(i//3)*S))
atlas.save(out/'motifs.png',optimize=True)
