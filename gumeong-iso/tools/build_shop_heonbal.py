import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_shoes import *

gray, ivory, iron, oak, tan = colors('A49E91','F4E9D2','625F58','B08764','E0BD91')
mint, lemon, red, blue = colors('72B4AF','F7BA49','DC786B','739AC9')
brass=mat('C49A58',METAL)
with counter(0,2.08,-90,3.13):
    till(3.13,ivory,gray,iron,'918C84')

with at(-.89,-.94,turn=0):
    box(3.74,.78,.33,gray,.2)
    disc(.43,.16,iron,z=.33)
    lathe([(.32,.49),(.19,1.49),(.21,1.65)],gray)
    box(3.42,.29,.22,iron,z=1.49)
    with at(0,-.12,1.6,tilt=90):
        disc(.48,.18,brass)
        disc(.397,.04,ivory,z=.18)
        tube([(0,0,.23),(.1,.3,.23)],.039,iron)
    for s,c in ((-1,mint),(1,lemon)):
        with at(1.64*s):
            disc(.12,.46,brass,z=1.55)
            lathe([(.28,1.98),(.69,2.08),(.94,2.29),(.9,2.37),(.79,2.29)],brass)
            with at(z=2.29,turn=12): chunky(1.58,c)

with at(-.12,-3.86):
    loft([(0,1.47,1,.14),(.84,.4,.84,.11)],gray)
    with at(z=.84,lean=-10):
        box(5.86,1.02,.15,oak)
        for i,c in enumerate((blue,red,lemon,mint)):
            with at((i-1.5)*1.44,0,.15,turn=15): low(1.31,c)
with at(3.23,3.36):
    box(2,1.7,.65,oak)
    box(2.08,1.78,.13,tan,z=.65)
    with at(z=.78,turn=33): high(1.52,blue)
for x,y,r in [(3.81,1.83,.44),(2.8,1.94,.32),(3.16,1.34,.27)]:
    with at(x,y,size=r):
        disc(1,1.45,iron,e=.13)
        disc(.35,.43,brass,z=1.45)
        disc(.62,.39,iron,z=1.88)
sign(rr(2,1.28,.29),iron,ivory,gray,spot=(-3.47,3.55,0))
finish('heonbal',30000,floor=lambda: bounded(lambda: floor(gray,[ivory,mat('DDCFB9')],6)))
