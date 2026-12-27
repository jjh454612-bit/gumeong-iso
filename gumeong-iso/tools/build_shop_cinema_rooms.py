"""백화점 영화관. 오른쪽 복도에서 각 관의 앞쪽 옆 통로로 진입한다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

big(18.4, 27.6, 0, -1)
red, blue, velvet, ruby, cream, ivory, wood, carpet, edge, black = [
    mat(c, MATTE) for c in ('922D39','283955','C92B35','A91D29','E6C49C',
                            'FFE6BE','604035','B69C89','D7BEA5','302933')]
gold = mat('E4B66B', METAL)
light = mat('FFE5A0', LIT)


def star(x, z, r, depth=0, color=light):
    pts = [(x+sin(i*pi/4)*r*k, z+cos(i*pi/4)*r*k)
           for i,k in enumerate([1,.36,.76,.36]*2)]
    slab(pts, .024, color, .004, depth-.012)


def screen(vip):
    # 로컬 -y가 객석 방향
    box(10.1,.19,3.32,black,.08,.07,y=-.095,z=.81)
    box(9.64,.04,2.88,mat('8295A4',LIT),.018,.012,y=-.21,z=1.03)
    for i,(color,h) in enumerate([
        ('D3BA93',[1.96,2.24,2.34,2.43,2.36,2.4,2.52,2.51,2.56,2.66,2.74]),
        ('A4A18A',[1.72,1.96,2.08,2.04,1.88,1.84,1.98,2.22,2.39,2.51,2.48]),
        ('807859',[1.55,1.65,1.66,1.6,1.52,1.49,1.56,1.72,1.97,2.21,2.34]),
        ('515744',[1.29,1.42,1.48,1.42,1.32,1.27,1.29,1.34,1.51,1.74,1.93])]):
        pts = [(-4.8,1.05)]+[(.96*(j-5),v) for j,v in enumerate(h)]+[(4.8,1.05)]
        slab(pts,.01,mat(color,LIT),.001,-.235-i*.01)
    moon = [(2.3+.58*cos(a),3.26+.58*sin(a)) for a in
            [1.65-i*3.94/24 for i in range(25)]]
    moon += [(2.254-.336*t+.43*sin(pi*t),3.838-1.014*t) for t in [i/18 for i in range(17,0,-1)]]
    slab(moon,.016,light,.002,-.238)
    for x,z in [(-4,3.32),(-2.85,2.87),(-1,3.6),(.46,3.1),(3.94,3.55),(4.24,3.25)]:
        star(x,z,.075,-.23)
    if vip:
        for s in (-1,1):
            for x,z,r in [(5.66,3.62,.29),(6.1,2.91,.14),(5.58,2.18,.21),(5.95,1.53,.12)]:
                star(s*x,z,r)


def lamp(x,z):
    with at(x,0,z):
        with at(tilt=90):
            disc(.17,.09,gold,seg=12)
        tube([(0,-.09,0),(0,-.32,0),(0,-.32,.18)],.055,gold)
        lathe([(.24,.16),(.28,.2),(.17,.64),(.14,.66)],light,16,y=-.32)
        disc(.245,.04,gold,y=-.32,z=.13,seg=16)


def chair():
    for s in (-1,1):
        box(.15,.82,.15,black,x=s*.47,seg=2)
        box(.13,1.08,.19,wood,x=s*.47,y=.13,z=.15,seg=1)
        box(.2,1,.5,ruby,.09,.08,x=s*.59,y=-.16,z=.34,seg=2)
        box(.22,1.03,.13,wood,.1,.055,x=s*.59,y=-.16,z=.84,seg=2)
    box(.98,1.04,.3,velvet,.14,.12,y=-.14,z=.34)
    box(1.18,.42,1.44,velvet,.2,.19,y=.59,z=.34)


def loveseat():
    for s in (-1,1):
        for t in (-1,1):
            disc(.09,.16,wood,s*1.21,t*.45,seg=8)
    box(3.04,1.4,.29,cream,.14,.09,z=.16,seg=2)
    for s in (-1,1):
        box(1.49,.44,1.22,cream,.2,.19,x=s*.755,y=.48,z=.45)
        box(1.16,.95,.22,ivory,.15,.1,x=s*.59,y=-.22,z=.45,seg=2)
        box(.34,.95,.62,cream,.16,.15,x=s*1.35,y=-.22,z=.45)


def snack():
    tea_table(.55,.74,edge,wood)
    with at(z=.74):
        lathe([(.18,0),(.26,.53)],ivory,24)
        bm.faces.ensure_lookup_table()
        for face in bm.faces[-26:-2][::2]:
            face.material_index = velvet
        disc(.28,.065,ivory,z=.5,seg=20)
        for i in range(8):
            a=i*pi/4
            ball(.093,ivory if i%2 else edge,.17*cos(a),.17*sin(a),.59,seg=6)
        ball(.135,ivory,z=.64,seg=8)


def room(vip):
    wall = blue if vip else red
    cy = -6.825 if vip else 6.825
    with piece(4):
        box(.3,13.79,4.6,wall,x=-9.04,y=-6.895 if vip else 6.895)
        with at(-8.89,cy,turn=90):
            box(13.34,.04,.07,gold,y=-.02,z=4.34,seg=1)
            screen(vip)
    with at(y=cy):
        # 무대와 발판
        box(1.68,13.34,.38,carpet,x=-8.05)
        box(1.68,13.34,.08,edge,x=-8.05,z=.38)
        for s in (-1,1):
            box(.43,2.24,.23,carpet,x=-6.995,y=s*5.55)
        box(.63,8.86,.46,edge,x=-6.895)
        # 복도 쪽 출입구
        door = -5.1
        for a,b in [(-6.675,door-1.5),(door+1.5,6.675)]:
            box(.3,b-a,1.4,wall,x=9.04,y=(a+b)/2)
            box(.035,b-a,.075,gold,.015,.01,x=8.8725,y=(a+b)/2,z=1.19,seg=1)
        for s in (-1,1):
            box(.282,.3,2.9,wall,x=9.04,y=door+s*1.35)
            box(.018,.075,2.94,gold,.008,.006,x=9.19,y=door+s*1.27,seg=1)
        box(.282,3,.3,wall,x=9.04,y=door,z=2.9)
        box(.018,2.615,.075,gold,.008,.006,x=9.19,y=door,z=2.94,seg=1)
        rows = [-3.1,1.35,5.8] if vip else [-3.95,-.65,2.65,5.95]
        for i,x in enumerate(rows):
            h = i*.35
            if i:
                start = x-1.05
                end = rows[i+1]-1.05 if i+1<len(rows) else 6.85
                box(end-start,13.34,h,carpet,x=(start+end)/2)
                quads([(start+.09,0,.09,13.24)],edge,h+.002)
                if i == len(rows)-1:
                    box(2.04,10.27,h,carpet,x=7.87,y=1.535)
            if vip:
                for s in (-1,1):
                    with at(x,.16+s*2.35,h,-90):
                        loveseat()
                with at(x-.2,.16,h):
                    snack()
            else:
                for j in range(5):
                    with at(x,.16+(j-2)*1.58,h,-90):
                        chair()
        steps = 2*(len(rows)-1)
        for j in range(steps-1):
            box(.36,3,.175*(steps-1-j),carpet,x=7.03+j*.36,y=door)
            quads([(7.13+j*.36,door,.06,2.91)],edge,.175*(steps-1-j)+.002)


room(False)
room(True)
with piece(1):
    box(18.08,.3,4.6,red,x=.15,y=13.64)
    box(17.78,.04,.075,gold,y=13.47,z=4.34,seg=1)
    with at(y=13.49):
        for x in (-4.4,0,4.4):
            lamp(x,2.76)

box(18.08,.3,1.4,blue,x=.15,y=-13.64)
box(17.78,.04,.075,gold,y=-13.47,z=1.19,seg=1)
for s,c in [(-1,blue),(1,red)]:
    box(18.08,.15,2.2,c,x=.15,y=s*.075)
    box(17.78,.04,.07,gold,y=s*.17,z=2.02,seg=1)
with at(y=-.15):
    for x in (-5,0,5):
        lamp(x,1.19)
    for i,x in enumerate([-7.96,-7,-6.33,-3.7,-2.97,-2,-1.16,1.1,2.24,3,3.78,6.25,7.15,8]):
        star(x,[1.58,1.28,1.71][i%3],[.14,.27,.1][i%3],color=gold if i%3==2 else light)


def ground():
    box(18.38,27.58,FLOOR_H,carpet,.07,.018)


# 세로로 긴 매장이므로 공용 미리보기 카메라의 시야만 넓힌다.
def frame_preview(scene):
    scene.camera.data.ortho_scale = 35 if scene.camera.location.x else 33


if 'render' in sys.argv:
    bpy.app.handlers.render_init.append(frame_preview)
finish('cinema_rooms', limit=70000, floor=ground)
