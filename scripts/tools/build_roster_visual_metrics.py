"""Compile non-starter battle readability data. No downloaded tables / runtime image scans.
Run with Python 3 + Pillow, from any directory; --check compares both generated files.
"""
import argparse
import csv
import hashlib
import io
import json
import re
from collections import Counter
from dataclasses import dataclass
from pathlib import Path
from statistics import median
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "assets/pokemon/data"
ART = ROOT / "assets/pokemon/sprites"
OUT = DATA / "roster_visual_metrics.gd"
AUDIT = ROOT / "docs/roster_visual_size_audit.csv"
# Equivalent to the existing starter_body_scale_test.side_shape_px fixed scene (896x640).
# Ash Greninja at 1.512 atlas scale, 73 opaque px in this frame, projects to 36.079 px.
PROJECT = 36.079 / (73 * 1.512)
STARTER_IDS = ({n+i for n in (1,152,252,387,495,650,722,810) for i in range(9)}
               | {49701,65802})
TABLES = [('starter','starters'),('kanto','kanto'),('evolution','evolutions'),
          ('johto','johto'),('hoenn','hoenn'),('sinnoh','sinnoh')]
def catalog():
    # Exactly mirrors the source priority and dedup rule in Roster.all(), including hidden forms.
    out, seen = {}, set()
    for table in ('gen34','hoenn_sv','starters_sv','kanto','evolution_descendants','johto'):
        text = (DATA / f'{table}.gd').read_text()
        block = re.search(r'^const SPECIES[^\n]*= (\[.*?^\])',text,re.S|re.M).group(1)
        block = re.sub(r'Vector2\(([-\d.]+),\s*([-\d.]+)\)',r'[\1,\2]',block)
        block = re.sub(r',\s*([\]}])',r'\1',block)
        for e in json.loads(block):
            dex = e['id']; form = e.get('form',0); visible = e.get('catalog_visible',True)
            if visible and 252 <= dex <= 493 and form == 0:
                if dex in seen: continue
                seen.add(dex)
            ident = e.get('playtest_id',dex)
            assert ident not in out, (ident,table)
            out[ident] = e
    assert set(out) >= STARTER_IDS
    return dict(sorted(out.items()))

def art_paths():
    out={}
    for table, group in TABLES:
        for stem,clip in re.findall(r'"([^"]+)":\s*\{\s*"idle":\s*\["([^"]+)"',
                                    (DATA/f'{table}_animations.gd').read_text()):
            out.setdefault(stem,f'{group}/{stem}/{clip}.png')
    return out

def idle_for(e,paths):
    stem = e.get('asset_stem',f"{e['id']:04d}")
    if e['id']==497:
        return stem, '0497-pmd/%s/idle.png'%('shiny' if stem=='0497-shiny' else 'normal')
    return stem, paths.get(stem,f'{stem}-idle-8dir.png')

# Authored decisions in stable dex order. These are perspective-battle readability goals,
# NOT Pokedex meters. Values use the same ruler as starter_body_scale.gd:REVIEW.
# Small fully evolved or single-stage forms (e.g. Mew, Shaymin, Ditto, Pachirisu)
# keep their light silhouette rather than inheriting a big "final evolution" default.
# A Wailord/Onix covered by a long horizontal frame must not become a 58px-tall cylinder.
GOAL_SERIES = {
    10: [23,26,35,23,26,36,23,32,44,23],
    20: [32,23,42,25,43,26,34,25,35,23],
    30: [32,46,23,33,49,25,37,25,43,25],
    40: [36,25,38,23,32,41,23,34,27,38],
    50: [23,32,25,40,27,43,26,36,27,50],
    60: [24,33,43,26,35,43,26,36,48,24],
    70: [33,44,26,45,25,35,50,32,46,32],
    80: [44,24,35,31,35,45,32,43,32,44],
    90: [24,43,26,36,43,52,32,42,24,38],
    100:[26,38,24,49,25,33,41,41,36,26],
    110:[38,38,51,37,32,51,23,35,25,36],
    120:[26,37,37,43,38,38,43,43,46,27],
    130:[55,54,24,25,36,35,35,31,24,35],
    140:[24,42,47,56,48,48,49,26,38,52],
    150:[47,25],
    161:[24,33,25,42,26,35,23,37,44],
    170:[24,36,23,23,23,23,30,23,36,26],
    180:[33,44,27,24,34,41,37,23,25,31],
    190:[30,23,33,36,23,42,35,35,26,45],
    200:[26,24,41,43,25,41,33,35,56,25],
    210:[40,26,44,25,43,32,25,50,24,37],
    220:[24,44,26,24,36,31,45,45,26,42],
    230:[46,26,45,34,44,34,26,38,24,25],
    240:[25,42,42,49,52,48,26,36,55,57],
    250:[56,25],
    261:[25,38,24,33,23,26,35,26,35],
    270:[23,32,43,23,32,45,23,37,25,40],
    280:[24,32,42,23,33,26,40,25,36,53],
    290:[24,33,32,24,34,46,32,54,23,35],
    300:[24,34,26,30,25,37,54,25,41,26],
    310:[42,24,24,30,30,26,24,43,25,44],
    320:[41,60,32,49,35,26,37,27,25,34],
    330:[48,27,41,24,40,38,40,37,38,24],
    340:[40,26,37,26,44,27,43,24,42,24],
    350:[49,24,32,24,34,25,43,51,24,41],
    360:[24,25,43,26,37,50,23,38,38,36],
    370:[24,26,37,52,26,38,54,53,53,53],
    380:[44,46,58,60,58,24,46],
    396:[24,33,43,25],
    400:[36,24,35,24,33,44,23,36,30,49],
    410:[30,50,23,31,35,24,42,25,27,40],
    420:[23,30,24,36,37,25,42,25,38,38],
    430:[40,26,38,23,26,40,26,44,24,24],
    440:[24,26,36,26,36,50,33,30,41,27],
    450:[53,25,45,27,41,38,24,34,26,33],
    460:[51,38,43,44,55,45,47,47,43,46],
    470:[35,35,43,55,36,43,43,46,38,25],
    480:[26,26,26,58,57,50,60,60,47,24],
    490:[25,44,24,56],
    700:[36], 863:[34],865:[38],900:[46],979:[46],
}
GOALS = {n+i:value for n,group in GOAL_SERIES.items() for i,value in enumerate(group)}
assert sum(map(len,GOAL_SERIES.values())) == len(GOALS)
# Shape tags offer an audit trail; they never change either sprite axis independently.
SNAKES = {23,24,95,130,147,148,206,208,230,336,350,367,368,384,487}
WINGS = {12,15,16,17,18,21,22,41,42,49,83,123,142,144,145,146,149,163,164,165,166,169,176,
        177,178,187,188,189,193,198,207,212,225,226,227,249,250,267,269,276,277,278,279,284,
        291,292,313,314,329,330,333,334,357,373,380,381,396,397,398,414,415,416,426,430,441,
        458,468,469,472,488}
WIDE = {20,27,28,37,38,47,53,58,59,77,78,79,86,87,98,99,111,128,131,134,135,136,139,
        151,162,171,179,194,195,196,197,203,217,220,221,228,229,231,232,234,243,244,245,
        262,263,264,301,304,305,310,318,319,320,321,322,323,324,340,359,364,365,369,
        375,376,382,400,405,411,419,432,435,449,450,452,473,470,471,484,485,493}
def classify(dex,w,h):
    if dex in SNAKES: return '蛇形／盘绕'
    if dex in WINGS: return '翼展／飞行'
    if dex in WIDE: return '横向／四足／宽体'
    if w >= 1.35*h: return '横展轮廓'
    if h >= 1.35*w: return '纵向轮廓'
    return '紧凑轮廓'
def tier(v):
    for name,lo,hi,wmax,hmax in [
        ('小型',23,27,37.0,34.0),('中型',30,38,54.0,47.0),
        ('大型',40,49,70.0,61.0),('重型',50,60,88.0,76.0)]:
        if lo<=v<=hi: return name,wmax,hmax
    raise ValueError(f'out-of-band goal {v}')

@dataclass(frozen=True)
class Sample:
    side_w:int; side_h:int; native_w:float; native_h:float
    max_w:int; max_h:int; frames:int; sha256:str
def measure(path):
    with Image.open(path) as im:
        if im.width%128 or im.height!=8*128:
            raise ValueError(f'not 8 × n 128px cells: {path}: {im.size}')
        alpha=im.convert('RGBA').getchannel('A').point(lambda a:255 if a>=46 else 0)
    widths,heights=[],[]
    for row in range(8):
        for col in range(alpha.width//128):
            x,y=col*128,row*128
            box=alpha.crop((x,y,x+128,y+128)).getbbox()
            if box is None: raise ValueError(f'empty frame {path} row {row} col {col}')
            w,h=box[2]-box[0],box[3]-box[1]
            widths.append(w); heights.append(h)
            if row==6 and col==0: side_w,side_h=w,h
    return Sample(side_w,side_h,median(widths),median(heights),max(widths),max(heights),
                  len(widths),hashlib.sha256(path.read_bytes()).hexdigest())

def calibrate(s,legacy,target):
    band,limit_w,limit_h=tier(target)
    k=legacy*PROJECT
    w,h=k*s.side_w,k*s.side_h
    score=max(h,0.82*w)
    ideal=max(1.0,target/score)
    cap=min(limit_w/(s.max_w*k),limit_h/(s.max_h*k))
    # Caps concern expansion only: never shrink existing silhouette, including across poses.
    gain=max(1,min(ideal,cap))
    if gain==1 and ideal==1: reason='现有侧面可读尺度已达标，保留'
    elif gain==1: reason='现有其他朝向已触及展示上限，保留'
    elif cap<ideal: reason='放大；以八向待机最大展开轮廓限制额外放大'
    else: reason='放大到该形态可读下限'
    return gain,score,w,h,band,reason

def generate():
    roster,paths=catalog(),art_paths()
    targets={i:e for i,e in roster.items() if i not in STARTER_IDS}
    if set(targets)!=set(GOALS):
        raise ValueError(f'roster changed: missing decision {set(targets)-set(GOALS)}, stale decision {set(GOALS)-set(targets)}')
    table=['extends RefCounted','## Generated by scripts/tools/build_roster_visual_metrics.py. Do not hand edit.',
           '## Non-starter visual-only expansion relative to preexisting battle atlas/body scale.',
           '## Canonical right-facing idle (col 0, row 6); native_w/h = medians over every idle cell.',
           'const FORMS := {']
    audit=io.StringIO(newline='')
    writer=csv.writer(audit,lineterminator='\n')
    writer.writerow(['战斗ID','全国ID','形态','名称','进化阶段','既有图集倍率','美术标识','实际待机PNG',
                     '测量帧数','八向中位宽','八向中位高','标准侧面原像素宽','标准侧面原像素高','八向最大宽','八向最大高',
                     '体态','档位','可读下限px','原侧面宽px','原侧面高px','原可读尺度px','等比倍数','新侧面宽px','新侧面高px',
                     '新可读尺度px','处理原因','待机PNG_SHA256'])
    stats=Counter(); frames=0; measurements={}
    for ident,e in targets.items():
        stem,path=idle_for(e,paths)
        sample=measure(ART/path)
        k=1.35*e.get('visual_scale',1.0); target=GOALS[ident]
        gain,score,w,h,band,reason=calibrate(sample,k,target)
        shape=classify(e['id'],sample.side_w,sample.side_h)
        gain=round(gain,9)
        assert gain>=1
        table.append('\t%d: {"factor": %.9f, "band": "%s", "target_px": %d, "native_w": %.1f, "native_h": %.1f, "measure": %.6f, "stem": "%s"},' %
                     (ident,gain,band,target,sample.native_w,sample.native_h,score,stem))
        writer.writerow([ident,e['id'],e.get('form',0),e['name'],e.get('stage',''),round(k,6),stem,path,
                         sample.frames,sample.native_w,sample.native_h,sample.side_w,sample.side_h,sample.max_w,sample.max_h,
                         shape,band,target,*[f'{v:.4f}' for v in (w,h,score)],f'{gain:.9f}',
                         *[f'{v:.4f}' for v in (w*gain,h*gain,score*gain)],reason,sample.sha256])
        stats[(band,gain>1)]+=1;frames+=sample.frames;measurements[ident]=sample
    ref=measure(ART/idle_for(roster[65802],paths)[1])
    assert (ref.native_h,ref.side_h)==(74,73), 'Ash reference geometry changed; re-review camera calibration'
    print(f'{len(targets)} non-starter forms, {frames} real idle frames, {sum(v for (b,g),v in stats.items() if g)} enlarged; {sorted(stats.items())}')
    return {OUT:'\n'.join([*table,'}','']),AUDIT:audit.getvalue()}

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--check',action='store_true')
    args=p.parse_args(); result=generate()
    for path,content in result.items():
        if args.check:
            if not path.exists() or path.read_bytes()!=content.encode(): raise SystemExit(f'stale: {path}')
        else: path.write_bytes(content.encode())
