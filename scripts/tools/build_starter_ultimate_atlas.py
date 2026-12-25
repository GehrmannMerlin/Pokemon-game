"""Original hand-shaped/seeded 128px motifs for the three starter ultimates.
Alpha-padded atlas; crown species, fire tongues, curling foam and debris use
separate color/shape logic. No imported picture or external asset."""
from pathlib import Path
from PIL import Image,ImageDraw
from math import sin,cos,pi,sqrt
import random
S=128
atlas=Image.new("RGBA",(4*S,3*S))
def canvas(fn):
    im=Image.new('RGBA',(S,S));fn(ImageDraw.Draw(im));return im
def polyellipse(x,y,rx,ry,seed,steps=20):
    r=random.Random(seed);return [(x+cos(i*2*pi/steps)*rx*(.84+.22*r.random()),y+sin(i*2*pi/steps)*ry*(.85+.21*r.random())) for i in range(steps)]
def canopy(d,kind):
    # Clouds of differently sized, leafy boughs, with inner shadows and
    # hand-sized angular leaf silhouettes nested within their silhouettes.
    rnd=random.Random(145+kind)
    positions=[(63,69,38,27),(39,63,28,22),(88,62,30,25),(63,42,30,27),(29,43,23,21),(97,38,24,23),(54,23,28,17),(83,24,25,16)]
    if kind==1:positions=[(60,67,34,28),(33,65,25,21),(90,68,24,26),(51,44,30,26),(79,43,29,24),(66,20,26,16),(28,38,20,20),(98,31,21,17)]
    if kind==2:positions=[(62,70,44,24),(30,57,23,27),(94,53,26,25),(49,34,25,25),(78,35,23,27),(64,21,21,14)]
    deep=['#335a38','#3b6036','#3d663c'][kind];dark=['#476c3d','#517444','#46763f'][kind]
    mid=['#668a4d','#6d934f','#59984e'][kind]; light=['#93b85f','#9bbe69','#87bd63'][kind]
    hi=['#d2db89','#e0dda0','#c6df85'][kind]
    for i,(x,y,rx,ry) in enumerate(positions):
        pts=polyellipse(x,y,rx+2,ry+2,i+34)
        d.polygon(pts,deep)
        d.polygon(polyellipse(x-2,y-3,rx*.94,ry*.93,i+70),dark)
        d.polygon(polyellipse(x-4,y-5,rx*.77,ry*.76,i+18),mid)
        # Impasto facets within branch envelope. Each leaf pointed,
        # lobes build a leafy perimeter instead of a faceted green ball.
        for j in range(26):
            a=rnd.uniform(0,2*pi);r=sqrt(rnd.random())*.86
            px=x+cos(a)*rx*r;py=y+sin(a)*ry*r
            le=rnd.uniform(3.5,7);w=rnd.uniform(1.6,3.5)
            theta=-.8+a*.37+rnd.uniform(-.9,.9)
            v=(cos(theta),sin(theta));n=(-v[1],v[0])
            points=[(px-v[0]*le,py-v[1]*le),(px+n[0]*w-v[0]*1.4,py+n[1]*w-v[1]*1.4),(px+v[0]*le,py+v[1]*le),(px-n[0]*w,py-n[1]*w)]
            d.polygon(points,rnd.choice([dark,mid,mid,light,light,hi]) if py<y else rnd.choice([deep,dark,mid,mid,light]))
            if j%4==0:d.line([points[0],points[2]],fill=light,width=1)
    # Rich tiny edge leaves with re-entrant silhouette, no straight silhouette.
    for i,(x,y,rx,ry) in enumerate(positions):
        for j in range(5):
            t=rnd.uniform(pi,2*pi); px=x+cos(t)*rx*.92;py=y+sin(t)*ry*.94
            d.polygon([(px-3,py),(px-2,py-3),(px+1,py-5),(px+5,py-2),(px+3,py+1)],rnd.choice([mid,light,hi]))
def leaf(d):
    d.polygon([(8,111),(23,93),(20,72),(36,43),(66,19),(101,8),(119,4),(112,23),(108,54),(88,81),(52,105),(33,108)],'#3c6542')
    d.polygon([(25,97),(28,72),(43,44),(65,25),(102,11),(113,9),(104,35),(103,54),(83,78),(51,99),(32,102)],'#8fbb63')
    d.polygon([(32,86),(39,60),(58,39),(83,25),(107,12),(87,40),(56,64)],'#bbd67d')
    d.line([(13,108),(47,75),(76,47),(104,13)],fill='#e6e3a4',width=2)
    for x,y in [(47,75),(60,61),(76,47)]:d.line([(x,y),(x-2,y-9),(x+2,y-16)],fill='#c8db89',width=1)
def bark(d):
    d.polygon([(8,95),(29,46),(49,18),(71,9),(109,16),(122,28),(101,53),(74,56),(61,88),(39,110),(19,122)],'#563f2d')
    d.polygon([(11,92),(34,47),(50,23),(70,12),(104,19),(116,29),(99,46),(68,55),(57,85),(35,106),(17,115)],'#a47a49')
    d.polygon([(15,91),(39,47),(51,27),(69,17),(93,22),(81,35),(60,49),(52,68),(35,89)],'#cfa770')
    d.line([(18,107),(39,83),(55,55),(75,44),(95,37)],fill='#69482d',width=3);d.line([(31,82),(44,56),(58,41)],fill='#6c5032',width=2)
    d.polygon([(64,55),(76,49),(88,56),(76,67),(68,65)],'#795c3d');d.line([(67,56),(76,54),(80,59),(75,63)],fill='#d2a66a',width=1)
def flame(d,kind):
    # Low copper shadows, luminous mid flame, irregular bent outer tongues.
    # Hand-drawn sampled Bézier silhouettes produce flowing shapes instead of triangles.
    def shape(path,fill):
        points=[]
        q=path[0]
        for ctrl1,ctrl2,end in path[1:]:
            for i in range(12):
                t=i/12;u=1-t
                points.append((u*u*u*q[0]+3*u*u*t*ctrl1[0]+3*u*t*t*ctrl2[0]+t*t*t*end[0],u*u*u*q[1]+3*u*u*t*ctrl1[1]+3*u*t*t*ctrl2[1]+t*t*t*end[1]))
            q=end
        points.append(q);d.polygon(points,fill)
    if kind==0:
        outer=[(36,121),((3,101),(1,82),(12,63)),((19,50),(19,41),(17,35)),((35,41),(39,55),(37,63)),((47,36),(42,18),(75,4)),((63,36),(79,45),(74,62)),((89,42),(102,41),(117,41)),((104,60),(116,70),(121,83)),((124,104),(93,122),(75,123)),((58,123),(46,125),(36,121))]
    else:
        outer=[(21,111),((0,91),(14,76),(19,58)),((40,47),(47,34),(43,18)),((53,28),(64,40),(59,56)),((78,37),(100,14),(114,5)),((106,31),(94,48),(91,67)),((100,61),(115,68),(122,75)),((112,91),(108,112),(82,120)),((54,121),(29,125),(21,111))]
    shape(outer,'#a43c2b')
    shape([(31,115),((9,95),(15,78),(22,66)),((29,71),(40,77),(46,69)),((52,50),(48,31),(70 if kind==0 else 97,15)),((65,45),(84,47),(79,71)),((91,51),(101,48),(105,49)),((102,72),(119,84),(114,93)),((104,113),(80,119),(62,119)),((49,119),(39,119),(31,115))],'#e86b32')
    shape([(39,112),((27,99),(31,84),(43,78)),((56,69),(55,49),(68 if kind==0 else 88,39)),((66,62),(83,74),(83,86)),((92,77),(103,74),(106,83)),((111,103),(90,112),(77,116)),((61,116),(49,119),(39,112))],'#ffab45')
    shape([(52,113),((46,101),(53,94),(62,87)),((70,77),(71,69),(73,63)),((77,80),(89,84),(91,96)),((87,109),(78,115),(65,116)),((60,116),(55,115),(52,113))],'#fff0ae')
    rnd=random.Random(42+kind)
    for i in range(13):
        x=rnd.randint(30,98);y=rnd.randint(76,111);d.line([(x,y),(x+rnd.randint(1,5),y-rnd.randint(2,7))],fill='#ffd577',width=1)
def ember(d):
    d.polygon([(9,111),(21,80),(50,49),(74,24),(118,3),(91,36),(105,30),(96,56),(68,78),(39,110),(25,122)],'#b8532e');d.polygon([(20,104),(39,69),(59,46),(104,9),(78,42),(88,40),(82,55),(59,76),(33,110)],'#ff9b48');d.polygon([(31,96),(58,57),(76,42),(62,65),(48,79)],'#fff3bb')
def foam(d):
    # Cutaway turbulent curl with turbulent flecks through a translucent edge.
    rnd=random.Random(171)
    pts=[(4,78),(13,57),(21,47),(26,28),(44,18),(52,8),(66,5),(79,13),(83,25),(103,26),(117,41),(122,61),(113,73),(102,63),(93,48),(84,49),(80,37),(69,36),(62,22),(51,25),(45,42),(35,46),(31,62),(19,63),(13,81)]
    d.polygon(pts,(60,151,194,210))
    d.polygon([(7,72),(19,54),(28,47),(32,29),(48,22),(55,12),(65,8),(77,16),(81,30),(100,29),(112,42),(119,58),(112,66),(100,55),(95,43),(83,44),(76,34),(67,31),(62,20),(53,22),(44,37),(38,43),(31,56),(19,59)],'#b1e0e9')
    d.polygon([(14,61),(25,50),(32,43),(36,28),(49,25),(57,13),(66,12),(77,20),(82,32),(97,32),(109,42),(115,55),(108,51),(96,39),(82,38),(71,30),(63,20),(55,24),(44,38),(31,49),(22,58)],'#eefbef')
    for j in range(39):
        x=rnd.randint(14,114);y=rnd.randint(25,74)
        if ((x-64)/50)**2+((y-37)/40)**2<.95:d.ellipse((x,y,x+rnd.randint(1,4),y+rnd.randint(1,3)),fill=(225,248,243,rnd.randint(80,180)))
def drop(d):
    d.polygon([(63,4),(70,34),(94,67),(99,82),(88,105),(75,118),(48,123),(28,112),(20,94),(21,76),(44,45)],(38,103,158,208))
    d.polygon([(63,9),(67,39),(90,68),(93,81),(82,99),(64,112),(45,106),(31,91),(33,76),(51,47)],(113,203,225,235))
    d.polygon([(53,48),(43,66),(40,79),(44,91),(36,84),(36,74)],'#eafaee');d.line([(58,111),(78,101),(87,86)],fill='#65b5d7',width=3)
def spray(d):
    rng=random.Random(81)
    for j in range(40):
        a=rng.uniform(-1.1,1.1);r=rng.uniform(0.18,1.0)
        x=12+104*r*cos(a);y=64+55*r*sin(a)
        k=rng.randint(1,7)
        d.polygon([(x-k,y),(x,y-k),(x+2*k,y),(x,y+k)],rng.choice([(112,207,234,162),(191,240,250,202),(246,255,244,243)]))
def dust(d):
    rng=random.Random(181)
    for j in range(17):
        x=rng.randint(22,108);y=rng.randint(38,96);r=rng.randint(7,17)
        d.polygon(polyellipse(x,y,r,r*.66,j+224,11),rng.choice([(123,86,60,116),(167,124,81,146),(209,170,120,144),(238,203,155,106)]))
def flash(d):
    d.polygon([(3,69),(42,59),(24,36),(50,44),(63,4),(69,45),(106,20),(86,53),(123,59),(85,69),(112,97),(74,82),(63,123),(53,81),(25,110),(37,78)],(207,143,61,213))
    d.polygon([(14,68),(50,57),(37,45),(55,51),(63,13),(66,53),(96,34),(78,54),(113,59),(77,66),(98,89),(70,75),(63,112),(57,75),(34,98),(48,73)],'#fff1b8')
    d.polygon([(33,65),(56,57),(45,51),(58,54),(63,26),(65,54),(79,46),(70,57),(95,60),(71,65),(81,77),(67,70),(63,96),(60,70),(44,83),(55,67)],'#fffde9')
for i,f in enumerate([lambda d:canopy(d,0),lambda d:canopy(d,1),lambda d:canopy(d,2),leaf,bark,lambda d:flame(d,0),lambda d:flame(d,1),ember,foam,drop,spray,dust]):
    atlas.paste(canvas(f),((i%4)*S,i//4*S))
out=Path(__file__).resolve().parents[2]/'assets/effects/starter_ultimates/motifs.png';out.parent.mkdir(parents=True,exist_ok=True);atlas.save(out,optimize=True)
