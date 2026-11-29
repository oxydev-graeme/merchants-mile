"""Native daylight pixels for wild finds, the apothecary, and wilderness sites."""
from atelier import blank, dot, line, poly, rect, save, stamp


HERB_SHOOTS = (
    ((3, 12, -1, 4), (7, 13, 0, 7), (11, 13, 2, 5)),
    ((4, 13, -2, 5), (8, 12, -1, 6), (10, 13, 2, 7), (13, 13, 1, 3)),
    ((5, 13, -2, 6), (8, 13, 1, 5), (11, 12, 1, 7)),
    ((3, 13, -1, 4), (6, 12, -1, 5), (8, 13, 0, 7), (12, 13, 2, 4)),
)
CAPS = (
    ((3, 12, 1), (8, 11, 3), (12, 13, 2)),
    ((4, 13, 2), (7, 10, 2), (11, 11, 3), (13, 14, 1)),
    ((4, 11, 3), (8, 14, 2), (12, 12, 2)),
    ((2, 12, 1), (5, 13, 2), (9, 11, 3), (13, 12, 1)),
)
CAP_PIXELS = {
    1: ('IT', 'BN'),
    2: ('.NFFN', 'NIIFTN', '.NTSN'),
    3: ('..NFFN', '.NIWIFEN', 'NIIFFETN', '.NTSSTN'),
}


def leaf(im, x, y, reach, edges='JML'):
    dark, fill, light = edges
    direction = 1 if reach > 0 else -1
    points = [(x, y), (x + direction, y - 2),
              (x + reach, y - 3), (x + reach, y - 1),
              (x + 2 * direction, y + 1)]
    poly(im, points, dark)
    line(im, [(x + direction, y), (x + reach - direction, y - 1)], fill)
    dot(im, x + reach - direction, y - 2, light)


def herb_tile(shoots, bare):
    im = blank(16, 16)
    for i, (x, y, lean, height) in enumerate(shoots):
        stamp(im, ('.JGJ.', 'JJGGJ', '.JJJ.'), x - 2, y - 1)
        if bare:
            line(im, [(x, y), (x, y - 2), (x + (1 if lean > 0 else -1), y - 3)], 'M')
            dot(im, x + (1 if lean > 0 else -1), y - 3, 'H')
            stamp(im, ('ML', '.G'), x - 2, y - 1)
        else:
            tip = (x + lean, y - height)
            line(im, [(x, y), (x, y - 2), tip], 'J')
            line(im, [(x, y - 2), tip], 'L')
            leaf(im, x, y - 1, -3 if i % 2 == 0 else 3)
            leaf(im, x + lean // 2, y - 3, 3 if i % 2 == 0 else -3)
            if height >= 5:
                stamp(im, ('.W.', 'WIP', '.H.'), tip[0] - 1, tip[1] - 2)
    return im


def cap_tile(caps, bare):
    im = blank(16, 16)
    for x, y, size in sorted(caps, key=lambda cap: cap[1]):
        stamp(im, ('..JJJ..', '.JGJGJ.', '..JJJ..'), x - 3, y - 1)
        if bare:
            stamp(im, ('IS', 'TA'), x, y - 1)
            if size == 3:
                stamp(im, ('.FT', 'BNT'), x - 2, y)
        else:
            stem_height = 1 if size == 1 else size
            rect(im, (x, y - stem_height, x + 1, y), 'A')
            line(im, [(x, y - stem_height), (x, y - 1)], 'I')
            cap = CAP_PIXELS[size]
            stamp(im, cap, x - (size if size > 1 else 0), y - stem_height - len(cap) + 1)
    return im


ROCKS = (
    """
    .......N........
    ......NIN.......
    ..N..NIFN.......
    .NIF.NFEN.N.....
    .NFEANFBNNFN....
    .NFEANEBNIFN....
    ..NEANEBNFBNS...
    ..SAKNEBNFBNTSA.
    .STTAAKNNBENSTSA
    ASTSIASAKNNTAASA
    .ASSAATASSTASA..
    ..AAASSAAAASA...
    ....AAAAAAA.....
    """,
    """
    .......N........
    .......NF.......
    ....N..NIF....N.
    ...NIN.NFEN..NFN
    ..NIFN.NFBN.NIFN
    ..NFEANNEBN.NEBN
    .ANEEANFEBNNBEEN
    ATTNBANFBNNNBBNA
    ATTSANNNBNKNNSSA
    .ASSSTSAKSSSTSA.
    ..ATSSAASSASAA..
    ....AAAAAAAA....
    """,
    """
    .......N........
    ......NIN.......
    ......NIFN......
    .N...NIFEN......
    .NIN.NFEENA..N..
    .NFEANFEBNTANIN.
    .NBEANEBBNTANFN.
    .ANKNNBBNATSNEBN
    ASTSNKNNASTANKNA
    STTSASAKASSSASAA
    .ASSSTSSASASA...
    ..AAAASSAAA.....
    """,
    """
    ..........N.....
    ....N....NIN....
    ...NIN...NIFN...
    ..NIFN..NIFEN...
    .NIFEN..NFEENA..
    .NFEEN.NNFEENTSA
    .NFEBA.NINEBNTSA
    .ANEBA.NFNEBNASA
    .SANNKNFENBNSSAA
    ASTSASNKBNASASA.
    .ASSSTSAKSSSAA..
    ...AAAAAAAAA....
    """,
)


def herb_cargo(size):
    im = blank(size, size)
    if size == 16:
        return stamp(im, """
            ................
            ..........J..J..
            .......J.JLJHMG.
            ......JM.JLHMGJ.
            .....JLMJLMGMJ..
            ....JMLJGMMGJ...
            ...JLMGLMGMJJ...
            ...JMGHLGJMGLJ..
            ....JGMLGMLMJ...
            ....JMLMGMMJ....
            ....DPYPDJJ.....
            ...DRPDOYD......
            ..DJLGD.D.......
            .DJLGMJ.........
            ..DJJJ..........
            ................
        """)
    for tip, bend, root in (
        ((8, 4), (9, 16), (8, 28)), ((16, 3), (15, 14), (7, 28)),
        ((23, 4), (19, 15), (9, 29)), ((29, 7), (23, 17), (10, 28)),
    ):
        poly(im, [(tip[0] - 1, tip[1]), (bend[0] - 2, bend[1]), (root[0] - 2, root[1]),
                  (root[0], root[1] + 1), (root[0] + 2, root[1] - 1),
                  (bend[0] + 1, bend[1]), tip], 'J')
        line(im, [root, bend, tip], 'L')
    for x, y, reach in (
        (9, 16, -6), (9, 13, 4), (8, 10, -5), (8, 7, 3),
        (13, 17, -5), (15, 13, 5), (15, 10, -4), (16, 7, 5),
        (18, 17, 6), (20, 13, -4), (21, 10, 6), (22, 7, -4),
        (20, 21, 7), (24, 16, 6), (27, 12, -5), (27, 9, 3),
    ):
        leaf(im, x, y, reach, 'JMH' if y < 14 else 'JGL')
    for outline, midrib in (
        ([(3, 11), (6, 12), (9, 17), (5, 16), (3, 14)], [(4, 12), (7, 15)]),
        ([(11, 10), (15, 7), (19, 7), (17, 11), (14, 13), (11, 13)], [(13, 11), (17, 8)]),
        ([(18, 15), (22, 12), (27, 12), (24, 16), (21, 17), (18, 17)], [(20, 15), (24, 13)]),
    ):
        poly(im, outline, 'J')
        line(im, [(x, y+1) for x, y in midrib], 'M')
        line(im, midrib, 'L')
    stamp(im, """
        ...DDDD.....
        ..DPYYOD....
        .DPYDPPOD...
        DPYOD.ODYYD.
        DYOD...DPOYD
        .DD.....DOYD
        .........DD.
    """, 5, 18)
    return im


def mushroom(im, stem, brim, top, highlights):
    poly(im, stem, 'N')
    poly(im, brim, 'N')
    poly(im, top, 'F')
    for points, color in highlights:
        poly(im, points, color)


def cap_cargo(size):
    im = blank(size, size)
    if size == 16:
        return stamp(im, """
            ................
            .....NNNN.......
            ...NNIWIFN......
            ..NIWIFFFFN.....
            .NIIFFEEEFFN....
            .NNTSSTSBNNN....
            ...NAITAN.NNNN..
            ....NIAN.NIWIFN.
            ....NIAN.NIFFFEN
            ...NITAN..NSTBN.
            ...NITAN.NITN...
            ...NTAAN.NIAN...
            ....NNN..NTN....
            ..........N.....
            ................
            ................
        """)
    mushroom(im, [(20, 17), (26, 17), (26, 22), (25, 25), (25, 28), (23, 30),
                  (19, 30), (17, 28), (18, 24)],
             [(16, 16), (19, 13), (25, 12), (28, 14), (30, 18), (29, 21),
              (26, 23), (21, 23), (16, 21), (14, 19)],
             [(17, 17), (20, 14), (25, 13), (28, 15), (29, 18),
              (26, 19), (19, 19), (15, 19)],
             [
                 ([(19, 24), (20, 21), (23, 22), (22, 27), (21, 29), (18, 28)], 'T'),
                 ([(19, 25), (20, 22), (21, 22), (20, 27), (19, 27)], 'I'),
                 ([(20, 15), (24, 14), (25, 15), (23, 16), (20, 17), (17, 17)], 'I'),
                 ([(22, 20), (27, 19), (29, 19), (28, 21), (26, 22), (20, 22), (16, 20)], 'S'),
             ])
    line(im, [(24, 20), (22, 22)], 'T')
    line(im, [(27, 20), (25, 22)], 'A')
    mushroom(im, [(7, 12), (16, 12), (15, 20), (15, 24), (17, 27),
                  (15, 29), (9, 30), (6, 28), (6, 24), (8, 19)],
             [(1, 12), (4, 8), (7, 5), (12, 3), (16, 3), (20, 5),
              (24, 9), (25, 12), (22, 15), (18, 17), (7, 17), (3, 15)],
             [(2, 12), (5, 8), (8, 5), (12, 4), (16, 4), (20, 6),
              (23, 9), (24, 12), (21, 14), (5, 14)],
             [
                 ([(8, 22), (9, 16), (14, 16), (13, 22), (14, 26),
                   (12, 28), (8, 28), (7, 26)], 'T'),
                 ([(9, 22), (10, 17), (12, 17), (11, 24), (12, 26), (9, 27), (8, 26)], 'I'),
                 ([(3, 13), (6, 9), (9, 6), (12, 5), (16, 5), (17, 6),
                   (13, 7), (12, 9), (8, 10), (7, 12)], 'I'),
                 ([(8, 8), (11, 6), (14, 6), (12, 7), (11, 8)], 'W'),
                 ([(5, 14), (18, 14), (23, 12), (21, 15), (17, 16), (8, 16)], 'S'),
             ])
    stamp(im, ('.T.T..T.TS', '..A.TA.SA.'), 8, 14)
    return im


def gem_cargo(size):
    im = blank(size, size)
    if size == 16:
        return stamp(im, """
            ................
            ......NN........
            .....NIEN.......
            ....NIFBEN......
            ....NFEFBN...N..
            ...NIFEBBN..NIF.
            ...NFEBBNN.NIFBN
            ...NBEBNNN.NFEBN
            .NNNBBNN.NNFEEN.
            NIFBNN..NFEFBN..
            NFEFBN.NFEBNN...
            .NEFBBNBBNN.....
            ..NBBNNNN.......
            ...NNN..........
            ................
            ................
        """)
    for outline, faces in (
        ([(16, 24), (17, 17), (23, 9), (27, 7), (30, 9), (30, 15),
          (25, 22), (21, 25)],
         [
             ([(17, 23), (19, 17), (25, 9), (28, 8), (28, 11), (24, 19), (20, 23)], 'E'),
             ([(19, 18), (24, 10), (28, 8), (26, 13), (22, 17)], 'F'),
             ([(23, 11), (25, 9), (28, 8), (25, 11)], 'I'),
             ([(21, 23), (24, 19), (29, 11), (29, 15), (24, 22)], 'B'),
         ]),
        ([(5, 22), (6, 12), (10, 5), (16, 1), (21, 5), (22, 11), (19, 19), (13, 24)],
         [
             ([(6, 21), (7, 12), (11, 6), (16, 2), (19, 6), (17, 12), (14, 20), (12, 22)], 'F'),
             ([(8, 13), (11, 6), (16, 2), (18, 5), (15, 9), (12, 10)], 'I'),
             ([(11, 8), (13, 5), (16, 3), (15, 6)], 'W'),
             ([(10, 15), (13, 11), (15, 11), (13, 17), (10, 20)], 'E'),
             ([(13, 22), (18, 11), (20, 6), (21, 11), (18, 18)], 'B'),
         ]),
        ([(1, 22), (4, 18), (9, 18), (17, 22), (20, 27), (16, 30), (10, 30),
          (3, 26)],
         [
             ([(2, 22), (5, 19), (9, 19), (16, 23), (17, 26), (11, 26), (6, 24)], 'F'),
             ([(3, 21), (5, 19), (8, 19), (9, 20), (6, 21)], 'I'),
             ([(3, 24), (11, 27), (18, 27), (16, 29), (10, 29)], 'B'),
             ([(7, 23), (9, 21), (13, 22), (15, 25), (12, 25)], 'E'),
         ]),
    ):
        poly(im, outline, 'N')
        for points, color in faces:
            poly(im, points, color)
    return im


APOTHECARY = """
    ......JJJJJJ......
    .....JLLMLMMGJ....
    ....JLLMLMMGGGJ...
    ...JHLMLMMGGGMGJ..
    ..JLLMLMMGGGMGGGJ.
    .JHLLLLMMGGGGGGGJJ
    JJJJJJJJJJJJJJJJJJ
    .DOCCOCCOOCCOCCOD.
    .DOCJOCJOOCCDOOOD.
    .DOJHJJMJODDDDOOD.
    .DOJLMJLGODKRDOOD.
    .DOJGMJGGODKRODOD.
    .DOCOCCOKODKRRDOD.
    .DKIUKFgTKDKRODOD.
    .DKUvKEBKODKRDKKK.
    .DYYYYCCCCDKDDKTSK
    .DRORRORDRDKOOASTA
    ..DDDDDDDDDDDDDAA.
"""


SHRINE = """
    .......AA.......
    ......ATSA......
    .....ATISSA.....
    ....ATSSSTSA....
    ...ATSSASSASA...
    ..ATTSSSASSASA..
    .ATTTSSSASSASAA.
    .AAAATSSSSAAAAA.
    ..ATSAAAAAASA...
    ..ASAKKIKKASA...
    ..ASAKIISKASA...
    ..ASAKTTSKASA...
    ..ASAITISKASA...
    ..ATKITTSKASA...
    ..ASAITISKASA...
    ..ASAITSTKASA...
    ..ASAIISSTASA...
    ..ATSTTTSSASA...
    ..ATTSSSASSAA...
    .ATTTSSSTSAA....
    .ATTSSyyDKSSA...
    .ASASTYgDAASA...
    .AATSSASSASAA...
    ..AAAAAAAAAAA...
"""


def ruin_sprite():
    im = blank(28, 36)
    # The broken return faces right. The taller face carries two surviving merlons.
    poly(im, [(1, 32), (3, 21), (5, 19), (5, 4), (6, 4), (6, 1), (10, 1),
              (10, 5), (12, 5), (12, 3), (15, 3), (15, 7), (18, 7),
              (18, 12), (20, 13), (20, 18), (22, 19), (22, 22),
              (25, 24), (25, 30), (27, 33), (24, 35), (5, 35)], 'A')
    poly(im, [(3, 30), (4, 22), (6, 20), (6, 5), (7, 5), (7, 2), (9, 2),
              (9, 6), (13, 6), (13, 4), (14, 4), (14, 8), (17, 8),
              (17, 13), (19, 14), (18, 28), (16, 32), (6, 33)], 'S')
    poly(im, [(7, 3), (9, 3), (10, 7), (14, 5), (15, 8), (17, 9),
              (17, 14), (16, 27), (14, 31), (6, 30), (6, 22)], 'T')
    poly(im, [(17, 15), (20, 19), (21, 20), (21, 23), (24, 25),
              (24, 30), (26, 32), (21, 34), (15, 32)], 'S')
    for y, x, end, joints in (
        (7, 6, 14, (8, 12)), (12, 6, 17, (10, 15)), (17, 6, 17, (8, 13)),
        (22, 5, 18, (7, 15)), (26, 4, 19, (9, 16)), (30, 3, 18, (7, 13)),
    ):
        line(im, [(x, y), (end, y)], 'S')
        for joint in joints:
            line(im, [(joint, y - 2), (joint, y)], 'S')
        line(im, [(x + 1, y + 1), (x + 3, y + 1)], 'I')
    stamp(im, """
        ....TA.....
        ..ITAS.....
        .ITAKKAS...
        .TAKKKKS...
        TAAKKKKA...
        ITAKKKKA...
        .TAKKKKA...
        .TAKKKKA...
        .TAKKKKA...
        .TTSTAAS...
        IIIITTTSA..
    """, 7, 10)
    line(im, [(15, 6), (15, 9), (18, 11), (18, 15), (20, 18), (20, 23), (22, 24)], 'A')
    stamp(im, ('SAS.', '..AS'), 17, 21)
    stamp(im, ('SSA..', '..ASS'), 19, 25)
    stamp(im, ('...AS', 'ASAAS'), 19, 29)
    stamp(im, ('ML..M', 'GLMML', 'SGGMG', 'ASSAA'), 4, 25)
    stamp(im, ('..ITA......', '.ITTSA..SA.', 'TTSSAA.TSTA', 'ASSAAASTSAA', '.AAAASAAAA.'), 1, 30)
    stamp(im, ('....TS......', '..TTSST..L..', '.ITSASSAGML.', 'ATSAASTAMGGA', '.AAAAAAAAAA.'), 14, 31)
    stamp(im, ('...SL..', '.L.MG.L', '.MGGMML', 'AAGGAAA'), 10, 32)
    return im


def wreck_sprite(searched):
    im = stamp(blank(28, 18), """
        ............................
        ......DDDD..................
        ...DDDPYYODDD...............
        ..DPWPPYYsOddDDD............
        .DPWPPYPOOddsOdRDDD.....D...
        .DPIPPYPOOddsROORRROD..DRD..
        .DPIPPYdsddhROCCORRDRDDRDRD.
        ..DPhsYsOddOROCCORDDRORDDRD.
        ..DDsOYdRsdROORDDRD.DRDDR...
        ...DPddORDDRORORDD...DDD....
        ....DDDDODRDRDRDD..DRD......
        ......DRRDDORRDRDRDRD.......
        .......DDDDDDDDDDDDD........
        ...........DRDDDRRDD........
        ............DDDDDD..........
        .............DDDD...........
        ............................
        ............................
    """)
    # Broken hoops still follow the wagon's raked canvas. The wheel lies forward.
    stamp(im, """
        ..DDDDD...
        .DCYYCOD..
        DCKKYKCOD.
        DYKKCKKCRO
        DYCCgOOKOD
        DOKKOKKORD
        .DORKCRRD.
        ..DDDDD...
    """, 2, 10)
    crate = ('..DDDDD.', '.DCYCOOD', 'DCYORODD', 'DCORRORD', '.DDDDDD.')
    open_crate = ('..DDDDD.', '.DCKKKRD', 'DCKKOROD', 'DCOCRODD', '.DDDDDD.')
    stamp(im, open_crate if searched else crate, 17, 10)
    stamp(im, open_crate if searched else crate, 10, 13)
    if searched:
        stamp(im, ('....DD.', '..DROD.', '.DROD..', '.DDD...'), 21, 14)
    else:
        stamp(im, ('..DD...', '.DdsD..', '.DhshD.', 'DhPssdD', 'DhsdddD', '.DDDDD.'), 21, 12)
    return im


def camp_sprite(searched):
    im = stamp(blank(24, 18), """
        ........................
        .......D................
        ......DPDD..............
        .....DPYOsDDD...........
        ....DPYWOsdhhDDD........
        ...DPYYODshssPOODD......
        ...DPYD.DdhddshOORD.....
        ..DPYD.DhsshdssORROD....
        .DPYD.DshddhdsOORRDRD...
        .DYOD.DDdshsOdORORDDRD..
        ..DDDRRDOdssOORORDDRRDD.
        ....DDDDDRROORRDDDDDDDD.
        .......DDDDDDDDD........
        ........................
        ........................
        ........................
        ........................
        ........................
    """)
    # A cold pit with charcoal on top of ash and a few stones turned out.
    stamp(im, """
        ...ASAA....
        .ASTSSSA...
        ASAdKdSTTA.
        SASsKKASSTA
        .ATSSdSASAA
        ..AAAASAA..
    """, 7, 12)
    if searched:
        stamp(im, ('.SA', 'STA', '.AA'), 20, 14)
        stamp(im, ('.R', 'RO', '.R'), 4, 13)
    else:
        stamp(im, ('.KKKDD', 'KvtvUD', 'KvUVVD', 'KVtVDD', '.KKDD.'), 3, 8)
    stamp(im, ('DO', 'RD'), 1, 11)
    stamp(im, ('RD', '.D'), 21, 12)
    return im


CARGO = {'herbs': herb_cargo, 'glowcap': cap_cargo, 'gems': gem_cargo}


def build():
    tiles = {
        'herb_patch': [herb_tile(shoots, False) for shoots in HERB_SHOOTS],
        'herb_patch_bare': [herb_tile(shoots, True) for shoots in HERB_SHOOTS],
        'glowcap': [cap_tile(caps, False) for caps in CAPS],
        'glowcap_bare': [cap_tile(caps, True) for caps in CAPS],
        'gem_rock': [stamp(blank(16, 16), rock, 0, 3) for rock in ROCKS],
    }
    for name, variants in tiles.items():
        strip = blank(64, 16)
        for index, tile in enumerate(variants):
            strip.alpha_composite(tile, (index * 16, 0))
        save(strip, 'tiles', name)
    for name, draw in CARGO.items():
        save(draw(16), 'icons', name)
        save(draw(32), 'items', name)
    sprites = {
        'apothecary': stamp(blank(18, 18), APOTHECARY),
        'ruin': ruin_sprite(),
        'shrine': stamp(blank(16, 24), SHRINE),
        'wreck': wreck_sprite(False),
        'wreck_searched': wreck_sprite(True),
        'abandoned_camp': camp_sprite(False),
        'abandoned_camp_searched': camp_sprite(True),
    }
    for name, sprite in sprites.items():
        save(sprite, 'sprites', name)


if __name__ == '__main__':
    build()
