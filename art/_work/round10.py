"""Native pixel art for camp workshops, smoked fish, and hired traders."""
from PIL import ImageOps

from atelier import blank, dot, line, poly, save, stamp


WORKSHOPS = {
    # Chimney and stone hood over the coals, with an anvil in the foreground.
    'forge': (20, 18, """
        .......KKKKKK.......
        .......KTTSAK.......
        .......KSSASK.......
        ........KSAK........
        ...KKKK.KSAK........
        ..KTTTSKKSAK........
        .KTSSTSATSSAK.......
        .KTTASTSAASAK.......
        .KSATSKKKASAK.......
        .KTSSKrtrKSAK.KKK...
        .KSATKugrKAAKKTTTAK.
        .KSTSryttrSAKTTSSAK.
        .KSATtygtrAAKKASSK..
        .KTTTuuutSSAK.KSAK..
        .KSSSAAASAAAKKSSAK..
        ..KATTSSAASSKSSAASK.
        ..KSSAASAAAKKAAAKKK.
        ...KKKKKKKKKKKKK....
    """),
    # Sloping shingle roof, warp threads, and rose cloth draped over the beam.
    'loom': (18, 16, """
        .....DDDDDDDDD....
        ....DCCCOCOORD....
        ...DCYCOCOORRD....
        ..DCCCOYCOORRD....
        .DCYCOCCOORRRD....
        DYYYYCCCCCOOOD....
        DDDDDDDDDDDDDDD...
        .CRD.........ORD..
        .ORD.YCCCCOD.ORD..
        .ORD.CPhPhPD.ORD..
        .ORD.CPvPvPD.ORD..
        .ORD.CvvvvUD.ORD..
        .ORD.YCCCOOD.ORD..
        .ORRCCtvvURD.ORD..
        .OD.ODtrvVD..RD...
        ....DDDDDDDDDD....
    """),
    # A timber brewhouse behind two casks and a copper kettle on a brazier.
    'brewery': (20, 18, """
        .....DDDDDDDDD......
        ....DssdsdddRD......
        ...DhsdsddsRRD......
        ..DssdsddsRRRD......
        .DhhssddRRRRRD......
        DDDDDDDDDDDDDDD.....
        .DCCORORDRORDD......
        .DORORDRDRORDD......
        .DRORORRORDRRD......
        ..KKKDRORD..KrrK....
        .KCYCK...KttuttuK...
        .KSAACKKKKPuuuutrK..
        .KCOROCYCKutttttrK..
        .KCOOKSAACKutttrK...
        .KAAAKCOROKKKKKK....
        ..KKKKAAOCKSrgurK...
        .....KOOOCKAtytAK...
        ......KKKKKKKKKKK...
    """),
    # Broken wisps over a vent and a soot-darkened shingle roof.
    'smokehouse': (18, 18, """
        .......TT.........
        ......TSS.........
        .....SS...........
        ......S...........
        ......ATS.........
        .......SKKK.......
        ......KKASSK......
        .....KSSAAAKK.....
        ....KSAASAAVKK....
        ...KSAASAAVAKKK...
        ..KAAASAAVAAVAKK..
        .KSKAAAKAAKAAKKKK.
        ..KRORRDKDRRDRDK..
        ..KORDKRRRKDRDDK..
        ..KRODKRDDKDRRDK..
        ..KRODKRKDKDRDDK..
        ..KRRDKRDDKDRDDK..
        ...KKKKKKKKKKKK...
    """),
}


FISH_ICON = """
    ................
    .......DD.D.....
    .......CDDC.....
    ........PYD.....
    .......DPYD.....
    ......DgCDD.....
    .....DgYCRCD....
    ....DYggRggCD...
    ...DYgtgRRggOD..
    ..DYgggODgCYCR..
    .DYgggOD.YggCORD
    .DgKgOD..gKgORD.
    .DCgOD...CgORD..
    ..DDD.....DDD...
    ................
    ................
"""


def smoked_fish_item():
    fish = blank(32, 32)
    # Rear fish, angled right. The tail tips converge at the knot.
    poly(fish, [(15,3), (20,4), (23,2), (23,6), (21,9), (23,12), (27,15),
                (30,20), (30,24), (28,27), (25,27), (21,24), (19,21),
                (18,17), (18,12), (17,9), (15,7)], 'K')
    poly(fish, [(19,8), (21,11), (22,13), (26,16), (29,21), (29,23),
                (27,26), (25,26), (22,24), (20,21), (19,17)], 'O')
    poly(fish, [(19,9), (21,14), (25,16), (28,21), (27,24), (25,25),
                (22,22), (20,19)], 'C')
    line(fish, [(21,13), (22,15), (25,17), (27,20)], 'g')
    line(fish, [(23,20), (24,21), (24,23)], 'R')
    stamp(fish, ('Yg', 'KK', '.C'), 26, 21)
    poly(fish, [(16,4), (19,5), (22,4), (21,7), (19,9), (17,7)], 'R')
    line(fish, [(16,4), (18,5), (19,7)], 'Y')

    # Front fish. Crisp gill, belly highlights, and a few bands of smoke colour.
    poly(fish, [(13,1), (15,3), (17,4), (19,3), (20,4), (19,7), (16,10),
                (16,13), (14,17), (14,20), (11,25), (8,28), (4,30),
                (2,29), (1,27), (1,23), (3,19), (6,16), (10,13), (13,9),
                (13,7), (12,5), (12,2)], 'K')
    poly(fish, [(13,3), (16,6), (19,4), (18,7), (15,9), (15,13), (13,17),
                (13,20), (10,25), (7,28), (4,29), (2,27), (2,23), (4,19),
                (7,16), (11,13), (14,9)], 'O')
    poly(fish, [(14,9), (15,11), (14,14), (12,17), (12,20), (9,24),
                (5,28), (3,27), (2,25), (4,21), (7,17), (10,15)], 'g')
    line(fish, [(13,11), (11,14), (7,17), (4,21), (3,24)], 'Y')
    line(fish, [(11,17), (13,19), (12,21), (10,21)], 'R')
    line(fish, [(8,21), (9,23), (7,25)], 'R')
    stamp(fish, ('gC', 'KC'), 4, 24)
    line(fish, [(13,3), (14,5), (14,7)], 'Y')
    dot(fish, 17, 6, 'C')

    # Twine crosses both tail stems, with the knot and a short loose end.
    stamp(fish, ('..sP.', 'PWsY.', '.hPs.', '..s.P', '..P.h', '...s.'), 14, 6)
    return fish


TRADER_BODIES = {
    'down': """
        ....NNNN....
        ...NBEBSN...
        ...NETBBN...
        ..NBFBBNN...
        ..NBPYYCN...
        ..NBYKDON...
        ...BNOON....
        ..DRFSBBCD..
        ..DCEESNOD..
        ..OBEECNOD..
        ..RBESBNRD..
        ...BEBBN....
        ...NBBNN....
    """,
    'left': """
        ...NNNN.....
        ..NBSEBN....
        ..NETBBN..D.
        .NBFBBNN.OD.
        .NBPYYNDRCD.
        .NBYDONCYCD.
        ..BNOODCPCD.
        ..DBSBDCCOD.
        ..NEBBDOROD.
        ..NEEBDCCRD.
        ..NSEBDOORD.
        ...BBNDRRRD.
        ...NNNDDD...
    """,
    'up': """
        ....NNNN....
        ...NBEBSN...
        ...NETBBN...
        ..NBEEBNNN..
        ..NBEFBBNN..
        ..DBBBBNND..
        ..OCBBBBOD..
        ..OCYPPCRD..
        ..OYPYYCOD..
        ..OCCOCCOD..
        ..OYYYYCRO..
        ..OCsssdOD..
        ..DRRRRRDD..
    """,
}


def trader_frame(face, phase):
    frame = blank(12, 16)
    back = face == 'up'
    profile = face in ('left', 'right')
    if profile:
        steps = ((5, 1, 15, 14), (4, 5, 15, 15), (2, 7, 15, 14))
        near_x, far_x, near_y, far_y = steps[2 - phase if face == 'right' else phase]
        feet = ((far_x, far_y, 'D'), (near_x, near_y, 'R'))
    else:
        steps = ((14, 15), (15, 15), (15, 14))
        left_y, right_y = steps[2 - phase if back else phase]
        feet = ((3, left_y, 'R'), (7, right_y, 'D'))
    for x, y, leather in feet:
        hip = 5 if profile else x + 1
        line(frame, [(hip, 11), (x + 1, y - 1)], 'A')
        stamp(frame, ('O' + leather, leather + 'DD'), x, y - 1)
    stamp(frame, TRADER_BODIES['left' if profile else face])

    # Keep the staff high enough to read above the grip, even in profile.
    if profile:
        staff_x = (1, 1, 0)[phase]
        wrist_y = (10, 10, 9)[phase]
        line(frame, [(4, 8), (3, wrist_y - 1), (staff_x + 1, wrist_y)], 'B')
    else:
        staff_x = 10 if back else 1
        wrist_y = (9, 10, 11)[phase]
        shoulder_x = 8 if back else 3
        line(frame, [(shoulder_x, 8), (staff_x, wrist_y)], 'B')
        stamp(frame, 'CO', 1 if back else 8, (11, 10, 9)[phase])
    line(frame, [(staff_x, wrist_y - 4), (staff_x, wrist_y + 4)], 'R')
    line(frame, [(staff_x, wrist_y - 4), (staff_x, wrist_y - 1)], 'C')
    dot(frame, staff_x, wrist_y, 'Y')
    if face == 'right':
        frame = ImageOps.mirror(frame)
        stamp(frame, 'SE', 4, 2)
        dot(frame, 2, 7, 'Y')
    return frame


def build():
    for name, (width, height, pixels) in WORKSHOPS.items():
        rows = pixels.split()
        assert len(rows) == height and all(len(row) == width for row in rows), name
        save(stamp(blank(width, height), rows), 'sprites', name)
    save(stamp(blank(16, 16), FISH_ICON), 'icons', 'smoked_fish')
    save(smoked_fish_item(), 'items', 'smoked_fish')
    walk = blank(36, 64)
    for row, face in enumerate(('down', 'left', 'right', 'up')):
        for phase in range(3):
            walk.paste(trader_frame(face, phase), (12 * phase, 16 * row))
    save(walk.crop((12, 0, 24, 16)), 'sprites', 'hired_trader')
    save(walk, 'sprites', 'hired_trader_walk')


if __name__ == '__main__':
    build()
