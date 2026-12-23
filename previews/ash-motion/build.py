from PIL import Image, ImageDraw
from pathlib import Path
from math import *
import glob,subprocess,sys
root=Path(__file__).parent
src=Image.open(glob.glob('C:/Users/*/AppData/Local/Temp/codex-clipboard-c0861d18*png')[0])
tool=Path.home()/'.codex/skills/video2dsprite/scripts/engine_export.py'
def frame(i,j,k,n):
 t=j/n if not k else j/(n-1)
 a=i*pi/4
 x,y=-sin(a),cos(a)
 b=(1-cos(t*2*pi))/2
 p=0 if not k else max(0,1-abs(t-.26)/.26)
 h=0 if not k else max(0,1-abs(t-.51)/(.21 if t<.51 else .49))**1.4
 shift=(20 if k==1 else 10)*h-6*p
 f=Image.new('RGBA',(160,160))
 col=int(t*8)%8 if not k else 0
 s=src.crop((128*col,128*i,128*col+128,128*i+128))
 dip=3*b if not k else 9*p+5*h+y*shift*.32
 for r in range(84):
  w=min(1,(82-r)/33)
  dx=round(w*x*shift+(sin(t*2*pi+r*.11)*2*b if r<22 else 0))
  dy=round(w*(3*b if not k else 9*p+5*h+y*shift*.32))
  if dip<0:f.alpha_composite(s.crop((0,r,128,r+1)),(16+dx,17+r+dy))
  f.alpha_composite(s.crop((0,r,128,r+1)),(16+dx,16+r+dy))
 d=ImageDraw.Draw(f)
 def pt(u,v=0):
  return round(80+x*u+y*v),round(66+y*u-x*v)
 if k and .04<t<.96:
  for side in [1]:
   u=shift
   A=pt(u,side*6); B=pt(u-4+11*p+12*h,side*(10+5*p)); C=pt(u+6+9*p+20*h,side*(9-7*p-6*h))
   if y<-.4:continue
   X=80+round(x*shift);Y=57+round(dip)
   sign=1 if x>=0 else -1
   A=X+sign*4,Y
   B=X+sign*round(7+10*h),Y+round(10-5*h)
   C=X+sign*round(10+21*h-7*p),Y+round(17-17*h-10*p)
   if abs(x)<.4:
    A=X+7,Y
    B=X+round(12+6*h),Y+8
    C=X+round(13-16*h-6*p),Y+round(15-10*h)
   for c,l in [('#0c1533',7),('#3455a3',4)]:
    d.line([A,B,C],c,l,joint='curve')
    X,Y=C;d.ellipse((X-l//2,Y-l//2,X+l//2,Y+l//2),c)
 body=f.copy()
 if y<-.4:f=Image.new("RGBA",f.size);d=ImageDraw.Draw(f)
 if k==1 and .29<t<.78:
  z=(t-.29)/.49
  for m,color in enumerate(['#2451ac','#55dcff','#edffff']):
   pts=[]
   for sign in [1,-1]:
    for q in (range(41) if sign==1 else reversed(range(41))):
     ang=-1.55+2.95*z+(q/40-.5)*2.5
     R=43+sign*(6-m*2)*sin(pi*q/40)*sin(pi*z)
     pts.append(pt(8+R*cos(ang),R*sin(ang)))
   d.polygon(pts,color)
 if k==2 and .09<t<.87:
  z=max(0,(t-.46)/.41)
  X,Y=pt(24+38*z,(19 if abs(x)<.4 else 7)*(1-z))
  R=min(16,45*(t-.09),60*(.87-t))
  for m,c in [(1,'#2062bd'),(.87,'#60eaff'),(.62,'white')]:
   d.polygon([(round(X+R*m*l*cos(q*pi/4+t*13)),round(Y+R*m*l*sin(q*pi/4+t*13))) for q,l in enumerate([1,.32]*4)],c)
  d.ellipse((X-2,Y-2,X+2,Y+2),'#219cde')
 if y<-.4:f.alpha_composite(body)
 return f
for k,(name,n,fps) in enumerate([('idle',24,15),('attack',14,20),('cast',18,20)]):
 sheet=Image.new('RGBA',(160*n,1280));gif=[]
 for j in range(n):
  g=Image.new('RGB',(480,160),'#202c43')
  for i in range(8):
   f=frame(i,j,k,n);sheet.paste(f,(160*j,160*i))
   if i in [2,0,5]:g.paste(f,([2,0,5].index(i)*160,0),f)
   folder=root/'frames'/str(i)/name;folder.mkdir(exist_ok=True,parents=True)
   f.save(folder/f'frame_{j:04}.png')
  gif.append(g.resize((960,320),0))
 sheet.save(root/(name+'.png'))
 gif[n//2].save(root/(name+'-pose.png'))
 gif[0].save(root/(name+'.gif'),save_all=True,append_images=gif[1:],duration=[round(1000/fps)]*(n-1)+[350 if k else 70],loop=0)
 for i in range(8):
  out=root/'final'/str(i)/name
  if out.exists():continue
  subprocess.run([sys.executable,str(tool),'package','--clean-dir',str(root/'frames'/str(i)/name),'--output-dir',str(out),'--name',name,'--source-size','160,160','--source-anchor','80,99','--formats','png','--pixel-art','--sampling','nearest','--fps',str(fps),'--loop-policy','oneshot' if k else 'cycle','--key','none'],check=True,stdout=subprocess.DEVNULL)
