"""옷 매장 공용 부품. 옷은 밑단 가운데가 원점, 앞면 -y."""
from shop_kit import *

SKIN = mat('F1E6D6')      # 마네킹


def jacket(c, trim=None, h=1.05, w=.86, puffy=False, open_=None, buttons=None, hood=False, belt=None, flare=1.0):
    """웃옷·외투. h 를 늘리면 긴 외투. puffy 패딩, open_ 안에 보이는 옷 색, flare 밑단 퍼짐"""
    trim = c if trim is None else trim
    d = w*.56
    if puffy:
        n = max(3, round(h/.27))
        rows = []
        for i in range(n):
            z, k = i*h*.9/n, h*.9/n
            f = .98-.05*i/n
            rows += [(z+.01, w*f*.93, d*f*.9, .16), (z+k*.3, w*f*1.06, d*f*1.12, .2), (z+k*.75, w*f*1.06, d*f*1.12, .2)]
        rows += [(h*.92, w*.84, d*.86, .17), (h, w*.42, d*.6, .13)]
        loft(rows, c, 2)
    else:
        loft([(0, w*.9*flare, d*.86*flare, .14), (.04, w*.97*flare, d*.96*flare, .17), (h*.5, w*.9, d*.92, .17),
              (h*.82, w*.95, d*.94, .17), (h*.94, w*.76, d*.8, .15), (h, w*.4, d*.56, .11)], c, 2)
    top = h-.02
    for s in (-1, 1):
        arm = flow([(s*w*.36, 0, h-.17), (s*w*.54, -.01, h-.36), (s*w*.62, -.04, h-.62), (s*w*.61, -.09, h-.86)], 2)
        if puffy: tube(arm, [.17 if i % 2 else .135 for i in range(len(arm))], c, 8)
        else: tube(arm, [.155-.035*i/(len(arm)-1) for i in range(len(arm))], c, 8)
        ball(.125, trim, s*w*.61, -.09, h-.87, 8, .7)
    if open_ is not None:
        slab([(-.13, h*.97), (-.05, h*.45), (.05, h*.45), (.13, h*.97)], .05, open_, .015, -d*.5)
    for s in (-1, 1):      # 앞섶
        tube([(s*(.15 if open_ is not None else .02), -d*.45, h*.95), (s*(.05 if open_ is not None else .02), -d*.51, h*.5), (s*.03, -d*.49*flare, .06)], .026, trim, 5)
    if buttons is not None:
        for i in range(3): ball(.04, buttons, .08, -d*.53, h*(.2+.17*i), 6)
    if hood: tube([(.26*cos(2*pi*i/14), .08+.2*sin(2*pi*i/14), top+.05+.07*sin(2*pi*i/14)) for i in range(14)], .115, trim, 8, True)
    else: tube([(w*.2*cos(2*pi*i/12), d*.28*sin(2*pi*i/12), top) for i in range(12)], .055, trim, 6, True)
    if belt is not None:
        loft([(h*.42, w*.93, d*.95, .17), (h*.42+.1, w*.93, d*.95, .17)], belt, 2)
        box(.14, .06, .13, mat('DDB65C', METAL), .03, .02, y=-d*.5, z=h*.41)
    for s in (-1, 1): box(.2, .035, .045, trim, .02, .012, x=s*w*.27, y=-d*.485*flare, z=h*.28)


def dress(top, skirt, trim, h=1.35, wide=.62, layers=3):
    """발레 치마 옷"""
    loft([(h*.52, .42, .32, .13), (h*.75, .56, .38, .15), (h*.92, .5, .34, .14), (h, .3, .22, .09)], top, 2)
    for i in range(layers):
        r, z = wide*(1-.13*i), h*(.12+.14*i)
        n = 18
        rows = [[(q*(1+(.07 if k % 2 else -.03)*(q > .3))*cos(2*pi*k/n), q*(1+(.07 if k % 2 else -.03)*(q > .3))*sin(2*pi*k/n), zz) for k in range(n)]
                for q, zz in ((r*.9, z-.02), (r, z), (r*.93, z+.06), (r*.6, z+.22), (.19, h*.56))]
        skin(rows, skirt)
    tube([(.225*cos(2*pi*i/14), .18*sin(2*pi*i/14), h*.56) for i in range(14)], .045, trim, 6, True)
    for s in (-1, 1): ball(.12, top, s*.27, 0, h*.9, 8)


def mannequin(z, base, make, neck=1.05, r=.42):
    """받침대에 세운 옷. make() 가 옷을 만든다. neck: 옷 높이"""
    disc(r, .12, base, e=.04, seg=20)
    tube([(0, 0, .1), (0, 0, z+.2)], .06, base, 8)
    with at(0, 0, z):
        make()
        disc(.1, .16, SKIN, z=neck-.04, seg=10)
        ball(.105, SKIN, 0, 0, neck+.12, 10, .6)


def rail(w, h, color, clothes, long_=1.05, feet=True):
    """옷걸이 봉. clothes: 옷을 만드는 함수들. 옷은 옆으로 걸린다"""
    if feet:
        for s in (-1, 1):
            tube([(s*w/2, 0, .08), (s*w/2, 0, h)], .07, color, 8)
            box(.16, 1.05, .13, color, .06, .04, x=s*w/2)
            ball(.1, color, s*w/2, 0, h+.02, 10)
    tube([(-w/2, 0, h), (w/2, 0, h)], .055, color, 8)
    n = len(clothes)
    k = (w-.55)/n
    for i, make in enumerate(clothes):
        x = -(w-.55)/2+k*(i+.5)
        tube(flow([(x, 0, h-.27), (x, 0, h-.12), (x, .06, h+.04), (x, 0, h+.09), (x, -.05, h+.03)], 2), .02, mat('C9CDD2', METAL), 5)
        with at(x, 0, h-.24-long_, turn=78): make()


def folded(colors, s=1, collar=None):
    """개어 쌓은 옷. 앞면 -y"""
    with at(size=s):
        for i, c in enumerate(colors):
            box(.78-.02*(i % 2), .62, .15, c, .1, .06, z=.135*i, x=.012*(-1)**i)
        z = .135*len(colors)+.01
        c = colors[-1] if collar is None else collar
        for k in (-1, 1): tube([(0, -.22, z), (k*.12, -.06, z+.01), (k*.09, .1, z)], .032, c, 5)
        ball(.03, c, 0, -.27, z, 6)


def standing_mirror(frame_color, outline=None, h=2.5, w=1.05):
    """세워 두는 전신 거울. 앞면 -y"""
    o = outline or [(x, z+h/2+.1) for x, z in rr(w, h, .2, 4)]
    with at(0, 0, 0, tilt=-6):
        slab(o, .14, frame_color, .045)
        slab(_in(o, .1), .16, mat('CFE3EC', GLOSS), .01)
        lo, hi = min(p[1] for p in o), max(p[1] for p in o)
        m = (lo+hi)/2
        for x, k in ((-.12, .42), (.08, .26)): tube([(x-k*.35, -.09, m+.2-k), (x+k*.35, -.09, m+.2+k)], .022, mat('FFFFFF'), 5)
    tube([(0, .32, h*.62), (0, .8, .05)], .05, frame_color, 8)


def _in(p, k):
    from shop_kit import _inset
    return _inset(p, k)
