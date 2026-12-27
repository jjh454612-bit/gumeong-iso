"""Blender -b -P tools/build_guests.py -- animals4"""
from math import sin, cos, sqrt, pi, tau, exp
from random import Random
from mathutils import Vector

coats = dict(squirrel='D88B43', rhino='A1ADBD', gibbon='D9AB76', giraffe='F7BE58')

def build(kind, part, grid, ball, tube, patch):
    sq, rh, gi, gf = [kind == name for name in coats]
    fur = coats[kind]
    trim, cloth, pants = {
        'squirrel': ('96BF76','578A51','578A51'),
        'rhino': ('FFF1B9','FFCB43','4976A0'),
        'gibbon': ('A92E33','E4493E',fur),
        'giraffe': ('A2D8F6','6CB4DE','99603D')
    }[kind]
    cream, pink, brown, nail = 'FFE9BD','FFAB98','78422B','E3D9C8'
    palm = 'F1BD99'
    sides = (-1,1)
    rng = Random(97)

    def loft(c, rows, n=32):
        def point(u,v):
            z,w,d,*off = rows[round(v*(len(rows)-1))]
            return w*sin(tau*u), d*cos(tau*u)+(off or [0])[0], z
        grid(c,n,len(rows)-1,point)

    # Irregular tiles in surface coordinates, with quadratic fillets at each corner.
    def tile(c, surface, x,z,w,h, points=None):
        if points is None:
            count = rng.choice([4,5,5,6])
            phase = rng.uniform(0,1.4)
            points=[]
            for i in range(count):
                a=phase+i*tau/count+rng.uniform(-.19,.19)
                points.append((sin(a)*rng.uniform(.81,1.09),cos(a)*rng.uniform(.83,1.08)))
        ring=[]
        P=list(map(Vector,points))
        for i,p in enumerate(P):
            a=p.lerp(P[i-1],.24)
            b=p.lerp(P[(i+1)%len(P)],.24)
            ring.extend([a,(a+2*p+b)/4,b,b.lerp(P[(i+1)%len(P)],.34)])
        def point(u,v):
            dx,dz=ring[round(u*len(ring))]
            return surface(x+w*v*dx,z+h*v*dz)
        grid(c,len(ring),4,point,poles='center')

    def smile(y,z,w,depth,split=False):
        for s in sides:
            pts=[]
            for j in range(11):
                t=j/10
                height=z+.077*t*t-(.039*sin(pi*t) if split else 0)
                if split:
                    front=y-depth*t*t
                else:
                    cy,cz,a,b,h=(.741,1.665,.542,.451,.368) if rh else (.821,1.659,.467,.349,.353)
                    front=cy+b*sqrt(1-(w*t/a)**2-((height-cz)/h)**2)+.006
                pts.append((s*w*t,front,height))
            tube('90523D' if not rh else '485264',pts,[.014]*9+[.012,.005],8)

    # Full cheeks, tapered forehead. Surface decals follow the same profile.
    mid = 2.10 if gf else 1.98
    H = .846 if gf else .87
    W = .93 if gf else 1.00
    def head(t,z,offset=.012):
        k=(z-mid)/H
        r=sqrt(max(0,1-k*k))*(1-.065*k+.094*exp(-((k+.43)/.29)**2))+offset
        return W*r*sin(t), .849*r*cos(t), z
    grid(fur,56,36,lambda u,v:head(tau*u,mid-H*cos(pi*v),0),poles=True)
    if sq:
        for t in (-.31,0,.31):
            patch('97522F',lambda a,z:head(a,z),t,2.682,.091,.158 if t else .166)
        ball(cream,0,.548,1.59,.843,.375,.41,n=32)
    if gi:
        def face(u,v):
            a=tau*u
            depth=cos(v*pi*.68)
            v=sin(v*pi*.68)
            x=.826*v*sin(a)
            z=1.9+.633*v*cos(a)-.109*exp(-(x/.19)**2)*max(0,v*cos(a))**3
            return x,.57+.405*depth,z
        grid(cream,64,22,face,poles='center')
        for j in range(2):
            ball(fur,-.04+j*.154,0,2.817,.09,.102,.204-j*.048,.91)
    if gf:
        for row,(z,n,begin,w,h) in enumerate([(1.64,9,1.24,.205,.137),
                (1.969,8,1.07,.264,.197),(2.309,9,1.19,.225,.177),
                (2.601,12,.0,.238,.129),(2.817,9,.34,.286,.084)]):
            for i in range(n):
                t=begin+(tau-2*begin)*i/(n-1 if begin else n)
                if row==3 and i in (2,10): continue
                tile('BA692D',head,t+rng.uniform(-.045,.045),z+rng.uniform(-.046,.046),
                     w*rng.uniform(.72,1.14),h*rng.uniform(.78,1.08))
        loft(fur,[(.91,.38,.34),(1.12,.365,.33),(1.38,.436,.42)])
        for i in range(8):
            tile('BA692D',lambda t,z:((.388+.19*(z-1.12))*sin(t),(.355+.24*(z-1.12))*cos(t),z),
                 i*.785,1.183+.046*(i%2),.34,.109)
        for j in range(6):
            ball(brown,0,-.38-.072*j,1.22+.105*j,.104,.121,.122)
    for s in sides:
        if sq or gf:
            x,z = (.53,1.918) if sq else (.48,2.03) if gf else (.345,2.061)
            ball(cream,s*x,.621,z,.336 if not gi else .369,.24 if not gi else .28,.489 if not gi else .412,
                 s*.105,n=28,yaw=s*.36)
        if sq:
            ball(cream,s*.648,.501,1.65,.418,.319,.317,n=24,yaw=s*.52)
        # Folded ears and recessed lining
        x,y,z,w,d,h,a = ((.65,.01,2.702,.219,.15,.346,.38) if sq else
            (.836,0,2.695,.174,.13,.321,.705) if rh else
            (1.009,.082,2.018,.262,.151,.314,.32) if gi else
            (1.002,.007,2.619,.203,.143,.391,1.002))
        ball(fur,s*x,y,z,w,d,h,s*a,n=24)
        ball('EAA88B' if not rh else 'C38E92',s*(x+.018),y+d*.674,z+.013,w*.69,d*.39,h*.747,s*a,n=20)
        if gf:
            tube(fur,[(s*.319,0,2.716),(s*.37,0,2.941),(s*.423,0,3.177)],[.15,.101,.09],16)
            ball(brown,s*.421,0,3.164,.149,n=20)
        ex,ey,ez = (.463,.862,1.974) if sq else (.484,.752,1.955) if rh else (.374,.933,1.959) if gi else (.465,.867,2.026)
        ball('281D21',s*ex,ey,ez,.132,.082,.151,n=24,yaw=s*.31)
        ball('FFFFFF',s*ex-.032,ey+.071+s*.009,ez+.054,.034,n=12)
        bx,by,bz = (.731,.79,1.691) if sq else (.779,.609,1.665) if rh else (.552,.873,1.734) if gi else (.677,.688,1.741)
        ball(pink,s*bx,by-.021,bz,.142,.042,.082,yaw=s*.639,n=18)
    if rh:
        ball(fur,0,.741,1.665,.542,.451,.368,n=32)
        for s in sides:
            ball(fur,s*.301,1.071,1.714,.125,.067,.105,yaw=s*.51)
            ball('556077',s*.321,1.126,1.732,.051,.023,.044,yaw=s*.54)
        loft('FFF2D8',[(1.861,.181,.165,.943),(1.903,.203,.185,.953),
            (2.004,.157,.137,.998),(2.121,.105,.088,1.055),(2.262,.047,.042,1.088),
            (2.29,.003,.003,1.085)],24)
        smile(0,1.474,.368,0)
    elif gf:
        ball('F4C28A',0,.821,1.659,.467,.349,.353,n=32)
        for s in sides:
            ball('95502F',s*.183,1.105,1.795,.042,.021,.058,s*.51,yaw=s*.35)
        smile(0,1.491,.35,0)
    else:
        if gi:
            ball(brown,0,.976,1.827,.079,.044,.047,n=20)
            tube(brown,[(.013*i,.955+.00008*i*i,1.671+.00051*i*i) for i in range(-10,11)],.017)
        else:
            ball(cream,0,.827,1.687,.346,.183,.235,n=28)
            for s in sides:
                ball('FFFEED',.048*s,.941,1.516,.058,.043,.098)
            ball(brown,0,1.001,1.818,.139,.089,.089,n=20)
            tube(brown,[(0,1.005,1.785),(0,1.012,1.671)],.011)
            smile(1.013,1.671,.231,.049,True)


    ball(pants,0,0,.491,.586,.491,.283,n=28)
    profile=[(.47,.55,.48),(.495,.611,.527),(.532,.621,.532),(.65,.614,.524),
             (.81,.582,.501),(.94,.548,.468),(1.071,.481,.418),(1.142,.367,.332),(1.16,.23,.24)]
    if rh:
        profile=[(.47,.57,.48)]+[(.49+.046*j,.641-.166*(j/13)**2,.545-.131*(j/13)**2) for j in range(14)]+[(1.16,.345,.325)]
        loft(lambda u,v:trim if round(v*15-.5)%3==2 else cloth,profile,40)
    else:
        loft(lambda u,v:trim if v<.24 else cream if sq and v>.75 else cloth,profile)
    def chest(t,z,extra=.012):
        return (.632-.27*(z-.61)**2+extra)*sin(t),(.531-.39*(z-.61)**2+extra)*cos(t),z
    if sq:
        tile(trim,chest,0,.729,.338,.123,[(-1,1),(1,1),(.94,-.61),(0,-1),(-.94,-.61)])
        for s in sides:
            tube(cloth,[(s*.224,.445,.855),(s*.299,.399,1.02),(s*.36,.282,1.136),
                        (s*.363,0,1.171),(s*.334,-.382,1.011),(s*.28,-.431,.871)],.059,12)
            ball('F3AF47',s*.236,.499,.889,.045,.022,.045)
    if gf:
        for s in sides:
            tile(trim,chest,s*.291,1.046,.232,.121,[(-1,.64),(.79,1),(1,.05),(0,-1),(-1,.31)] if s>0 else
                 [(-.79,1),(1,.64),(1,.31),(0,-1),(-1,.05)])
        for z in (.611,.753,.895):
            ball(trim,0,chest(0,z)[1],z,.035)
    if gi:
        loft(cloth,[(.763,.13,.095,-.455),(.81,.344,.17,-.48),
                    (.975,.543,.254,-.46),(1.133,.637,.297,-.438),
                    (1.182,.61,.282,-.431),(1.193,.494,.249,-.422)])
        ball(trim,0,-.423,1.166,.536,.263,.07,n=24)
        tube(trim,[chest(0,z) for z in (.494,.622,.757,.894,1.04)],.022)
        for s in sides:
            tube(trim,[(s*.559,-.3,1.129),(s*.552,.113,1.156),(s*.32,.421,1.13),(0,.46,1.02)],.073)
            tube(cream,[(s*.238,.483,1.13),(s*.251,.523,.91)],.016)
            ball(cream,s*.251,.523,.91,.03)
        part('Bag')
        tube('995230',[chest(-.948+1.81*i/16,1.146-.569*i/16,.038) for i in range(17)],.036,12)
        # Leather satchel with a rounded flap and brass stud
        def bag(t,z):
            return .524+.174*sin(t),.379+.141*cos(t),z
        loft_bag=[(.397,.04),(.411,.137),(.453,.174),(.709,.174),(.75,.124),(.761,.004)]
        def satchel(u,v):
            z,r=loft_bag[round(v*5)]
            return .524+r*sin(tau*u),.379+.76*r*cos(tau*u),z
        grid('995230',24,5,satchel)
        tile('C7773B',bag,0,.665,1.48,.085,[(-1,1),(1,1),(1,-.45),(0,-1),(-1,-.45)])
        ball('FFBE4D',.524,.526,.621,.036)
    for s in sides:
        part('ArmL' if s<0 else 'ArmR')
        if gi:
            tube(fur,[(s*x,y,z) for x,y,z in [(.455,0,1.032),(.602,0,.996),(.768,.02,.861),
                 (.913,.101,.61),(.981,.176,.381),(.979,.211,.278),(.973,.22,.245)]],
                 [.114,.178,.194,.195,.184,.173,.116],20)
            ball(palm,s*.971,.225,.218,.143,.131,.146,n=20)
            for j in range(3):
                tube(palm,[(s*1.021,.149+j*.079,.237),(s*1.039,.169+j*.079,.145),
                        (s*.985,.181+j*.079,.117),(s*.922,.19+j*.079,.137)],
                        [.054,.055,.046,.018])
            ball(palm,s*.846,.294,.204,.054,.059,.099,s*.32)
        elif sq:
            tube(fur,[(s*.442,.016,1.028),(s*.626,.095,.946),(s*.74,.252,.784),
                      (s*.663,.411,.708),(s*.535,.512,.678)],[.148,.173,.166,.141,.121],18)
            ball(fur,s*.533,.514,.683,.144,.111,.121,s*.47)
            for j in range(3):
                ball(fur,s*(.445+j*.052),.568,.646-.028*j,.043,.051,.056)
        else:
            tube(fur,[(s*.489,0,1.018),(s*.672,.023,.821),(s*.789,.089,.586),(s*.812,.124,.501)],
                 [.149,.183,.166,.143],20)
            tube(lambda u,v:trim if (rh and .31<v<.56) or v>.78 else cloth,
                [(s*(.455+.251*i/8),.038*i/8,1.035-.246*i/8) for i in range(9)],
                [.114,.166,.196,.202,.205,.206,.207,.21,.204],24)
            if gf:
                for j in range(5):
                    tile('BA692D',lambda t,z:(s*(.775-.39*(z-.62))+.18*sin(t),.083+.174*cos(t),z),
                         j*1.25,.641+.054*(j%2),.463,.068)
            ball(brown if gf else fur,s*.807,.127,.502,.165,.164,.144)
            for j in (-1,1):
                ball(brown if gf else nail,s*.806+.064*j,.219,.428,.064,.069,.065)
        part('Left' if s<0 else 'Right')
        x=s*.289
        ball(fur,x,0,.255,.205,.196,.249)
        if not gi:
            ball(pants,x,0,.409,.283,.334,.206,n=24)
            loft_rows=[(.249,.216),(.26,.264),(.315,.267),(.325,.231)]
            grid(trim if sq else pants,24,3,lambda u,v:(x+loft_rows[round(3*v)][1]*sin(tau*u),
                 1.16*loft_rows[round(3*v)][1]*cos(tau*u),loft_rows[round(3*v)][0]))
        if gf:
            tile('BA692D',lambda t,z:(x+.209*sin(t),.201*cos(t),z),s*.455,.198,.364,.056)
        foot=brown if gf else palm if gi else fur
        ball(foot,x,.063,.099,.22,.279,.099,n=24)
        for j in (-1,0,1):
            ball(nail if rh else foot,x+j*.118,.264-.034*abs(j),.073,.089,.113,.069)
    if gi: return
    part('Tail')
    if sq:
        # Smooth swept plume, curling forward at the root and back at the tip.
        keys=[(0,-.244,.529,.116),(.237,-.667,.516,.189),(.509,-.953,.687,.26),
              (.671,-1.069,1.051,.346),(.802,-1.144,1.429,.415),(.914,-1.395,1.647,.441),
              (.956,-1.705,1.586,.364),(.924,-1.82,1.369,.246),(.872,-1.769,1.208,.134),
              (.842,-1.657,1.194,.012)]
        path=[]
        for i in range(len(keys)-1):
            a,b,c,d=[Vector(keys[min(len(keys)-1,max(0,j))]) for j in range(i-1,i+3)]
            for j in range(5):
                t=j/5
                path.append((2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3)*.5)
        path.append(Vector(keys[-1]))
        def plume(u,v):
            return cream if .407<u<.587 else '97522F' if min(u,1-u)<.19 else fur
        tube(plume,[p.xyz for p in path],[p.w for p in path],28)
    else:
        tube(fur,[(0,-.349,.565),(0,-.574,.463),(0,-.722,.408),(0,-.836,.396)],
             [.083,.061,.053,.019])
        ball(brown if gf else fur,0,-.826,.387,.091,.163,.083)

