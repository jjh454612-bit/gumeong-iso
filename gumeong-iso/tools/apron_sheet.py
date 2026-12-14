"""Label Blender's paired orthographic renders. Requires Pillow and Malgun Gothic."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from pathlib import Path
import ast

root = Path(__file__).resolve().parents[1]
source = ast.parse((root/'tools/build_aprons.py').read_text())
keys = list(ast.literal_eval(next(n.value for n in source.body if isinstance(n,ast.Assign) and n.targets[0].id=='fits')))
labels = '강아지 회색고양이 곰 코끼리 펭귄 토끼 사자 사막여우 북극여우 햄스터 양 사슴 말 호랑이 치타 돼지 수달 해달 닭 오리 흰강아지 흰고양이'.split()
assert len(labels)==len(keys)
views = Image.open(root/'.godot/apron_views.png')
assert views.size==(3808,3528)
page = Image.new('RGB',(3680,3860),'#F5F2EB')
draw = ImageDraw.Draw(page)
def title(x,y,label,size,color='#203963',anchor='lm'):
    font = ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf',size)
    draw.text((x,y),label,font=font,fill=color,anchor=anchor)
title(104,120,'직원용 파란 앞치마',84)
title(3576,137,'착용 시안    /    22종      ·      정면과 측면',43,'#326CBF','rm')
def view(i,j):
    x,y=(2*(i%4)+j)*476,i//4*588
    return views.crop((x,y,x+476,y+588))
for i,label in enumerate(labels):
    x,y=80+i%4*890,226+i//4*598
    draw.rounded_rectangle((x,y,x+860,y+568),36,'#FFFEFB')
    for j in range(2):
        im=view(i,j)
        im=im.crop(im.getbbox())
        im.thumbnail((412,452),Image.Resampling.LANCZOS)
        cx=x+221+j*418
        shadow=Image.new('RGBA',(340,54))
        ImageDraw.Draw(shadow).ellipse((38,16,302,40),fill=(73,53,56,42))
        page.paste(shadow.filter(ImageFilter.GaussianBlur(7)),(cx-170,y+449),shadow.filter(ImageFilter.GaussianBlur(7)))
        page.paste(im,(cx-im.width//2,y+476-im.height),im)
    title(x+430,y+516,label,36,anchor='mm')
for j,(idx,name) in enumerate([(0,'목끈과 앞주머니'),(5,'허리끈과 밑단')]):
    x,y=1860+j*890,3216
    draw.rounded_rectangle((x,y,x+860,y+568),36,'#DBEAF9')
    im=view(idx,j).crop((104,365,372,508)).resize((806,429),Image.Resampling.LANCZOS)
    page.paste(im,(x+27,y+26),im)
    title(x+430,y+516,name,36,anchor='mm')
page.save(root/'outputs/apron.png')

