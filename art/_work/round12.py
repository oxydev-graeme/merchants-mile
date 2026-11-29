"""Town service buildings and gear, drawn on their native pixel grids."""
import sys

sys.dont_write_bytecode = True

from atelier import Image, PAL, ROOT, blank, dot, line, poly, rect, save, stamp
from items import Portrait
from settlement import entry


BUILDINGS = ('smithy', 'stable', 'trading_house', 'workshop_hall')
CARGO = ('steel_axe', 'steel_pickaxe', 'sword', 'steel_sword', 'letter')


def shingles(im, left, top, run, depth, colours):
    """Draw a broad roof plane with offset rows of short shingle marks."""
    outline, shadow, field, ridge = colours
    right = left + run
    eave = top + depth
    poly(im, [(left+6, top), (right-5, top), (right, eave),
              (right, eave+2), (left, eave+2), (left, eave)], outline)
    poly(im, [(left+7, top+1), (right-6, top+1), (right-2, eave),
              (left+1, eave)], shadow)
    line(im, [(left+7, top), (right-6, top)], ridge)
    for offset in range(2, depth, 3):
        start = left + max(2, 6-offset//2)
        stop = right - max(3, 6-offset//2)
        for x in range(start + offset % 2, stop, 5):
            line(im, [(x, top+offset), (min(x+3, stop), top+offset)], field)
            dot(im, x, top+offset, ridge)


def smithy():
    im = blank(40, 40)
    # Paving at the threshold and a stone wall behind the open work bay.
    poly(im, [(4,29), (31,29), (37,35), (37,37), (29,39),
              (9,39), (1,36)], 'd')
    stamp(im, 'hh..hhs...shh...ss...hhh  .ss...s.hh...s...hh..ss  ..h.sss...hh..ss.hhs', 6, 36)
    rect(im, (4,16,33,33), 'D')
    rect(im, (5,17,20,32), 's')
    stamp(im, '''
        hhhsshhs..shhhs
        ss.sss.dssssss
        .hhhsshhhshhh
        ssssdsssdsssss
        hhshhhsshhhs
        s.sdsssssdssss
        s.hhhs.sshhss
        hssds.ssssssss
        hhhhssshhshhss
        ssssdssss.sdss
        sshhssshhhsss
        sdsssssdsssssd
        hhhhsshhshhsss
        ssssdsssss.sss
    ''', 5, 19)
    rect(im, (20,18,32,31), 'K')
    rect(im, (23,20,30,27), 'R')
    stamp(im, 'OO...OO .OR.RO. ..ORO..', 23, 21)
    rect(im, (19,18,20,33), 'O')
    rect(im, (32,18,33,33), 'R')
    line(im, [(21,25), (27,19)], 'O')
    line(im, [(32,24), (28,20)], 'O')
    shingles(im, 1, 9, 35, 8, ('K', 'A', 'S', 'T'))
    line(im, [(2,18), (35,18)], 'R')
    # Tall masonry stack and two small, broken smoke curls.
    stamp(im, '..TII. .TIS.. ..STT. ...ST. ....S. ..ST.. .ST...', 11, 0)
    stamp(im, 'DAAAADD hTITTsd .hhsdd. .hssdd. .shhdd. .hsssd. .hhhdd. .hsssd. .ssddd.', 8, 7)
    # Stone arch around a banked fire, bright enough to survive the roof shadow.
    stamp(im, '''
        ...dhhhhh...
        ..hTsssshd..
        .hTsdrrdsdd.
        hhsdrrtrdsd.
        hsdtruttdsd.
        hsdtyuytdsd.
        hsdgyWyudsd.
        hsdttyuydsd.
        dRsrrrrRsdd.
        shhhhhhhssd.
    ''', 6, 23)
    # Anvil with an overhanging horn and a low quench tub at the other post.
    stamp(im, '''
        ...KAAAAAA..
        .KTIIIIITSK.
        KSSSSSSSAAK.
        .KKASSSAASK.
        ...KASAKK...
        ....KAAK....
        ...KTAAAK...
        ..KAAAAAAK..
        ..ORRRRRRD..
    ''', 16, 30)
    stamp(im, ' .RRRRRR. RYCCYOOD RSBEBEAD RCYCCORD ASSTSAAD RCYOCORD .RORRRD.', 31, 30)
    return im


def stable():
    im = blank(40, 40)
    rect(im, (3,18,36,36), 'D')
    rect(im, (5,17,34,34), 'Y')
    rect(im, (29,17,35,34), 'C')
    for x in (5, 9, 29, 33):
        line(im, [(x,20), (x,34)], 'O')
    line(im, [(5,34), (10,28)], 'R')
    line(im, [(29,28), (34,33)], 'R')
    rect(im, (4,35,34,37), 'd')
    poly(im, [(9,34), (30,34), (34,38), (31,39),
              (9,39), (6,37)], 's')
    stamp(im, 'hhhhh.hhhhhhhh..hhhhh ...shh...hhh..ss..h', 9, 37)
    # Wide barn doors with a centre split, Z braces and iron straps.
    rect(im, (10,23,29,36), 'D')
    rect(im, (11,24,18,35), 'C')
    rect(im, (21,24,28,35), 'O')
    for x in (12, 15, 22, 25, 27):
        line(im, [(x,24), (x,35)], 'R')
    for x in (11, 21):
        line(im, [(x,25), (x+7,25)], 'Y')
        line(im, [(x,34), (x+7,34)], 'R')
    line(im, [(12,33), (17,26)], 'Y')
    line(im, [(22,26), (27,33)], 'C')
    stamp(im, 'AAA......AA ....d.d.... ....y.y.... AAA......AA', 14, 28)
    # The steep barn roof turns away to the right, beneath the long ridge.
    poly(im, [(1,19), (6,10), (14,3), (25,1), (32,5),
              (39,17), (39,20), (29,22), (1,22)], 'D')
    poly(im, [(14,4), (25,2), (31,6), (38,17), (29,20),
              (24,11)], 'r')
    poly(im, [(15,3), (25,2), (31,6), (22,8)], 't')
    for x, y, row in [(24,4,'uuutt'), (25,7,'uuttt'), (27,10,'utttt'),
                      (29,13,'u.tttt'), (31,16,'tuttt')]:
        stamp(im, row, x, y)
    poly(im, [(2,19), (7,11), (14,4), (21,10), (28,19)], 'R')
    poly(im, [(5,18), (9,11), (14,6), (20,11), (25,18)], 'P')
    poly(im, [(15,7), (20,11), (25,18), (15,18)], 'Y')
    line(im, [(2,19), (7,11), (14,4)], 'u')
    line(im, [(14,4), (22,11), (28,19)], 't')
    line(im, [(3,20), (27,20)], 'C')
    stamp(im, 'DDDDDDDDD DCYRRRORD DCYDDDCRD DCODDDCRD DCygYygRD DygYyYgyD RYCgYgCYO', 10, 11)
    stamp(im, 'y...y g...g Cy.yC .CgC.', 17, 20)
    # A timber trough projects into the yard, revealing the water surface.
    stamp(im, '''
        .ROOOOOOOR..
        RYCCCCCCCCR.
        RCEFFEBBECOD
        RCBBBBBBBCOD
        YCCCCCCCCOOO
        COCCOCCOOCOR
        RCOOOOCOOORD
        RD.......RD.
    ''', 28, 31)
    return im


def trading_house():
    im = blank(32, 32)
    rect(im, (3,12,25,28), 'D')
    rect(im, (4,13,23,27), 'P')
    rect(im, (20,13,24,27), 'h')
    for x in (4, 12, 23):
        rect(im, (x,13,x+1,28), 'O')
    line(im, [(5,26), (11,21)], 'C')
    line(im, [(21,22), (24,19)], 'R')
    rect(im, (3,27,25,29), 'd')
    stamp(im, 'hhs.sshh.s.hh..ss.hhh .ss.hh..sss.hh..sss', 4, 28)
    shingles(im, 1, 3, 25, 9, ('D', 'r', 't', 'u'))
    # Small pediment above the shuttered upper window.
    poly(im, [(6,12), (12,5), (15,5), (22,12)], 'R')
    poly(im, [(8,12), (13,7), (14,7), (19,12)], 'Y')
    line(im, [(7,11), (12,5), (15,5)], 'u')
    stamp(im, 'ROEOR RCBOR YCCCO', 11, 10)
    line(im, [(2,14), (24,14)], 'O')
    stamp(im, 'ROODOOD ROODOOD YCYDCYO ROODOOD RCODOOD YCCCCCO', 5, 17)
    entry(im, 13, 19)
    stamp(im, 'A........ AAAAAAAA. S..A...A. ...A...A.', 23, 13)
    stamp(im, '.RRRRR.. RJJyyJRD RJyYggOD RJyyggOD RJgYgJOD RJJggJRD .OCCCRD.', 24, 17)
    # Banded strongbox at the foot of the shutters.
    stamp(im, '.SSSSSSA. STTTSSSAD AORRROAAD ACKyCKAAD AOOCOOAAD .AAAAAAD.', 4, 25)
    return im


def workshop_hall():
    im = blank(32, 32)
    poly(im, [(3,24), (24,23), (31,27), (30,29), (25,31),
              (7,31), (1,28)], 'd')
    stamp(im, 'hh..s.hh.ss..hhh....ss ..ss.hh...hh....hhhs', 4, 27)
    rect(im, (3,11,27,25), 'D')
    rect(im, (6,12,24,23), 'K')
    rect(im, (7,14,15,22), 'R')
    for x in (7, 11, 15):
        line(im, [(x,15), (x,21)], 'O')
    rect(im, (3,12,5,26), 'O')
    rect(im, (25,12,27,26), 'O')
    line(im, [(4,18), (10,12)], 'C')
    line(im, [(25,18), (20,13)], 'C')
    shingles(im, 0, 3, 30, 9, ('K', 'A', 'S', 'T'))
    line(im, [(1,14), (29,14)], 'O')
    # Open-fronted bench with a hand plane resting on the top.
    stamp(im, '....DTTSAK.... ..YPYYYCCCCCO. YYPPYCCCCCCCOO OCCCCCCCCCOOOR .RO........RO. .ROOOOOOOOOOR. .DD........DD.', 6, 17)
    # Offset board ends expose the individual layers of the lumber stack.
    stamp(im, '..PYYYYYYYCO. .YPYYCCCCCCOR YPYYCCYCCCOOR RROOOOOOORRD. .YPYYYCCCCCOD YCCCCCCCCCORD ROOOOOOOOORD.', 1, 25)
    # Two pairs of splayed sawhorse legs, silhouetted over the yard.
    stamp(im, '...YYYYYYYYC. ..PCCCCCCCCOR .YCCCCCCCCORD RRRRRRRRRRRD. ..OC......CO. .ORO.....ORO. .CD.OOOO.CD.. ORD.....ORD..', 17, 24)
    return im


STEEL = {'A': 'S', 'S': 'T', 'T': 'I', 'I': 'W'}


def steel_tool(iron):
    """Keep the iron tool's wooden haft and profile, and polish its head."""
    brighter = {PAL[old]: PAL[new] for old, new in STEEL.items()}
    for folder in ('icons', 'items'):
        with Image.open(ROOT / folder / f'{iron}.png') as original:
            steel = original.copy()
            steel.putdata([brighter.get(pixel, pixel) for pixel in original.getdata()])
        save(steel, folder, f'steel_{iron}')


def sword_icon(steel):
    im = blank(16, 16)
    if steel:
        return stamp(im, '''
            ............KKK
            ...........KWSK
            ..........KWSTK
            .........KWSTK.
            ........KWSTK..
            .......KWSTK...
            ......KWSTK....
            .....KWSTK.....
            ....KySTK......
            ....KygK.K.....
            .....KygKgK....
            ....KRYygK.....
            ...KCYKggK.....
            .KKCYK.KK......
            KIgKK..........
            .KK............
        ''', 0, 0)
    return stamp(im, '''
        .............KK
        ............KIK
        ...........KITK
        ..........KTSK.
        .........KTSK..
        ........KTSK...
        .......KTSK....
        ......KTSK.....
        .....KTSK......
        ...KKSTK.......
        ...KTSKKK......
        ....KKSAAK.....
        ....KCYKK......
        ...KCYK........
        ..KTKK.........
        ...K...........
    ''', 0, 0)


def sword_portrait(steel):
    a = Portrait()
    if steel:
        a.face('S', (10,20), (27,3), (29,2), (29,6), (13,23))
        a.face('T', (10,20), (27,3), (29,2), (28,6), (12,22))
        a.seam('W', (10,20), (27,3), (29,2))
        a.seam('I', (13,22), (28,6))
        a.seam('S', (13,20), (25,8))
        a.seam('A', (15,18), (24,9))
        a.face('R', (5,24), (11,18), (15,22), (8,28))
        a.seam('Y', (6,25), (11,20))
        for x, y in ((7,24), (9,22), (11,20)):
            a.seam('D', (x,y), (x+2,y+2))
        a.face('g', (7,18), (9,16), (10,19), (15,24), (18,24), (16,27), (13,26), (8,21))
        a.seam('y', (8,17), (9,20), (14,25), (16,25))
        a.face('g', (3,26), (5,24), (9,27), (7,29), (4,29))
        a.seam('y', (4,26), (5,25), (7,26))
    else:
        a.face('A', (12,19), (25,6), (28,5), (27,9), (15,22))
        a.face('S', (12,19), (25,6), (28,5), (26,9), (14,21))
        a.seam('T', (12,19), (25,6), (28,5))
        a.seam('I', (20,11), (25,6))
        a.seam('T', (15,21), (26,10))
        a.face('O', (7,25), (12,19), (15,22), (10,27))
        a.seam('C', (8,25), (12,21))
        a.mark('R', (10,24), (12,22))
        a.face('A', (10,17), (19,24), (17,26), (8,19))
        a.seam('T', (9,18), (11,18), (18,24))
        a.face('S', (5,26), (7,24), (11,27), (9,29), (7,29))
        a.seam('T', (6,26), (7,25))
    return a.finish()


def letter_icon():
    im = blank(16, 16)
    poly(im, [(0,6), (12,2), (13,2), (15,10), (15,11),
              (4,14), (2,14)], 'D')
    poly(im, [(1,7), (12,3), (14,10), (3,13)], 'P')
    poly(im, [(1,7), (12,3), (9,8), (7,9)], 'W')
    line(im, [(2,7), (7,9), (10,7), (12,4)], 'h')
    line(im, [(4,12), (6,9)], 'Y')
    line(im, [(9,9), (13,10)], 'Y')
    stamp(im, '.trr. tutrr trtrr .rrr.', 5, 7)
    return im


def letter_portrait():
    a = Portrait()
    a.face('O', (2,12), (24,6), (29,20), (27,22), (7,27), (3,24))
    a.face('h', (2,12), (24,6), (28,20), (7,26), (4,24))
    a.face('P', (3,12), (23,6), (27,20), (7,25))
    a.face('W', (3,12), (23,6), (25,12), (20,20), (8,23))
    # Two corner folds meet under a raised wax seal.
    a.seam('Y', (6,23), (12,16), (15,15), (26,19))
    a.face('h', (3,12), (23,6), (17,17), (14,19))
    a.face('W', (3,12), (23,6), (17,15), (14,17))
    a.seam('I', (5,13), (12,16), (14,16))
    a.seam('W', (7,24), (12,23), (17,21))
    a.mark('h', (8,20), (9,20), (11,22), (24,16), (25,17))
    a.oval('r', (12,13,20,20))
    a.oval('t', (12,13,19,18))
    a.seam('u', (13,16), (14,14), (17,14))
    a.seam('r', (15,15), (17,15), (17,17), (15,17))
    a.mark('u', (15,16))
    return a.finish()


def build():
    buildings = (smithy, stable, trading_house, workshop_hall)
    for name, draw in zip(BUILDINGS, buildings):
        save(draw(), 'sprites', name)
    for iron in ('axe', 'pickaxe'):
        steel_tool(iron)
    for name, steel in (('sword', False), ('steel_sword', True)):
        save(sword_icon(steel), 'icons', name)
        save(sword_portrait(steel), 'items', name)
    save(letter_icon(), 'icons', 'letter')
    save(letter_portrait(), 'items', 'letter')


if __name__ == '__main__':
    build()
