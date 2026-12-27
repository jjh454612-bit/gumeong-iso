from shop_kit import *

white, ink, glass, silver, cream = [mat(c,MATTE) for c in
    ('FFF9ED','29344D','57768D','BCBFD3','FFE1AD')]

def desk(body,top,trim,length):
    box(1.35,length,1.55,body,.39,.09)
    box(1.39,length+.04,.14,trim,.39,z=.14)
    counter_top(top,r=.42,ret=False,length=length)
    with at(-.12,-.79,COUNTER_H): register('49536B')
    with at(.29,.86,COUNTER_H): reader('8592AB')

def circle(r,wire,c,z,y=0,n=24):
    tube([(r*cos(i*2*pi/n),y,z+r*sin(i*2*pi/n)) for i in range(n)],wire,c,8,True)

def button(r,c,x,y,z,h=.06):
    with at(x,y,z,tilt=90): disc(r,h,c,seg=12)

def cooker(c):
    box(1,1,.72,c,.38,.13)
    box(1.02,1.02,.09,ink,.39,z=.68)
    box(1,1,.22,white,.38,.1,z=.77)
    box(.46,.15,.09,ink,.07,z=.99)
    box(.38,.07,.21,white,.06,y=-.5,z=.31)

def scooter(c):
    for x in (-.74,.74):
        button(.23,ink,x,.11,.23,.22)
        button(.115,c,x,-.11,.23)
    box(1.48,.39,.14,c,.12,z=.2)
    box(1.08,.31,.05,ink,.08,z=.34)
    tube([(.74,0,.23),(.68,0,1.99)],.075,white)
    tube([(.7,0,1.58),(.68,0,2.05)],.095,c)
    tube([(.68,-.49,2),(.68,.49,2)],.078,ink)

def battery(c):
    box(.52,.36,.89,c,.13,.065,seg=2)
    box(.24,.1,.035,ink,.045,z=.89,seg=1)

def fan(c):
    disc(.37,.12,c,seg=14)
    disc(.085,.83,white,z=.11,seg=10)
    circle(.48,.053,c,1.07)
    for i in range(4):
        with at(z=1.07,lean=i*90):
            ball(.136,c,z=.23,flat=1.6,seg=10)
    button(.15,white,0,.15,1.07,.32)

def headphones(c):
    tube([(.48*cos(i*pi/16),0,.38+.64*sin(i*pi/16)) for i in range(17)],.088,c)
    for s in (-1,1):
        with at(s*.48,0,.32,turn=s*90):
            button(.32,ink,0,.16,0,.25)
            button(.26,c,0,-.09,0,.13)

def camera(c):
    box(1,.52,.68,c,.13,.085)
    box(.37,.35,.16,ink,.08,z=.68)
    disc(.085,.08,cream,.33,0,.68,seg=10)
    button(.275,ink,0,-.24,.34,.22)
    button(.19,glass,0,-.46,.34)

def game(c):
    box(1.55,.36,.94,c,.18,.15)
    box(.86,.055,.74,ink,.026,.025,y=-.18,z=.1)
    box(.74,.045,.61,glass,.02,.02,y=-.21,z=.165)
    for w,h in [(.26,.09),(.09,.26)]:
        box(w,.065,h,ink,.03,.02,x=-.59,y=-.18,z=.47-h/2,seg=1)
    for s in (-1,1): button(.066,ink,.58+s*.06,-.17,.47+s*.085)

def ears(w,z,c):
    for s in (-1,1):
        with at(s*w*.31,0,z):
            loft([(-.04,.49,.36,.12),(.36,.14,.16,.06,s*.11,0),(.4,.08,.08,.03,s*.11,0)],c,2)

def fridge(c,trim):
    box(1.54,1.38,1.04,c,.2,.1)
    box(1.47,1.31,.08,trim,.16,z=1.04)
    box(1.54,1.38,2.09,c,.21,.12,z=1.12)
    for z in (.72,1.32): box(.64,.13,.1,trim,.06,x=-.23,y=-.69,z=z)
    ears(1.54,3.21,c)

def washer(c,trim):
    box(1.53,1.36,1.75,c,.2,.12)
    button(.585,trim,0,-.65,.76,.15)
    button(.45,glass,0,-.8,.76)
    box(1.23,.09,.24,trim,.04,y=-.68,z=1.4)
    button(.09,white,.42,-.72,1.52)

def tv(c):
    box(1,.49,.13,c,.16)
    box(1.85,.61,1.31,c,.2,.18,z=.13)
    box(1.56,.16,1.04,glass,.08,.075,y=-.27,z=.27)
    ears(1.85,1.44,c)

def ring_fan(r,c):
    disc(.45,.16,silver)
    disc(.32,.8,c,z=.16)
    disc(.34,.17,silver,z=.78)
    circle(r,.155,silver,.92+r,n=36)
    circle(r,.069,c,.92+r,-.115,36)

def vacuum(c):
    box(.85,.5,.27,c,.13,.09,y=-.18)
    disc(.085,1.68,silver,z=.26)
    disc(.24,.61,c,z=1.89)
    disc(.26,.21,silver,z=2.43)
    tube([(0,0,2.58),(0,.36,2.52),(0,.26,2.06),(0,0,2.06)],.08,ink)

def dryer(c):
    disc(.125,.81,silver)
    button(.31,c,0,.44,.9,.91)
    button(.24,silver,0,-.47,.9,.1)
    button(.155,ink,0,-.57,.9)
