from PIL import Image,ImageFont,ImageDraw
import numpy as np
from pathlib import Path
out=Path('art/out')
out.mkdir(exist_ok=True)
src=np.hstack([np.array(Image.open('art/raw/out_'+i+'.png').convert('RGB'),float) for i in ('left','right')])
def weights(n,k):
 a=np.arange(n)
 b=np.linspace(0,n,k+1)[:,None]
 return np.clip(np.minimum(a+1,b[1:])-np.maximum(a,b[:-1]),0,1)*k/n
assets={}
def cut(name,box,h,w=None):
 l,t,r,b=box
 c=src[t:b,l:r].copy()
 R,G,B=c.transpose(2,0,1)
 m=(np.minimum(R,B)-G<43)&(B-R<160)
 y,x=np.where(m)
 sl=np.s_[y.min():y.max()+1,x.min():x.max()+1]
 m,c=m[sl],c[sl]
 H,W=m.shape
 if not h:h=round(H*w/W)
 if not w:w=round(W*h/H)
 def avg(a):return weights(H,h)@a@weights(W,w).T
 alpha=avg(m)
 rgb=np.stack([avg(ch*m)/alpha.clip(.001) for ch in c.transpose(2,0,1)],2)
 mask=alpha>(.38)
 p=np.pad(mask,1)
 edge=mask&~(p[1:-1,:-2]&p[1:-1,2:]&p[:-2,1:-1]&p[2:,1:-1])
 rgb[edge]=rgb[edge]*.78+np.array([52,28,21])*.22
 red,green,blue=rgb.transpose(2,0,1)
 spill=np.maximum(0,np.minimum(red,blue)-green)
 warm=red>=blue
 blue[warm]-=spill[warm]
 red[~warm]-=spill[~warm]
 rgb[~mask]=0
 im=Image.fromarray(np.dstack([rgb,mask*255]).round().astype('uint8'))
 assets[name]=im
 im.save(out/(name+'.png'))
 r,g,b,a=np.asarray(Image.open(out/(name+'.png'))).T
 assert set(np.unique(a))<={0,255} and (np.minimum(r,b)<=g).all()

cut('bench',(60,460,350,670),48,72)
cut('parasol',(365,410,615,670),72,70)
cut('tree',(644,140,830,370),132,104)
cut('bush',(850,230,1000,370),32,40)
cut('flower',(1030,220,1150,370),32,24)
cut('freezer',(640,460,840,670),54,52)
cut('lamp',(860,400,980,670),120,40)
cut('mailbox',(1030,460,1160,670),56,32)
for name,x in [('grass',205),('walk',489)]:
 a=src[216:349,x-120:x+120].copy()
 r,g,b=a.transpose(2,0,1)
 mask=np.minimum(r,b)-g<32
 for y,row in enumerate(mask):
  ids=np.flatnonzero(row)
  if len(ids):a[y,~row]=a[y,ids[np.abs(np.where(~row)[0][:,None]-ids).argmin(1)]]
  else:a[y]=a[y-1]
 rgb=np.stack([weights(133,35)@ch@weights(240,64).T for ch in a.transpose(2,0,1)],2)
 yy,xx=np.indices((35,64))
 d=abs(xx-31.5)+2*abs(yy-15.5)
 top=d<32
 assert top.sum()==1024
 for y,x0 in zip(*np.where(top & ~((weights(133,35)@mask@weights(240,64).T)>.65))):
  rgb[y,x0]=rgb[y+1,x0+int(np.sign(32-x0))*2]
 side=np.roll(top,3,0)&~top
 for y,x0 in zip(*np.where(side)):
  rgb[y,x0]=rgb[int(31.5-abs(x0-31.5)/2)-1,x0]*(.61 if x0<32 else .49)
 rgb[~(top|side)]=0
 rgb[:,:,2]=np.minimum(rgb[:,:,2],rgb[:,:,1])
 im=Image.fromarray(np.dstack([rgb,(top|side)*255]).round().astype('uint8'))
 im.save(out/(name+'.png'))
 assets[name]=im
assets['floor']=Image.open('art/floor.png').convert('RGBA')
scene=Image.new('RGBA',(976,540))
def place(n,c,r,u,v):
 scene.alpha_composite(assets[n],(488+int(32*(c-r))-u,142+int(16*(c+r))-v))
for c in range(-4,11):
 for r in range(-4,11):
  place('floor' if 0<=c<=6 and 0<=r<=6 else 'walk' if c<0 and r==2 else 'grass',c,r,32,16)
props=[
 ('tree',52,126,[(-3,6),(7,-2),(10,6)]),
 ('bush',20,26,[(-2,5),(2,8),(7,7)]),
 ('flower',12,28,[(-1,1),(3,7),(6,8)]),
 ('lamp',31,115,[(-3,1),(7,8)]),
 ('mailbox',16,52,[(-1,3)]),
 ('freezer',26,41,[(2,7)]),
 ('bench',36,30,[(5,7.5)]),
 ('parasol',35,61,[(4,10)])]
for _,n,c,r,u,v in sorted((c+r,n,c,r,u,v) for n,u,v,ps in props for c,r in ps):
 place(n,c,r,u,v)
scene.crop(scene.getbbox()).save('tools/preview_out.png')

