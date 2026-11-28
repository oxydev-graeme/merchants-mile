"""Native-pixel transport poses. Layer the harness and load over the running gear."""
from PIL import ImageOps

from atelier import blank, dot, line, save, stamp


SIZES = {'pack_mule': (14, 12), 'camel': (16, 16),
         'hand_cart': (14, 10), 'ox_wagon': (22, 16)}

# Profiles face left. Clear pixels between the muzzle and chest, and above
# the back, carry the silhouettes even where the coat matches the terrain.
MULE = {
    'left': """
...O..R
...YC.O
...COCO.RRR
..CKCCOEFEEOC
.CYROOBBBOCYYO
hIsROOYPYOYCCO
sR..OCYCYOCYCR
....ROCCgOROOR
....OODRRROCRD
""",
    'down': """
...O.....O
...CY...OC
....CO.OYR
...EECOCODR
..ECYCOYCOYR
..CYYOKCKOCR
..CYCROYROCR
..OCCOshsOCR
...ROOsDsRR
""",
    'up': """
....C....O
....YO..CO
.....CROO
...RFEEEEER
..CYYCBBCCYR
..YPYCrrCYCR
..CYCYOOCCCR
..OCOCOORCOR
...ROORDOOR
""",
}

CAMEL = {
    'left': """
....O
..CYYR
.YPKYC....CC
CYPOOC...YPPY
OO..YC..CYPPYC
....YC.tYYPYYtC
...YY.CutCYYCEEC
...CYCuOCCrrBFEB
....YYCOYPOOBFFB
....CYCOPYYCBEEB
.....CCOYYCCOBBO
.....OCCOOCOOOCC
""",
    'down': """
....O....O
....CYCCYO
.....YPYC
....OKPYKO
.....YPPY
.....sRRs
....tYYYCtC
...uPCYYCEEB
..uPYCYYCBFEB
..tPYOYYOEEEB
..tCCOYYOEEEB
...OOOCCOBBB
""",
    'up': """
.....O...O
.....YY.CY
.....CYYYC
......OCC
.....CYPPY
....CYPWPYC
...tYYPPYYuC
..uYttYYYtEEB
..YPYCOYCBFEB
..CYYOYYOEFEB
..OCCYYCCEEEB
...ROCYOOCBB
""",
}


def hoof_pair(im, hips, top, sole, step, side, coat, shadow):
    # Diagonal pairs trade support. The far shins stop one pixel above
    # the near hooves so four legs can fit under a fourteen-pixel animal.
    stride = step - 1
    for i, x in enumerate(hips):
        swing = stride if i == 0 else -stride
        if side:
            far_x = x + 2
            line(im, [(far_x, top), (far_x, top+1),
                      (far_x-swing, sole-1)], shadow)
            dot(im, far_x-swing, sole-1, 'D')
            end = x + swing
            y = sole - int(swing == 1)
        else:
            end = x
            y = sole - int(swing < 0)
        line(im, [(x, top), (x, top+1), (end, y-1)], coat)
        stamp(im, 'RD', end-1, y)


def animal(name, view, step):
    w, h = SIZES[name]
    side = view == 'left'
    im = blank(w, h)
    if name == 'pack_mule':
        hoof_pair(im, (5, 10) if side else (5, 9), 8, h-1, step, side, 'O', 'R')
        stamp(im, MULE[view])
        if side:
            stamp(im, 'R R D', 13, 5)
        if view == 'up':
            stamp(im, 'D RD D', 7, 7)
    else:
        hoof_pair(im, (6, 13) if side else (5, 10), 11, h-1, step, side, 'Y', 'O')
        stamp(im, CAMEL[view])
        if side:
            stamp(im, 'O O R', 15, 10)
        if view == 'up':
            stamp(im, 'C O R', 8, 10)
    return im


def wheel(im, x, y, step):
    # The rim stays planted. The spokes change angle around the axle pin.
    stamp(im, ('.DDD.', 'DOROD', 'DRsRD', 'DOROD', '.DDD.'), x, y)
    spoke = (((1, 1), (3, 3)), ((2, 1), (2, 3)), ((3, 1), (1, 3)))
    for dx, dy in spoke[step]:
        dot(im, x+dx, y+dy, 'C')


def edge_wheel(im, x, bottom, step):
    stamp(im, ('dR', 'RD', 'RD', 'DD'), x, bottom-3)
    dot(im, x, bottom-3+step, 's')


CART = {
    'left': """
........O..R
.......YPOtCO
......YPPhuPYR
.....CYPYsYhCR
.....CYYYYCCCR
.....ROROOOORD
""",
    'down': """
.....O..r
....YPOtut
...YPPhCYPC
..YPPYsYPYCO
..CYYCCCCOOR
..OCYYYYCCOR
..ROOROOORRD
""",
    'up': """
...C......C
...O......R
...OCCO..OR
...YPPYCruu
..CYPYYOYPYC
..YCCYYYYCCO
..OCYYYYCCOR
..ROCOOOOCOD
""",
}


def cart(view, step):
    im = blank(*SIZES['hand_cart'])
    # The loaded box rocks by one pixel over a fixed axle.
    lift = int(step == 1)
    if view == 'left':
        stamp(im, 'D D', 11, 6)
        line(im, [(2, 4), (7, 3+lift)], 'O')
        dot(im, 2, 4, 'Y')
        stamp(im, CART[view], 0, lift)
        line(im, [(0, 8), (6, 6+lift)], 'O')
        dot(im, 0, 8, 'Y')
        wheel(im, 7, 5, step)
    else:
        for x in (1, 11):
            edge_wheel(im, x, 9, step)
        stamp(im, CART[view], 0, lift)
        if view == 'down':
            for x in (5, 8):
                line(im, [(x, 6+lift), (x, 9)], 'O')
                dot(im, x, 9, 'R')
    return im


# The bow hoops curve over the linen tilt. The rear flap is tied open.
TILT_SIDE = """
....hhhhhhh
..hIWWWhWWWhh
.hIWWWIWWWIWWs
.IWIIWhWWWhWIh
hWhssWhWWWhWIh
hIDRshIIWIhIIh
sRDRRhIIhIhIhs
sRDDRhIhhhhhsO
OCOCCYYYYYCCCO
ROOOOCOOOOCOOR
"""
OX_SIDE = """
Y.....P
PYO..hP
.CYhhPh
..YWWCOCC
..KWYCCCOOO
.sIWCORCYCO
.sshOROCYOO
....ROROOOR
"""
TILT_FRONT = """
....hhhh
..hIWWWWIh
.hIWWIIWIhh
.IWIhsshWIh
hWWsRRRROWhs
hWIsDDDRRIhs
hWIsDDDRRIhs
sIIhDDDRRshs
.OYYYYYCCCO
.ROOCCOOOOR
"""
TILT_BACK = """
....hhhh
..hIWWWWIh
.hIWWWWWIhh
.IWIhIIhWIh
hWWIhIIhWIhs
hWIIhIIhWIhs
hWIIsDhIWIhs
sIIhDDDhIIhs
.OYYYYYCCCO
.ROCCOOOCOR
"""
OX_FRONT = """
W.......W
hP.rrr.Ph
.OhYIYhO
..tYWCu
.rKIYKOt
.rrhhOtr
..sdhsO
..DRDs
"""


def wagon(view, step):
    im = blank(*SIZES['ox_wagon'])
    lift = int(step == 1)
    if view == 'left':
        hoof_pair(im, (4, 8), 12, 15, step, True, 'C', 'R')
        stamp(im, TILT_SIDE, 8, 1+lift)
        line(im, [(4, 9), (12, 11)], 'R')
        stamp(im, OX_SIDE, 0, 5)
        # Wooden yoke across the withers, trace passing back to the axle.
        stamp(im, 'YC OR', 6, 8)
        line(im, [(7, 10), (12, 11)], 'C')
        wheel(im, 10, 11, step)
        wheel(im, 17, 10, step)
    elif view == 'down':
        for x in (4, 16):
            edge_wheel(im, x, 12, step)
        stamp(im, TILT_FRONT, 5, lift)
        hoof_pair(im, (8, 13), 12, 15, step, False, 'C', 'R')
        stamp(im, 'OCCOCOOR CYYYCCCO RCCCCOOR', 7, 8)
        stamp(im, OX_FRONT, 6, 6)
    else:
        # Beyond the front bow, only the ox's poll and horn tips show.
        stamp(im, 'W.......W hP.rrr.Ph .OhYIYhO ..tYIYu ...rur', 6, 0)
        for x in (4, 16):
            edge_wheel(im, x, 15, step)
        stamp(im, TILT_BACK, 5, 3+lift)
        stamp(im, 'ROOOOOOOOR', 6, 13+lift)
    return im


def render(name, face, step):
    view = 'left' if face == 'right' else face
    if name == 'hand_cart':
        im = cart(view, step)
    elif name == 'ox_wagon':
        im = wagon(view, step)
    else:
        im = animal(name, view, step)
    if face == 'right':
        im = ImageOps.mirror(im)
        # Light the upper left on the returning profiles.
        glints = {'pack_mule': (2, 4, 'Y'), 'camel': (2, 7, 'F'),
                  'hand_cart': (2, 2+int(step == 1), 'P'),
                  'ox_wagon': (2, 3+int(step == 1), 'W')}
        dot(im, *glints[name])
    return im


def build():
    for name, (w, h) in SIZES.items():
        sheet = blank(w*3, h*4)
        for row, face in enumerate(('down', 'left', 'right', 'up')):
            for step in range(3):
                sheet.paste(render(name, face, step), (w*step, h*row))
        save(sheet, 'sprites', name+'_walk')
        save(render(name, 'left', 1), 'sprites', name)


if __name__ == '__main__':
    build()
