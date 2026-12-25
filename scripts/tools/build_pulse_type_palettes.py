"""Recolor only the three 波动 atlases. Geometry, alpha, frame layout unchanged.
Run from project root with Pillow. Legacy source atlas is intentionally retained
for existing non-pulse placeholder moves until their own art is implemented.
"""
from PIL import Image
from pathlib import Path
from bisect import bisect_right

ROOT = Path(__file__).resolve().parents[2] / 'assets/pokemon/vfx'
PALETTES = {
    'dark': ('dark', [(0,'100d15'),(45,'241d2c'),(70,'38283e'),(115,'694c73'),(175,'b38ec0'),(235,'e4c8ee'),(255,'faf3ff')]),
    'dragon': ('dark', [(0,'10163e'),(45,'242c82'),(70,'354bb6'),(115,'586fe8'),(175,'94a9ff'),(235,'d7e4ff'),(255,'f5faff')]),
    'water': ('water', [(0,'071d35'),(45,'12476b'),(85,'1267aa'),(145,'23a5d6'),(210,'86e3fa'),(235,'c8f6ff'),(255,'f5fcff')]),
}

def rgb(hex_color): return tuple(int(hex_color[i:i+2],16) for i in (0,2,4))
def palette(stops):
    vals = [x for x,_ in stops]
    colors = [rgb(v) for _,v in stops]
    out=[]
    for n in range(256):
        i=max(0,min(len(vals)-2,bisect_right(vals,n)-1)); f=(n-vals[i])/(vals[i+1]-vals[i])
        out.append(tuple(round(a+(b-a)*f) for a,b in zip(colors[i],colors[i+1])))
    return out

if __name__=='__main__':
    for name,(source,stops) in PALETTES.items():
        im=Image.open(ROOT / f'{source}-pulse-layered-rings.png').convert('RGBA')
        lut=palette(stops)
        pixels=[(*lut[(54*r+183*g+19*b+128)//256],a) if a else (0,0,0,0) for r,g,b,a in im.getdata()]
        recolored=Image.new('RGBA',im.size);recolored.putdata(pixels)
        assert recolored.getchannel('A').tobytes()==im.getchannel('A').tobytes()
        recolored.save(ROOT / f'{name}-pulse-type-rings.png',optimize=True)
