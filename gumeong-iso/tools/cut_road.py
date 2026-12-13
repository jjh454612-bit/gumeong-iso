from PIL import Image,ImageFont,ImageDraw
import numpy as np
from pathlib import Path
out=Path('art/out')
out.mkdir(exist_ok=True)
src=np.hstack([np.array(Image.open('art/raw/road_'+i+'.png').convert('RGB'),float) for i in ('left','right')])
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


cut('truck_front',(950,120,1230,420),78,96)
cut('truck_back',(10,440,310,710),80,96)
cut('mat',(360,500,580,640),20,40)
cut('aboard',(700,470,860,660),36,28)
yy,xx=np.indices((35,64))
top=abs(xx-31.5)+2*abs(yy-15.5)<32
side=np.roll(top,3,0)&~top
for name,cx in [('road',156),('road_line',468),('curb',780)]:
 y,x=np.indices((134,268))
 if name=='curb':
  # Mirror the curb and lower its raised pavement to the grid.
  v=(2*y-x+133.5)/268
  dv=np.interp(v,[0,.79,.86,1],[0,.37,.46,1])-v
  x=np.clip(np.rint(x-134*dv).astype(int),0,267)
  y=np.rint(y+67*dv-np.clip((x-2*(y+67*dv)+121)*.55,0,8)).astype(int)
  x=267-x
 a=src[201+y,cx-134+x].copy()
 r,g,b=a.transpose(2,0,1)
 m=np.minimum(r,b)-g<32
 def avg(z):return weights(134,32)@z@weights(268,64).T
 alpha=avg(m)
 rgb=np.zeros((35,64,3))
 rgb[:32]=np.stack([avg(ch*m)/alpha.clip(.001) for ch in (r,g,b)],2)
 for j,i in zip(*np.where(top[:32]&(alpha<.35))):
  rgb[j,i]=rgb[j+int(np.sign(16-j)),i+int(np.sign(32-i))]
 for j,i in zip(*np.where(side)):
  rgb[j,i]=rgb[int(31.5-abs(i-31.5)/2)-1,i]*(.61 if i<32 else .49)
 rgb[~(top|side)]=0
 rgb[:,:,0]=np.minimum(rgb[:,:,0],np.where(rgb[:,:,2]>rgb[:,:,1],rgb[:,:,1],255))
 im=Image.fromarray(np.dstack([rgb,(top|side)*255]).round().astype('uint8'))
 assert np.array_equal(np.array(im)[:,:,3],np.array(Image.open(out/'grass.png'))[:,:,3])
 im.save(out/(name+'.png'))
 assets[name]=im
for n in ['grass','walk']:
 assets[n]=Image.open(out/(n+'.png')).convert('RGBA')
assets['floor']=Image.open('art/floor.png').convert('RGBA')
scene=Image.new('RGBA',(544,320))
def place(n,c,r,u,v):
 scene.alpha_composite(assets[n],(256+int(32*(c-r))-u+128,108+int(16*(c+r-10))-v))
for c in range(-12,20):
 for r in range(-10,24):
  place({7:'curb',8:'road',9:'road_line',10:'road'}.get(r,'floor' if 0<=c<=6 and 0<=r<=6 else 'grass'),c,r,32,16)
place('mat',3,7,20,10)
place('aboard',4,7,14,29)
place('truck_front',5,10,48,56)
scene.save('tools/preview_road.png')

