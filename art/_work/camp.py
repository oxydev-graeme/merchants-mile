"""Player-built camp pieces, drawn on their final pixel grids."""
from atelier import blank, line, poly, rect, save, stamp


def hearth(lit):
    # Keep the stone curb fixed when the fuel runs out.
    im = stamp(blank(14, 12), """
        ....ITSTTS....
        ..ITSSASTITS..
        .TSASSSSSSATS.
        ITSKSSTSSSKSTA
        SSASSTSTSASATS
        .ATIASSKSATISA
        ..SSAITTASTSA.
        ....ASSSAA....
    """, y=4)
    if lit:
        stamp(im, """
            CO......RC
            .OCR..ROO.
            ..RCOROR..
            ...RCOR...
            ..OORDCO..
            .YOR..RCY.
        """, 2, 5)
        stamp(im, """
            ....u..
            ...ut..
            ...ug..
            .u.yg.u
            .guyy.u
            uggyWug
            uyyWWyt
            .gyWyu.
            ..ugu..
        """, 4)
    else:
        stamp(im, """
            dD......AR
            .RAK..AAD.
            ..KRAKKA..
            ...AKKD...
            ..SAKDKR..
            .dAK..KAd.
        """, 2, 5)
    return im


def tent():
    im = blank(22, 18)
    # The ridge recedes to the right. The darker triangle is the open door.
    poly(im, [(8,4),(13,0),(20,11),(14,16),(1,16)], 'R')
    poly(im, [(8,4),(13,1),(19,11),(14,15)], 'P')
    line(im, [(8,4),(13,0)], 'W')
    poly(im, [(12,3),(13,2),(18,10),(17,12)], 'h')
    line(im, [(14,13),(19,10)], 'Y')
    line(im, [(15,14),(19,11)], 's')
    poly(im, [(8,5),(14,16),(1,16)], 'Y')
    poly(im, [(8,7),(12,15),(4,15)], 'D')
    poly(im, [(8,9),(10,14),(6,14)], 'K')
    # The left door leaf is pulled up and tied around the front pole.
    poly(im, [(8,5),(7,9),(3,13),(4,9)], 'P')
    line(im, [(8,5),(4,10)], 'W')
    stamp(im, 'rt tu .P', 3, 11)
    line(im, [(8,5),(13,14)], 'W')
    line(im, [(6,15),(11,15)], 'O')
    line(im, [(3,12),(0,16)], 's')
    line(im, [(17,10),(21,14)], 's')
    stamp(im, 'O D', 0, 16)
    stamp(im, 'O D', 21, 14)
    stamp(im, 'OCs RO', 12, 16)
    return im


def chest():
    return stamp(blank(14, 12), """
        ...ROCCCOOOR..
        ..OTYYYCCSTOR.
        .OTSYCCOOTSOOR
        .CISYCCOOTACOR
        .YTSCCCOOSACRD
        .CSAYCCOOTACRD
        .DAARRRDDDADRD
        .OSTOOIIOASORD
        .CSACOYDOASORD
        .OSAOCCOOASORD
        .RSSRRORRSSRD.
        ..DDDDDDDDDD..
    """)


def palisade():
    # Four unequal stakes. The broad stake straddles the repeat boundary.
    return stamp(blank(16, 20), """
        ......Y.........
        Y.....PC......Y.
        PCO.Y.PCO..Y.PPC
        YCORPCYCO.YCOPPC
        CCORCCCOORYCOYCC
        COORCOCOORCCOCYC
        COORCOCOORCOOCYC
        COORROCOORCOOCYC
        OORRCOCOORCOORCO
        CCCCOOOOCCOOCCCC
        ddYhddhYhddYYhdd
        OYhOOYhYOOhYhOOY
        RRDRORDRORRDRORD
        COORCOCOORCOORCO
        COORCOCOORCOOCYC
        COORCOCOORCOOCYC
        OORRCOCOORCCOCYC
        OORRROCOOROCORCO
        OORRROOOOROCORCO
        ORRDROROOROROROO
    """)


def stone_wall():
    im = blank(16, 18)
    rect(im, (0,2,15,17), 'A')
    # Each pattern is a whole stone. Draw its continuation on the far edge
    # when it crosses the tile boundary, including the chipped lower lips.
    stones = [
        (-3,0, '..TTTT.. .ITTTTTs TTTTTSSS STTSSSS. .SSSS...'),
        (5,1,  '.hhTT. hTTTTs TTTTss SSsss.'),
        (11,0, '.TT. TTTs TTSS SSAA'),
        (-4,5, '..TTTTTs. .TTTTSSSS STSSSSSSS .SSSSSSA.'),
        (5,6,  '.sTT. TTTTS SSSSS .SSS.'),
        (10,4, '.TTTT. TTTTSS SSSSSS SSSSS.'),
        (-1,10,'.TTTTs TSSSSS SSSSS.'),
        (5,10, '..TTTTTs .TTTTTSS TSSSSSSS .SSSSSS.'),
        (13,9, '.TT. TSSS SSSS .SS.'),
        (-4,14,'..sTTTs. sTSSSSSS SSSSSSS. .SSSS...'),
        (4,14, '.TTTTs. TTTSSSS SSSSSSS .ASSSS.'),
        (11,13,'.TTT. TSSSS SSSS.'),
    ]
    for x,y,pattern in stones:
        for dx in (-16,0,16):
            stamp(im, pattern, x+dx, y)
    return im


def build():
    for name, im in [('campfire', hearth(True)), ('campfire_out', hearth(False)),
                     ('tent', tent()), ('chest', chest()),
                     ('palisade', palisade()), ('stone_wall', stone_wall())]:
        save(im, 'sprites', name)


if __name__ == '__main__':
    build()
