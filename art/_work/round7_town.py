"""Street furnishings and buildings drawn on the same scale as the square."""
from atelier import blank, line, poly, rect, save, stamp
from settlement import casement, entry


def bench():
    return stamp(blank(18, 10), """
        ..R............R..
        .RYYYYYYYYCCCCCCR.
        .OCCCOCCCCCOCCCCR.
        .ORRRRRRRRRRRRROR.
        .RYCCCCCCCCCCCOOR.
        .RRC.........ORRR.
        OYYYYYYCCCCCCCCCCO
        RCOCCOCOOOCOOOOOOR
        .ROD..........ORD.
        .RDD..........RDD.
    """)


def barrel():
    return stamp(blank(10, 12), """
        ..RRRRRR..
        .RYYCCCCR.
        RCYYCCOOOR
        DCOOCOOORD
        ASSTSASSAA
        RCCOCOOROD
        RCYOCOOROD
        RCYOCOOROD
        ASSTSASSAA
        .COCOOROD.
        .RCCOORRD.
        ..RRRRDD..
    """)


def crates():
    return stamp(blank(16, 14), """
        .......OOOOOO...
        ......OYYYYYCO..
        .....OPYYCYCOOR.
        .....RYYCCCCORS.
        .....RYOORCYORD.
        ....ORCCORYCORD.
        ..OOYRCCOYOCORD.
        .OYYCRCOYCOCORD.
        OYPYCRRRRRRRDDO.
        RYYYCCCCCCCCORR.
        RCOOOROOCCOCCRR.
        RCYCCCCCROOOCRD.
        RYCOOOCCCROCCRD.
        .RRRRRRRRRRDDD..
    """)


def planter():
    return stamp(blank(16, 10), """
        ...W......W.....
        ..WyW.u..WyW....
        ...Y.tut..MY....
        .LGMG.M.LGML.u..
        GMMLMGMMLMMMtut.
        .OYYOYYOYOOOCCO.
        .RCYCCCCCCCCOOR.
        ..CYCCOCCCCOOR..
        ..ROOCOCOOOOOR..
        ..RRRRRRRRRRDD..
    """)


def haybale():
    return stamp(blank(14, 10), """
        ...OCCCOCOO...
        ..CYPyYOCYCO..
        .CPPPYYRCYYCO.
        OPyYPPYRCYYPCR
        OYPYyPYRCYYCOR
        CYPPYYPRYYCORR
        CYYYPCYOYOYORR
        .CYOCYCRYCCOR.
        .OCYCYORCORRD.
        ..OOOORRRRD...
    """)


def cottage():
    im = blank(32, 32)
    # Coarse rubble stone with an offset masonry course at the base.
    rect(im, (3,13,28,30), 'D')
    rect(im, (4,15,27,29), 's')
    rect(im, (24,15,27,28), 'd')
    for x, y, marks in [
        (4,16,'hhs.hhshh.hhhss.sh .s.s..s.s..s..ss.'),
        (4,19,'IThT.hhs.Ih.sThhhs.h .hh.s.s.h..h.ss.h'),
        (4,23,'Thh.hhs.hh.hhs.sThh .hs..s..s...hs.'),
        (4,26,'hhs.Ihs.hshh.Th.s .ss..s..s.s...s'),
        (4,29,'Thh.h.hsss.hhh.hss.shss'),
    ]:
        stamp(im, marks, x, y)
    casement(im, 7, 19)
    entry(im, 17, 19)
    # Slate with a right-facing return and a chimney on the left pitch.
    poly(im, [(0,14),(6,5),(25,5),(31,13),(31,16),(0,16)], 'K')
    poly(im, [(1,13),(7,6),(24,6),(20,14),(1,14)], 'A')
    poly(im, [(22,14),(25,7),(30,14)], 'N')
    line(im, [(6,5),(24,5)], 'T')
    for x, y, marks in [
        (6,7,'SSST AS..'),(13,7,'SSTSS .SS'),(20,7,'SSS'),
        (4,10,'STSS .SS'),(10,10,'SSSS .A.A'),(16,10,'SSTT'),
        (2,13,'SSTSSS'),(9,13,'SS.ST'),(16,13,'STSSS'),(24,13,'AAS'),
    ]:
        stamp(im, marks, x, y)
    line(im, [(1,15),(30,15)], 'S')
    stamp(im, 'DDDDD hhhss .hsd. .Thd. .hsd. .sdd. .sdd.', 8, 0)
    return im


def townhouse():
    im = blank(40, 40)
    # Narrow facade and a recessed side wall under the right return.
    poly(im, [(4,14),(28,12),(36,17),(36,36),(28,38),(4,38)], 'D')
    rect(im, (5,16,28,35), 'h')
    poly(im, [(28,15),(35,18),(35,35),(29,37)], 'R')
    poly(im, [(29,18),(34,20),(34,29),(29,30)], 's')
    line(im, [(31,22),(31,30)], 'R')
    line(im, [(34,29),(29,34)], 'O')
    rect(im, (6,15,26,24), 'P')
    rect(im, (5,27,26,35), 'Y')
    for x in (5,16,26):
        rect(im, (x,16,x+1,36), 'R')
        line(im, [(x,17),(x,24)], 'C')
        line(im, [(x,27),(x,35)], 'O')
    line(im, [(7,34),(12,31)], 'O')
    line(im, [(21,28),(25,32)], 'O')
    rect(im, (4,24,28,26), 'D')
    rect(im, (4,24,27,24), 'O')
    rect(im, (4,36,28,38), 'd')
    stamp(im, 'hhs.hhh.sss.hhh.sshh.hhs .ss.s...ss.ss....s..sss', 5, 37)
    casement(im, 8, 18)
    casement(im, 18, 18)
    entry(im, 13, 27)
    stamp(im, 'DDDD RFFR RIER REBR YOOR', 7, 28)
    stamp(im, 'DDDDDD hhhhhR .sCCO. .hCCO. .sCOO. .sCOO.', 28, 2)
    # Steep cross-gable frames a loft light and is set forward of the roof.
    poly(im, [(4,15),(15,0),(27,3),(39,15),(39,17),(28,17),(19,14)], 'D')
    poly(im, [(16,1),(26,4),(37,15),(28,15)], 'r')
    line(im, [(18,2),(26,4),(36,14)], 'u')
    for x, y, marks in [(22,6,'tt.'),(24,8,'ttut'),(26,10,'tuttt'),
                        (29,12,'tttut'),(32,14,'ttttt')]:
        stamp(im, marks, x, y)
    poly(im, [(0,16),(14,0),(16,0),(31,16),(31,17),(0,17)], 'D')
    poly(im, [(4,15),(15,3),(27,15)], 'P')
    poly(im, [(16,5),(27,15),(20,15)], 'Y')
    line(im, [(1,15),(14,0)], 'u')
    line(im, [(16,1),(29,15)], 'r')
    line(im, [(4,15),(26,15)], 'R')
    line(im, [(6,15),(12,10),(15,4)], 'O')
    line(im, [(24,15),(19,10),(16,5)], 'O')
    stamp(im, '.DDD. DFFBD DOOOD REEBR YCCCO', 13, 9)
    line(im, [(0,16),(29,16)], 'O')
    return im


def tavern():
    im = blank(56, 44)
    # Broad two-storey front with a projecting upper storey.
    rect(im, (4,26,48,42), 'D')
    rect(im, (5,27,46,39), 'P')
    rect(im, (41,27,47,39), 'h')
    for x in (5,20,29,44):
        rect(im, (x,27,x+1,40), 'R')
        line(im, [(x,28),(x,36)], 'O')
    for x in (6,30):
        line(im, [(x,38),(x+5,32)], 'O')
        line(im, [(x+7,32),(x+13,38)], 'O')
    rect(im, (4,40,48,42), 'd')
    stamp(im, 'hhs.hh.ss.hhh.sshh..shh.sshh..hhs..shh.hhs .ss..ss.ss..ss...ss...sss..ss...sss.ss', 5, 41)
    casement(im, 10, 30)
    casement(im, 34, 30)
    entry(im, 22, 31)
    rect(im, (2,16,50,28), 'D')
    rect(im, (3,17,48,25), 'P')
    rect(im, (42,17,49,25), 'Y')
    for x in (3,17,29,41,48):
        rect(im, (x,18,x+1,25), 'O')
    for x in (7,20,32):
        casement(im, x, 19)
    line(im, [(42,25),(47,20)], 'R')
    rect(im, (2,26,50,26), 'O')
    for x in (4,17,28,41,48):
        stamp(im, 'CCO ORR .D.', x, 27)
    # Russet shingles, chimney and a half-timbered dormer.
    stamp(im, 'DDDDDDD hhhsSSR .hssOR. .sThOR. .hsCOR. .hhCOR. .sCORR.', 35, 0)
    poly(im, [(0,15),(9,4),(37,4),(42,6),(51,15),(51,17),(0,17)], 'D')
    poly(im, [(1,15),(10,5),(37,5),(47,15)], 'r')
    poly(im, [(7,10),(11,5),(36,5),(29,10)], 't')
    poly(im, [(42,10),(48,15),(39,15),(35,13)], 'R')
    line(im, [(10,4),(36,4)], 'u')
    for x, y, marks in [
        (9,6,'uutt'),(15,6,'ttttuu'),(25,7,'uut.t'),(32,6,'tttuu'),(38,7,'tut'),
        (6,9,'tttuut'),(22,10,'uuttt'),(29,10,'ttuut'),(35,10,'tt.tu'),
        (3,13,'uutttt'),(23,14,'uuuttt'),(31,13,'tutttt'),(40,14,'tttuu'),
    ]:
        stamp(im, marks, x, y)
    poly(im, [(7,16),(16,5),(18,5),(28,16),(28,18),(7,18)], 'D')
    poly(im, [(10,16),(17,7),(24,16)], 'Y')
    poly(im, [(11,15),(17,8),(20,11),(16,13),(16,15)], 'P')
    line(im, [(8,15),(16,5)], 'u')
    line(im, [(16,9),(16,15)], 'O')
    line(im, [(18,10),(23,16)], 'O')
    stamp(im, '.RRRR. RyyYOR RYgYOR RCOOOR', 15, 13)
    line(im, [(2,17),(48,17)], 'O')
    # The bench has its own feet in front of the west window and pier.
    im.alpha_composite(bench(), (3,34))
    stamp(im, 'A......... SAAAAAAAK. A...A...A. A...A...A.', 46, 19)
    stamp(im, """
        .RRRRRRRR.
        RYCCCCCOOD
        RCrrrrrORD
        RCWWWWrORD
        RCWPPWYYRD
        RCWPPWrYRD
        RCWYPWYYRD
        RCCYYCOORD
        RCOOOOOORD
        .RRRRRRDD.
    """, 46, 23)
    return im


def build():
    for draw in (tavern, cottage, townhouse, barrel, crates, bench, planter, haybale):
        name = {cottage: 'house_b', townhouse: 'house_c'}.get(draw, draw.__name__)
        save(draw(), 'sprites', name)


if __name__ == '__main__':
    build()
