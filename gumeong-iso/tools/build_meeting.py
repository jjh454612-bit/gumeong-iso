"""blender -b --factory-startup -P tools/build_meeting.py
홍보영상용 백화점 회의실, 계약서, 만년필 (대표님 2026-12-27). 색과 도구는 build_promo_props.py 것을 쓴다."""
from pathlib import Path
here = Path(__file__).resolve()
text = (here.parent/'build_promo_props.py').read_text(encoding='utf8')
exec(text.split('def bundle')[0])
code = 'def save(name):'+text.split('def save(name):')[1].split('def preview')[0]
code = code.replace(code[code.index('    coords ='):code.index('    mesh = bpy')],'')
code = code[:code.index('    assert np.isclose(extent[0],4)')]+code[code.index('    verts.clear()'):]
exec(code)
wood, dark, plank = '8A5230','6B3C22','C58E5C'
wall, panel, trim = 'F7E9CF','FFF4DF','E3A83F'
teal, fold = '2E9A8E','237C73'

def flat(x0,y0,x1,y1,z,c):
    face(ring([(x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z)]),c)
def cloud(x,y,s):
    for u,v,r in [(-.5,0,.34),(0,.12,.46),(.5,0,.32),(.05,-.1,.4)]: oval(x+u*s,y+v*s,-3.62,r*s,r*s*.8,.03,'FFFFFF')

def room():
    Z = -3.5
    # 창(가로 -2.7~2.7, 세로 1.7~5.3)을 남기고 벽을 두른다
    flat(-8,0,-2.7,7,Z,wall); flat(2.7,0,8,7,Z,wall); flat(-2.7,0,2.7,1.7,Z,wall); flat(-2.7,5.3,2.7,7,Z,wall)
    flat(-3,1.5,3,5.5,Z-.2,'A9DDF2')
    for x,w,h,c in [(-2.2,.9,1.3,'8FC3CF'),(-1.25,.7,1.9,'9CCDD6'),(-.4,.8,1.05,'86BBC8'),(.75,.9,1.6,'9CCDD6'),(1.75,.8,1.15,'8FC3CF'),(2.45,.6,1.75,'86BBC8')]:
        flat(x-w/2,1.5,x+w/2,1.7+h,Z-.16,c)
        for j in range(int(h/.36)):
            for u in (-.2,.2): flat(x+u*w-.07,1.9+j*.36,x+u*w+.07,2.07+j*.36,Z-.14,'E8F6F2')
    cloud(-1.3,4.5,.95); cloud(1.35,4.25,.75)
    for x in (-2.78,0,2.78): box(x,3.5,Z+.04,.16 if x else .1,3.9,.2,trim,.04,.03)
    for y in (1.62,5.38): box(0,y,Z+.05,5.8,.17,.24,trim,.05,.03)
    box(0,1.5,Z+.18,5.9,.12,.5,panel,.05,.03)
    # 커튼
    box(0,5.86,Z+.26,7.9,.13,.13,trim,.05,.05)
    for s in sides:
        for j in range(5): box(s*(2.95+j*.21),3.45,Z+.2+.05*(j%2),.25,4.75,.2,teal if j%2 else fold,.09,.07)
        box(s*3.37,2.6,Z+.33,1.14,.16,.2,trim,.07,.05)
    # 아래 판벽과 금색 띠
    box(0,.2,Z+.06,16,.4,.16,wood,.04,.03)
    for s in sides:
        for x in (4.95,6.75):
            for (a,b,c) in [(x,3.9,3.7)]:
                for u in sides: box(s*a+u*.72,b,Z+.02,.07,c,.07,trim,.03,.02)
                for v in sides: box(s*a,b+v*c/2,Z+.02,1.5,.07,.07,trim,.03,.02)
    box(0,1.28,Z+.05,16,.1,.13,trim,.04,.03)
    box(0,6.72,Z+.1,16,.3,.28,panel,.06,.05); box(0,6.5,Z+.08,16,.09,.2,trim,.04,.03)
    # 발바닥 액자
    box(5,3.95,Z+.1,1.25,1.25,.12,trim,.12,.05); box(5,3.95,Z+.17,1.02,1.02,.05,panel,.08,.02)
    with at(5,3.93,Z+.2): paw(.75,'F0A94A')
    # 마루와 카펫
    for i in range(12):
        c = [plank,'BD8552','CC9765'][i*7%3]
        a = -8+i*16/12
        face(ring([(a,0,8.5),(a+16/12-.02,0,8.5),(a+16/12-.02,0,Z),(a,0,Z)]),c)
        face(ring([(a+16/12-.02,-.001,8.5),(a+16/12,-.001,8.5),(a+16/12,-.001,Z),(a+16/12-.02,-.001,Z)]),'9C6A3E')
    box(0,.012,.9,7.4,.05,4.6,trim,.5,.012); box(0,.026,.9,7.1,.05,4.3,'F3E3C6',.42,.012)
    # 책상 (윗면 0.62)
    z = -.3
    box(0,.565,z,2.3,.11,1.38,trim,.16,.045); box(0,.58,z,2.2,.08,1.28,wood,.13,.02)
    box(0,.3,z,1.72,.5,.8,dark,.12,.05); box(0,.09,z,1.86,.13,.94,trim,.13,.04)
    for s in sides: box(s*.42,.32,z+.41,.66,.3,.03,wood,.05,.012)
    # 꽃병은 장식장 위 (악수할 때 얼굴 사이에 끼지 않게)
    with at(5.62,.93,-2.95+.8):
        sweep([[(r*cos(i*pi/8),y,z-.5-r*sin(i*pi/8)) for i in range(16)] for r,y in [(.08,.62),(.14,.7),(.15,.8),(.08,.93),(.1,.97)]],teal)
        for x,y,zz,c in [(-.17,1.14,0,'FF8FA3'),(.16,1.16,.02,'FFD15C'),(0,1.28,-.04,'FFFFFF'),(-.05,1.08,.12,'FFB27A')]:
            tube([(x*.2,.93,z-.5),(x,y-.05,z-.5+zz)],.017,'4F9A4B')
            for i in range(5): oval(x+.07*cos(i*2*pi/5),y+.07*sin(i*2*pi/5),z-.5+zz,.052,.052,.04,c)
            oval(x,y,z-.46+zz,.042,.042,.035,trim if c!='FFD15C' else 'F07B4A')
    # 의자 둘
    for s in sides:
        with at(s*2.55,0,-2.35,-s*14):
            box(0,.62,0,1.15,.22,1.05,teal,.18,.08); box(0,1.35,-.46,1.15,1.35,.2,teal,.09,.08); box(0,2.05,-.46,1.2,.1,.24,trim,.09,.04)
            for u in sides:
                for w in sides: box(u*.42,.26,w*.36,.12,.54,.12,trim,.05,.02)
    # 화분
    with at(-6.3,0,-2.4):
        sweep([[(r*cos(i*pi/10),y,-r*sin(i*pi/10)) for i in range(20)] for r,y in [(.42,0),(.58,.86),(.64,.88),(.64,1.02),(.52,1.02),(.5,.92)]],panel)
        sweep([[(r*cos(i*pi/10),y,-r*sin(i*pi/10)) for i in range(20)] for r,y in [(.5,.35),(.555,.37),(.565,.47),(.52,.49)]],trim)
        for i in range(11):
            a = i*2.4; h = 1.35+.16*(i%6)
            with at(.32*cos(a),h+.35,.32*sin(a),-a*57.3,0): oval(.18,0,0,.42,.2,.1,'4DA558' if i%2 else '3A8B4B')
            tube([(0,.9,0),(.32*cos(a),h+.35,.32*sin(a))],.03,'3A8B4B')
    # 낮은 장식장
    box(5.6,.75,-2.95,2.5,1.4,.8,wood,.1,.05); box(5.6,1.49,-2.95,2.62,.12,.9,trim,.1,.04)
    for s in sides: box(5.6+s*.6,.75,-2.53,1.08,1.14,.05,dark,.06,.02); box(5.6+s*.13,.75,-2.49,.06,.26,.06,trim,.03,.02)
    box(6.2,1.63,-2.95,.62,.17,.46,'D9655B',.05,.03); box(6.17,1.79,-2.95,.55,.15,.42,teal,.05,.03)
    for r,y in [(.2,1.62)]: oval(5.05,1.86,-2.95,.3,.33,.3,'FFE6A6')

def contract():
    n = 8
    rows = []
    for i in range(n+1):
        zz = -.5+i/n; lift = .003+.035*max(0,abs(i/n-.5)*2-.75)*4
        rows.append([(-.375,lift,zz),(.375,lift,zz),(.375,lift+.006,zz),(-.375,lift+.006,zz)])
    sweep([r[::-1] for r in rows],'FFFDF4')
    box(0,.016,-.33,.4,.006,.05,ink,.02,.002)
    for i in range(6): box(-.02 if i%3 else 0,.015,-.22+i*.075,.56-.12*(i%3==2),.005,.018,'A9A9B0',.008,.002)
    box(-.12,.015,.34,.36,.005,.012,ink,.005,.002)
    with at(.2,.019,.31,0,-90): oval(0,0,0,.115,.115,.004,'F5B53C'); paw(.13,'B9601A')
def pen():
    sweep([[(r*cos(i*pi/6),y,-r*sin(i*pi/6)) for i in range(12)] for r,y in [(.004,0),(.026,.06),(.032,.1)]],trim)
    sweep([[(r*cos(i*pi/6),y,-r*sin(i*pi/6)) for i in range(12)] for r,y in [(.036,.1),(.05,.18),(.058,.36),(.056,.6),(.04,.69),(.015,.7)]],navy)
    sweep([[(r*cos(i*pi/6),y,-r*sin(i*pi/6)) for i in range(12)] for r,y in [(.06,.36),(.064,.37),(.064,.41),(.06,.42)]],trim)
    box(0,.54,.064,.022,.24,.02,trim,.009,.006)
for make,name in ((room,'meeting'),(contract,'contract'),(pen,'pen')):
    make(); save(name)
