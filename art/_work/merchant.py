"""Native 12 × 16 merchant cels. One phase describes the anatomical right leg."""
from PIL import ImageOps

from atelier import blank, dot, line, save, stamp

FACES = ('down', 'left', 'right', 'up')
# Measured from the highest pose. The loaded pack settles after the shoulders.
BODY_Y = (1, 2, 1, 0, 1, 2, 1, 0)
PACK_Y = (0, 1, 2, 1, 0, 1, 2, 1)
HEAD = {
    'down': """
        ....EEEE....
        ...EFFFFE...
        ..EFFTEEEB..
        ..EFEBBBBB..
        ..EBYPYOBB..
        ..BBYKCKBB..
        ...BCYCOB...
    """,
    'up': """
        ....EEEE....
        ...EFFFEE...
        ..EFTFEEEB..
        ..EFFEEEBB..
        ..EEEBBBBB..
        ...BEEBBBB..
        ..BEEEBBBB..
    """,
    'left': """
        ....EEE.....
        ...EFFFEB...
        ..EFTFEEEB..
        .EFFEEBBBB..
        ..YPCCEBB...
        .CYKOOBB....
        ..PCOOB.....
    """,
}
FRONT = """
    ...EOtttCB..
    ..EEWPtrEB..
    ..EEYCBBEB..
    ..EEBBCBEB..
"""
BACK = """
    ..EEEEBBBB..
    ..EFEEEBEB..
    ..EEEBEBBB..
    ..EEEBBEBB..
"""
PROFILE = """
    ..rttrEBB...
    ..EPtBEEB...
    ..EEBCBEB...
    ..EBCYBBB...
"""


def boot(im, hip_x, toe_x, sole_y, lit, profile=False, lifted=False):
    # A connected trouser leg under the split hem, then the leather ankle and toe.
    ankle = toe_x + int(profile)
    knee = (hip_x + ankle) // 2 - int(profile and lifted)
    line(im, [(hip_x, 10), (knee, 12), (ankle, sole_y - 1)], 'N')
    line(im, [(hip_x + 1, 10), (knee + 1, 12), (ankle + 1, sole_y - 1)], 'B')
    stamp(im, 'CO' if lit else 'OR', ankle, sole_y - 1)
    stamp(im, ('OD' if lit else 'RD') if lifted else ('ORD' if lit else 'RDD'),
          toe_x, sole_y)


def broad_pose(face, phase):
    im = blank(12, 16)
    body = BODY_Y[phase]
    pack = PACK_Y[phase]
    back = face == 'up'
    soles = (14, 14, 15, 15, 15, 15, 14, 13) if back else (15, 15, 15, 15, 14, 13, 13, 14)
    # The two lanes stay beneath the same hips through both weight transfers.
    for x in (3, 7):
        anatomical_right = x == (7 if back else 3)
        p = phase if anatomical_right else (phase + 4) % 8
        boot(im, x, x, soles[p], x == 3, lifted=soles[p] < 15)

    # Cloth between shoulders and hem stays filled through the rise.
    stamp(im, 'EEEBBCBB EEBCBCBB', 2, 10)
    stamp(im, BACK if back else FRONT, y=7 + body)
    # Each half of the hem clears the advancing thigh one cel later.
    lag = (phase - 1) % 8
    for x, offset, cloth in ((2, 0, 'EEBB'), (6, 4, 'BCBB')):
        local = (lag + offset + (4 if back else 0)) % 8
        tip = (12, 12, 12, 13, 13, 12, 12, 12)[local]
        right_leg = x == (6 if back else 2)
        sole_y = soles[phase if right_leg else (phase + 4) % 8]
        tip = min(tip, sole_y - 1)
        stamp(im, [cloth, 'BBBB' if x == 2 else 'BCBB'], x, tip - 1)
        dot(im, x - 1 if x == 2 else x + 3, tip - 1, 'E' if x == 2 else 'B')

    stamp(im, HEAD[face], y=body)
    if back:
        stamp(im, """
            .RRrrrR.
            OCYYYCOR
            CYPYYCOR
            CYCCgCOR
            OCYCOCOR
            .RORRRR.
        """, 2, 6 + pack)
    else:
        stamp(im, 'RO CC YO CO RO', 1, 5 + pack)

    for x in (1, 9):
        right_hand = x == (9 if back else 1)
        p = phase if right_hand else (phase + 4) % 8
        swing = (-1, -1, 0, 1, 1, 1, 0, -1)[p]
        wrist = 10 + (-swing if back else swing)
        line(im, [(x + 1, 8 + body), (x, wrist - 1)], 'E' if x == 1 else 'B')
        stamp(im, 'EB' if x == 1 else 'BN', x, wrist - 1)
        stamp(im, 'YC' if x == 1 else 'CO', x, wrist)
    return im


def side_pose(face, phase):
    im = blank(12, 16)
    body = BODY_Y[phase]
    # In the left profile the left leg is nearest the viewer.
    near = (phase + 4) % 8 if face == 'left' else phase
    far = (near + 4) % 8
    toes = (3, 4, 5, 6, 7, 6, 5, 4)
    soles = (15, 15, 15, 15, 15, 14, 13, 14)
    for p, lit in ((far, False), (near, True)):
        boot(im, 5, toes[p], soles[p], lit, profile=True, lifted=soles[p] < 15)

    # The underside of the far sleeve shows beyond the front edge of the coat.
    hand_x = toes[near] - 2
    line(im, [(4, 8 + body), (hand_x, 9), (hand_x, 10)], 'B')
    stamp(im, 'CO', hand_x, 10)
    hem_x = (1, 1, 2, 2, 2, 2, 1, 1)[(near - 1) % 8]
    stamp(im, 'EEEBBBB BBBBBBN', hem_x, 11)
    stamp(im, 'EEBCBBB EEBCBBB', 2, 10)
    stamp(im, PROFILE, y=7 + body)
    stamp(im, """
        .COO.
        OCYYR
        OYCOR
        OCgOR
        OCROR
        .RRR.
    """, 7, 6 + PACK_Y[phase])
    stamp(im, HEAD['left'], y=body)

    # A bent elbow keeps the knuckles below the scarf as the arm counter-swings.
    wrist_x = toes[far] - 1
    wrist_y = (10, 11, 11, 11, 10, 10, 10, 10)[far]
    line(im, [(6, 8 + body), (5, 9 + body), (wrist_x, wrist_y)], 'B')
    line(im, [(5, 8 + body), (4, 9 + body), (wrist_x, wrist_y)], 'E')
    stamp(im, 'YC', wrist_x, wrist_y)
    if face == 'right':
        im = ImageOps.mirror(im)
        # Paint the sunward rim on the mirrored hood and the exposed rolled blanket.
        stamp(im, 'EFFF', 4, body + 1)
        stamp(im, 'EFFEE', 3, body + 2)
        stamp(im, 'YPC', 1, 7 + PACK_Y[phase])
    return im


def walk_sheet():
    sheet = blank(96, 64)
    for row, face in enumerate(FACES):
        draw = side_pose if face in ('left', 'right') else broad_pose
        for phase in range(8):
            sheet.paste(draw(face, phase), (12 * phase, 16 * row))
    return sheet


def torch_strip():
    strip = blank(15, 12)
    flames = (
        '..u.. ..gu. .gyg. ugWyu .tyg.',
        '...u. ..ug. ..gyu .gyWu .uygt',
        '..... .u... .gu.u .yWyg .uygt',
    )
    for i, flame in enumerate(flames):
        x = 5 * i
        stamp(strip, flame, x)
        stamp(strip, '.PYR. .OCR. ..CO. ..OR. ..CO. ..OR. ..R..', x, 5)
    return strip


if __name__ == '__main__':
    save(walk_sheet(), 'sprites', 'player_walk')
    save(torch_strip(), 'sprites', 'torch_held')
