"""Claude's style test: Copper Finch, a stranded cart and a debt ledger.

Reuses the run 2 walking rig, the run 4 prop canvas and the run 8 icon canvas.
Run from the repository root: python -B art/hd/_work/run11/draw.py
"""
import importlib.util
import sys
from pathlib import Path

RUNS = Path(__file__).resolve().parents[1]


def load(label, path):
    sys.path.insert(0, str(path.parent))
    spec = importlib.util.spec_from_file_location(label, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    sys.path.pop(0)
    return module


people = load("people", RUNS / "run2" / "draw.py")
props = load("props_common", RUNS / "run4" / "common.py")
goods = load("goods_draw", RUNS / "run8" / "draw.py")

# --- Copper Finch: gunmetal long coat, copper waistcoat, plumed hat, cane ---------
FINCH = "copper_finch"
HAT = people.FACE | dict(o=0, s=40, m=3, l=41, h=4)
# Rows are front, left, right, back. Stamped at x=3, over the empty rig head.
HATS = (
    '''
    .........PQ.
    ...lhh..PQg.
    ..lhhmmPPg..
    ..hlmmssgr..
    ..gPPPggro..
    lhhllmmmmsso
    .ooopkkvooo.
    ...gbebeg...
    ...gkbbar...
    ....rggr....
    ''',
    '''
    .........PP.
    ...lhh.PPQg.
    ..lhhmPQPg..
    ..hlmmsgg...
    ..gPPPggr...
    hhllmmmmsso.
    .oookkggoo..
    ...bebagr...
    ..kbbaarr...
    ...ggrr.....
    ''',
    '''
    .PQ.........
    .gPQP.lhh...
    ..gPPhhmms..
    ...ggllmms..
    ...gPPPggr..
    .hhllmmmmsso
    ..oogrkkooo.
    ...rgabeb...
    ...rraabbv..
    .....rrgg...
    ''',
    '''
    ..QP........
    ..gPQ.lhh...
    ...gPPhhmm..
    ...rgllmmss.
    ...gPPPggro.
    lhhllmmmmsso
    .ooooooooso.
    ...gPggr....
    ....ggrr....
    ''',
)
people.HEADS[FINCH] = ('.',) * 4
people.CLOTH[FINCH] = (0, 40, 3, 41, 4, 0, 17, 36, 18)
people.FRONTS[FINCH] = '''
    ..f6g...
    .lhPgmso
    .lhPPgso
    .hlQPgso
    .lmPPgso
    .lmQgrso
    .hlmosmo
    .hlmosmo
    .lmmo.so
    .PPg..go
    '''
people.BACKS[FINCH] = '''
    ..lmms..
    .hlmmso.
    .hllmsso
    .lllmsso
    .lgPPgso
    .hllmmso
    .hlmosso
    .llmosso
    .lmmosso
    .PPg.ggo
    '''
people.PROFILES[FINCH] = (
    'fglmso PhlmsO PhlmsO glhmso gPPggo .hlmso .hlmsso .llmsso .lmmsso .PPgggo'.replace('O', 'o'),
    'shlmgf shlmmP shlmmP shlmmg ogPPPg .shlmm sshlmm sshlmm sslmmm oggPPP',
)


def finch(face, phase):
    im = people.person(FINCH, face, phase)
    y = 1 + people.GAIT[phase]
    # A cane that plants on the same beat as the hired trader's staff.
    x = (3, 4, 14, 14)[face]
    toe = people.STAFF_TOE[phase]
    people.stroke(im, [(x, y + 14), (x, toe)], 17)
    people.stamp(im, x - 1, y + 13, 'RQ .Q')
    people.stamp(im, 3, y - 1, HATS[face], HAT)
    return im


# --- Stranded cart: one wheel off, load slid into the road ------------------------
def wheel(c, x, y, rx, ry):
    c.draw.ellipse((x-rx, y-ry, x+rx, y+ry), outline=props.PALETTE[17], width=1)
    c.draw.ellipse((x-rx+1, y-ry+1, x+rx-1, y+ry-1), outline=props.PALETTE[20], width=1)
    c.line(19, (x-rx+2, y), (x+rx-2, y))
    c.line(19, (x, y-ry+2), (x, y+ry-2))
    c.dot(22, x, y)
    c.line(39, (x-rx+2, y-ry+2), (x-1, y-ry+1))


def sack(c, x, y, w):
    c.poly(17, (x, y+6), (x+1, y+2), (x+3, y), (x+w-3, y), (x+w-1, y+2), (x+w, y+6), (x+w-1, y+7), (x+1, y+7))
    c.poly(30, (x+1, y+5), (x+2, y+2), (x+4, y+1), (x+w-3, y+1), (x+w-2, y+3), (x+w-1, y+6), (x+2, y+6))
    c.line(22, (x+2, y+4), (x+3, y+2), (x+5, y+1))
    c.line(29, (x+3, y+6), (x+w-2, y+6), (x+w-2, y+4))


def stranded_cart():
    c = props.Cel((42, 27))
    c.shadow(20, 23, 19, 3)
    # Far shaft and bed, pitched down towards the missing wheel.
    c.line(17, (31, 17), (40, 22), width=2)
    c.line(19, (31, 16), (39, 21))
    sack(c, 8, 1, 10)
    sack(c, 17, 4, 10)
    c.poly(17, (3, 6), (6, 5), (33, 14), (33, 22), (30, 23), (3, 14))
    c.poly(19, (4, 7), (32, 16), (32, 21), (30, 22), (4, 13))
    c.line(21, (4, 7), (32, 16))
    c.line(38, (4, 8), (31, 17))
    c.line(17, (4, 10), (31, 19))
    c.line(20, (4, 11), (14, 14))
    c.line(37, (15, 15), (31, 20))
    for x, y in ((9, 8), (18, 11), (27, 14)):
        c.line(17, (x+1, y), (x+1, y+7))
        c.line(39, (x, y), (x, y+6))
    wheel(c, 9, 18, 6, 6)
    # Bare axle, snapped short.
    c.line(17, (25, 21), (28, 24), width=2)
    c.dot(22, 28, 24)
    # The lost wheel lies flat, with a burst sack beside it.
    wheel(c, 35, 23, 6, 3)
    sack(c, 17, 18, 9)
    for x, y, color in ((15, 25, 27), (17, 26, 26), (19, 25, 27), (22, 26, 27), (24, 25, 26), (26, 26, 27)):
        c.dot(color, x, y)
    return c.image


# --- Debt ledger: a slim bound book with copper corners, a label and a wax seal ----
def debt_ledger(s):
    s.p(0, (3, 7), (21, 2), (24, 3), (29, 23), (28, 26), (10, 30), (7, 28))
    # Page block shows along the right and bottom edges.
    s.p(30, (21, 4), (23, 4), (28, 23), (27, 25), (10, 29), (8, 27))
    s.l(7, (22, 4), (27, 23))
    s.l(7, (9, 28), (26, 24))
    s.l(29, (10, 29), (26, 25))
    # Cover and darker spine.
    s.p(23, (4, 7), (20, 3), (25, 22), (9, 27))
    s.p(24, (7, 7), (20, 4), (24, 21), (11, 25))
    s.l(25, (8, 7), (19, 4))
    s.p(1, (4, 7), (6, 7), (11, 26), (9, 27))
    # Copper corners.
    s.p(26, (17, 4), (20, 3), (21, 7))
    s.p(26, (24, 18), (25, 22), (21, 23))
    s.dot(27, (19, 4), (24, 21))
    # Paper label with a tally, sealed below in dark wax.
    s.p(7, (9, 10), (18, 8), (19, 13), (10, 15))
    s.l(4, (11, 11), (16, 10))
    s.l(4, (11, 13), (15, 12))
    s.p(26, (14, 18), (17, 17), (19, 19), (18, 21), (15, 22), (13, 20))
    s.p(27, (15, 18), (17, 18), (17, 19), (15, 20))


def main():
    people.save_walk(FINCH, (18, 24), 8, finch)
    stranded_cart().save(props.HD / "sprites" / "stranded_cart.png")
    sprite = goods.Sprite()
    debt_ledger(sprite)
    sprite.image.save(props.ART / "items" / "debt_ledger.png")
    goods.small_sprite(sprite.image, "debt_ledger", 16).save(props.ART / "icons" / "debt_ledger.png")


if __name__ == "__main__":
    main()
