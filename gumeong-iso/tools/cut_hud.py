from PIL import Image,ImageFont,ImageDraw
import numpy as np
from pathlib import Path
out=Path('art/hud')
out.mkdir(exist_ok=True)
src=np.hstack([np.array(Image.open('art/raw/hud_'+i+'.png').convert('RGB'),float) for i in ('left','right')])
def weights(n,k):
 a=np.arange(n)
 b=np.linspace(0,n,k+1)[:,None]
 return np.clip(np.minimum(a+1,b[1:])-np.maximum(a,b[:-1]),0,1)*k/n
assets={}
def cut(name,box,h,w=None):
 l,t,r,b=box
 c=src[t:b,l:r].copy()
 R,G,B=c.transpose(2,0,1)
 m=(np.minimum(R,B)-G<43)&(B-R<65)
 y,x=np.where(m)
 sl=np.s_[y.min():y.max()+1,x.min():x.max()+1]
 m,c=m[sl],c[sl]
 H,W=m.shape
 if not h:h=round(H*w/W)
 if not w:w=round(W*h/H)
 def avg(a):return weights(H,h)@a@weights(W,w).T
 alpha=avg(m)
 rgb=np.stack([avg(ch*m)/alpha.clip(.001) for ch in c.transpose(2,0,1)],2)
 mask=alpha>(.23 if name.startswith('w_') else .49)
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
cut('top_bar',(0,0,820,150),44,360)
cut('info',(20,160,310,280),26)
cut('date',(315,160,600,330),38)
cut('menu_btn',(630,160,750,280),30,30)
for i,(a,b) in zip(('sun','cloud','rain','snow'),[(800,894),(894,990),(990,1084),(1084,1180)]):cut('w_'+i,(a,170,b,280),20)
cut('drop',(20,280,310,680),0,130)
for i,(a,b) in zip(('guest','record','setting','staff'),[(320,440),(440,530),(530,640),(640,740)]):cut('m_'+i,(a,350,b,470),20)
cut('big_btn',(310,490,580,680),52)
for i,(a,b) in zip(('order','upgrade','rating'),[(578,692),(692,781),(781,881)]):cut('b_'+i,(a,540,b,650),24)
cut('bottom_bar',(0,680,820,810),64,360)
screen=Image.new('RGB',(360,640),'#30241f')
d=ImageDraw.Draw(screen)
font=str(next(Path('.').rglob('NeoDunggeunmoPro-Regular.ttf')))
def label(x,y,s,size):
 f=ImageFont.truetype(font,size)
 a,b,c,e=f.getbbox(s)
 d.text((x-(a+c)//2,y-(b+e)//2),s,font=f,fill='#482817')
def stretch(n,x,y,w=None,h=None):
 im=assets[n]
 W,H=im.size
 w,h=w or W,h or H
 for a,b,u,v in [(0,W//2,0,W//2),(W//2,W//2+1,W//2,w-W+W//2+1),(W//2+1,W,w-W+W//2+1,w)]:
  for c,e,q,r in [(0,H//2,0,H//2),(H//2,H//2+1,H//2,h-H+H//2+1),(H//2+1,H,h-H+H//2+1,h)]:
   tile=im.crop((a,c,b,e)).resize((v-u,r-q),0)
   screen.paste(tile,(x+u,y+q),tile)
put=stretch
put('top_bar',0,0)
put('info',12,9)
put('w_sun',24,12)
label(67,22,'봄',16)
stretch('date',130,0,100)
label(180,25,'1년 3월',16)
put('info',232,9)
label(273,22,'15,240원',14)
put('menu_btn',318,7)
stretch('drop',230,44,h=202)
label(295,58,'메뉴',14)
for j,(i,s) in enumerate(zip(('guest','record','setting','staff'),('손님','기록','설정','직원 고용'))):
 y=100+j*36
 stretch('info',246,y-13,98)
 im=assets['m_'+i]
 put('m_'+i,264-im.width//2,y-10)
 label(308,y,s,13)
put('bottom_bar',0,576)
for j,(i,s) in enumerate(zip(('order','upgrade','rating'),('발주','업그레이드','평점'))):
 x=64+j*116
 stretch('big_btn',x-55,582,110)
 put('b_'+i,x-assets['b_'+i].width//2,587)
 label(x,621,s,14)
screen.save('tools/preview_hud.png')

