"""Hand-drawn villagers at the merchant's 12 × 16 world scale."""
from PIL import ImageOps

from atelier import blank, dot, line, save, stamp

# Body cels end at row 12. The boot and sleeve cels are placed around them
# to give each direction a contact on either foot and a flat-footed idle.
BODIES = {
    'villager_a': {
        'down': """
            .....GG.....
            ...GLLLLG...
            ...LHPPhG...
            ..GLPYYOGG..
            ..GPYDYOGG..
            ..GGCYOGJG..
            ...LrGGrr...
            ...utttrr...
            ..trWPPrrr..
            ..tvWWPrvr..
            ..uvWPsUUr..
            ..vvWPsUUV..
            .vUvWPsUUUV.
        """,
        'left': """
            ....GG......
            ...GLLLG....
            ..GHPPLL....
            ..PYCLLGG...
            .YYDOLLGG...
            ..YCOGLLJ...
            ...GrrLGJ...
            ...trrrV....
            ..WPvUrV....
            ..WPvUUV....
            ..WPUUUVV...
            .WPvUUUVV...
            .hPvUUUVVV..
        """,
        'up': """
            .....GG.....
            ...GLLLLG...
            ...LHHLLG...
            ..GLHLLLGG..
            ..GLLLLGGG..
            ..GLLGGGJG..
            ...LGGJrJ...
            ...tttrrr...
            ..ttvurrVr..
            ..ttvrrrVr..
            ..uvUvrUUr..
            ..vUvUrUUV..
            .vUvUUrUUUV.
        """,
    },
    'villager_b': {
        'down': """
            ....AAA.....
            ...ASSSAA...
            ..ASTSSSA...
            ..AAASAAA...
            ...PYYCO....
            ...YDYDO....
            ..sTWIIs....
            ...TIIS.....
            ..MLLLMGGG..
            ..MLCMGGGG..
            ..MLCMGGGG..
            ..MCCCCCOG..
            ...MMMGGG...
        """,
        'left': """
            ....AAA.....
            ...ASSSAA...
            ..ASTSSSA...
            .AAAASAAA...
            ..PYDCOA....
            .PYCTIs.....
            ..TIITs.....
            ...TMGGG....
            ...MLMGG....
            ...MLMGG....
            ..MMLMGGG...
            ..MCCCCRG...
            ..MMMGGGG...
        """,
        'up': """
            ....AAA.....
            ...ASSSAA...
            ..ASTSSSA...
            ..ASSAAAS...
            ...shsds....
            ...TTSS.....
            ....CO......
            ...MLLGGG...
            ..MLLMGGGG..
            ..MLMGGMGG..
            ..MLMGGGGG..
            ..MCCCCCOG..
            ...MMMGGG...
        """,
    },
    'villager_c': {
        'down': """
            ....RRRR....
            ...ROOORR...
            ...OPYYCR.h.
            ...YPYYCRhs.
            ...YDYDOhhs.
            ....CYOhhhs.
            ...gYCPhhss.
            ..YggCPPhsd.
            ..CCBSOPsd..
            ...SSABOC...
            ...STSSA....
            ...RCCRRA...
            ...SAAANA...
        """,
        'left': """
            ....RRRR....
            ...ROOORR...
            ...OPYYCR...
            ..YPYDORRhs.
            .YYCOORhhss.
            ..CYCCPhhsd.
            ...gYPhhhsd.
            ...ggOPhssd.
            ..YgBOhsd...
            ...SAAAR....
            ...STASA....
            ...RCCRRA...
            ...SSABAA...
        """,
        'up': """
            ....RRRR....
            ...ROOORR...
            ...OCOORR...
            ...COORRRhs.
            ...OROORhhs.
            ....CYOhhhs.
            ...gYPhhhhss
            ..YYPhhhhssd
            ..CCShhhhsd.
            ...SSshhssd.
            ...STShhsd..
            ...RCORRA...
            ...SSABAA...
        """,
    },
    'pedlar': {
        'down': """
            ....dddd....
            ...dshssdd..
            ...shssddd..
            ..dCCCOOdd..
            .dhhssddddd.
            dssdddddddR.
            .DPPYYORCRD.
            .ROYCYOCCCD.
            .OROrttRrAD.
            .FRtYrrRAID.
            .FOrCrrOTSD.
            .OOrttrORD..
            ...rrDrVD...
        """,
        'left': """
            ...dddd.....
            ...dhsssdd..
            ...hssdddRR.
            ..dCCCddCRD.
            .shhssssCRD.
            dssddddROORD
            ..PYDCOCCORD
            .YPYCOYPCCRD
            ..YCOOROttrD
            ..trrCOOutOD
            ..rttrOFTAAD
            ..rtrrOFTSAD
            ...rrVRCORD.
        """,
        'up': """
            ....dddd....
            ...dshssdd..
            ...shssddd..
            ..dCCCOOdd..
            .dhhssddddd.
            dssdddddddR.
            .ROPYPPYORD.
            .OYYPPYYCRD.
            .RCCOCCCORD.
            .ROOROOOrAD.
            .OFEOCYOAID.
            .OEFORYOTSR.
            .DRRRRRRRRD.
        """,
    },
}

SLEEVE_FABRIC = {
    'villager_a': ('t', 'r'),
    'villager_b': ('M', 'G'),
    'villager_c': ('Y', 'C'),
    'pedlar': ('t', 'r'),
}
TROUSERS = {
    'villager_a': ('V', 'K'),
    'villager_b': ('s', 'd'),
    'villager_c': ('S', 'A'),
    'pedlar': ('r', 'V'),
}


def boot(im, hip, toe, sole, trouser, near):
    line(im, [(hip, 11), ((hip + toe + 1) // 2, 13), (toe + 1, sole - 1)], trouser)
    stamp(im, 'OR' if near else 'RD', toe + 1, sole - 1)
    stamp(im, 'ORD' if near else 'RDD', toe, sole)


def broad_pose(name, face, phase):
    im = blank(12, 16)
    # Looking at the front, the actor's left foot is on the right of the cel.
    back = face == 'up'
    reaches = ((15,14),(15,15),(14,15)) if back else ((14,15),(15,15),(15,14))
    for i, x in enumerate((3, 7)):
        boot(im, x, x, reaches[phase][i], TROUSERS[name][i], i == 0)
    stamp(im, BODIES[name][face])
    for i, (shoulder, hand) in enumerate(((3,2),(8,9))):
        y = 10 + (reaches[phase][1-i] == 15 and phase != 1)
        fabric = SLEEVE_FABRIC[name][i]
        line(im, [(shoulder, 8), (hand, 9), (hand, y-1)], fabric)
        stamp(im, 'YC' if i == 0 else 'CO', hand - i, y)
        if name == 'villager_c':
            dot(im, hand, y-1, 'P' if i == 0 else 'Y')
    if name == 'villager_b':
        # Held in the right hand, which swaps sides between front and rear.
        x = 1 if face == 'down' else 10
        tip = 15 if phase != 2 else 14
        line(im, [(x, 10), (x, tip)], 'R')
        stamp(im, 'YC' if face == 'down' else 'CO', x, 10)
        dot(im, x, tip-1, 'O')
    return im


def profile_pose(name, face, phase):
    im = blank(12, 16)
    left = face == 'left'
    # The anatomical left foot is closest in the left-facing view.
    near, far = ((2, 7), (4, 5), (7, 2))[phase if left else 2-phase]
    boot(im, 5, far, 15 if phase == 1 or far < near else 14, TROUSERS[name][1], False)
    boot(im, 5, near, 15 if phase == 1 or near < far else 14, TROUSERS[name][0], True)
    if name == 'villager_b' and left:
        # The stick is partly hidden behind the body in this profile.
        x = (2, 2, 1)[phase]
        line(im, [(x, 10),(x, 15)], 'R')
        dot(im, x, 10, 'C')
    stamp(im, BODIES[name]['left'])
    wrist = 3 if phase == 1 else (2 if near > far else 5)
    fabric = SLEEVE_FABRIC[name][0]
    line(im, [(5, 8), (4, 9), (wrist, 10)], fabric)
    stamp(im, 'YC', wrist, 11 if near < far and phase != 1 else 10)
    if name == 'villager_c':
        dot(im, wrist, 10, 'Y')
    if name == 'villager_b' and not left:
        x = (1, 2, 3)[phase]
        line(im, [(x, 10),(x, 15)], 'R')
        stamp(im, 'YC', x, 10)
    if left:
        return im
    im = ImageOps.mirror(im)
    # Repaint the upper-left reflection on the cap or the exposed pack edge.
    x, y, glint = {
        'villager_a': (4, 2, 'LL'),
        'villager_b': (4, 2, 'SS'),
        'villager_c': (1, 6, 'Ph'),
        'pedlar': (1, 5, 'YC'),
    }[name]
    stamp(im, glint, x, y)
    return im


def build():
    for name in BODIES:
        sheet = blank(36, 64)
        for row, face in enumerate(('down', 'left', 'right', 'up')):
            draw = broad_pose if face in ('down', 'up') else profile_pose
            for phase in range(3):
                frame = draw(name, face, phase)
                sheet.paste(frame, (12*phase, 16*row))
        save(sheet.crop((12, 0, 24, 16)), 'sprites', name)
        save(sheet, 'sprites', name + '_walk')


if __name__ == '__main__':
    build()
