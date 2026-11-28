"""Daylit town sprites. All coordinates are native pixels."""
from atelier import *


def casement(im, x, y):
    stamp(im, """
        DDDDDDD
        RFFOEER
        RIFOEFR
        ROOOOOR
        RFEOEBR
        REBOBBR
        YCCCCCO
    """, x, y)


def entry(im, x, y):
    # A recessed plank door with strap hinges and a brass latch.
    stamp(im, """
        ..DDDDD..
        .DCCCOOD.
        DCOYYCOOD
        RCOCCOCOD
        RCORROCOD
        RCYCCOCOD
        RCOCCOCOD
        RCOCCOyOD
        RCORROCOD
        RCOCCOCOD
        RCOOOOROD
        ITTTTTTSS
        .SSSSSAA.
    """, x, y)


def house():
    im=blank(32,32)
    rect(im,(3,13,28,30),'D')
    rect(im,(4,15,26,28),'P')
    rect(im,(24,15,27,28),'h')
    rect(im,(4,16,27,18),'Y')
    for x in (4,15,26):
        rect(im,(x,17,x+1,29),'R')
        line(im,[(x,19),(x,27)],'O')
    line(im,[(7,27),(13,21)],'O')
    line(im,[(17,24),(22,19)],'O')
    rect(im,(3,28,28,30),'d')
    stamp(im,'hh.sss..hh..s.hhh..s.hhh .sss..ss..ss....sss..ss.',4,29)
    entry(im,17,19)
    casement(im,7,19)
    stamp(im,'.HG..Lt LHMLuML .CCCOO. ..OOOR.',6,25)
    # Broad clay roof with a projecting half-timbered cross gable.
    poly(im,[(0,15),(7,4),(24,4),(31,15),(31,17),(0,17)],'D')
    poly(im,[(1,15),(8,4),(23,4),(29,15)],'r')
    poly(im,[(5,10),(8,5),(22,5),(19,10)],'t')
    line(im,[(8,4),(24,4)],'u')
    for x,y,pattern in [
        (6,7,'uuut .tt.'),(12,7,'rr.uuu'),(4,10,'tuuu .ttt'),
        (10,10,'uuut ..tt'),(2,13,'uttt .tt.'),(8,13,'ttuut'),
        (14,12,'ttt'),(3,16,'OOOOORRR')]:
        stamp(im,pattern,x,y)
    stamp(im,'DDDDD ITTTS .hss. .hTs. .ssh. .shs.',10,0)
    poly(im,[(14,16),(23,4),(31,16)],'D')
    poly(im,[(17,15),(23,7),(28,15)],'Y')
    line(im,[(16,14),(23,5)],'C')
    line(im,[(23,8),(23,15)],'O')
    line(im,[(18,15),(21,12)],'R')
    line(im,[(27,15),(25,13)],'R')
    return im


def inn():
    im=blank(48,40)
    # The upper storey projects one pixel over the ground floor.
    rect(im,(4,22,36,38),'D')
    rect(im,(5,24,35,36),'h')
    rect(im,(6,26,32,36),'P')
    for x in (5,12,24,34):
        rect(im,(x,24,x+1,36),'R')
    line(im,[(6,35),(11,30)],'O')
    line(im,[(26,29),(32,35)],'O')
    rect(im,(4,36,36,38),'d')
    stamp(im,'hhs..shh.hhh..s..hh...hhh..ssh.. .ss.sss..ss..ss....sss..ssss...',5,37)
    entry(im,15,27)
    for x in (6,26):
        casement(im,x,27)
    rect(im,(2,14,38,25),'D')
    rect(im,(3,15,36,23),'P')
    rect(im,(34,15,37,23),'Y')
    for x in (3,13,24,35):
        rect(im,(x,15,x+1,23),'O')
    for x in (6,16,27):
        stamp(im,'DDDDDD RPyOgR RyYOYR RCOOOR RYgOgR ROCOOR CCCOOO',x,16)
    rect(im,(2,23,38,23),'O')
    for x in (4,13,24,35):
        stamp(im,'CCO ORR .D.',x,24)
    # Blue-grey slate and a small, warm-windowed dormer.
    poly(im,[(0,13),(7,3),(29,3),(33,5),(40,14),(40,15),(0,15)],'K')
    poly(im,[(1,13),(8,4),(29,4),(37,13)],'A')
    poly(im,[(8,4),(29,4),(23,10),(4,10)],'S')
    line(im,[(8,3),(29,3)],'T')
    for x,y,pattern in [
        (8,6,'TTSS'),(15,5,'SSTT'),(21,6,'AASST'),(27,6,'SSS'),
        (5,9,'STTS'),(12,8,'AAS'),(23,9,'TSSS'),(29,9,'SSS'),
        (3,12,'SSST'),(9,12,'SSS'),(19,12,'SSST'),(26,12,'SSS'),(33,12,'SSS')]:
        stamp(im,pattern,x,y)
    stamp(im,'DDDDDD hhhssR .sCCO. .YhCO. .COsO. .hCOO.',26,0)
    stamp(im, """
        ......D......
        .....DOD.....
        ....DYCOD....
        ...DYPPCOD...
        ..DYPPCPCOD..
        .DOCCCCCCCOD.
        DDRDDDDDDRODD
        ..RYyOyYCR...
        ..RyyOgyOR...
        ..RCOOOOOR...
        ..DDDDDDDD...
    """,8,4)
    # Iron bracket, twin links and the painted tankard on the hanging sign.
    stamp(im,'A........ SAAAAAAAK A..A...A. A.A....A. AA.A...A.',38,15)
    stamp(im, """
        .DDDDDDD.
        DYYYYYYCD
        DCOOOOORD
        DOWWWWCRD
        DOWPPWWRD
        DOWPPORWD
        DOWPPWWRD
        DOCYYCORD
        DCCOOOORD
        .DDDDDDD.
    """,39,20)
    return im


def market():
    im=blank(32,24)
    rect(im,(3,4,27,19),'D')
    rect(im,(5,6,26,17),'R')
    for x in (3,26):
        rect(im,(x,2,x+1,23),'O')
        line(im,[(x,10),(x,21)],'C')
    # Five gores fan out from the back rail to a scalloped valance.
    for y in range(10):
        inset=(9-y)//3
        width=32-2*inset
        for dx in range(width):
            stripe=5*dx//width
            if stripe%2:
                colour='W' if y<3 else 'P' if y<8 else 'Y'
            else:
                colour='u' if y<3 else 't' if y<8 else 'r'
            dot(im,inset+dx,y,colour)
    for x,w,col in [(0,6,'t'),(7,5,'P'),(13,6,'t'),(20,5,'P'),(26,6,'t')]:
        rect(im,(x+1,9,x+w-2,10),col)
    # Pears, russet apples and a clay jar under the awning.
    stamp(im,'..H..L.. .HL.HHL. HLMLHMLH LMLMMLML',4,12)
    stamp(im,'..L..L. .ut..ut utuuttu trtrtrr',14,12)
    stamp(im,'.YYC. ..O.. .uCC. utCCO ttOOR .OOR.',23,10)
    rect(im,(2,15,28,21),'D')
    rect(im,(2,15,28,15),'Y')
    rect(im,(3,16,27,16),'C')
    rect(im,(4,17,26,20),'O')
    for x in (6,10,15,19,24):
        line(im,[(x,17),(x,20)],'R')
    stamp(im,'tPPt tWWt tPPt rYYr',5,16)
    # A slatted crate sits in front of the right support.
    stamp(im, """
        .CCCCCCCO
        YYYYYYYCO
        COOOCOCOR
        CCCCOCCOR
        COCOCOCOR
        COCCOOOOR
        YYYYYCCOR
        ORRRRRRRD
    """,23,16)
    return im


def lamp():
    return stamp(blank(6,18), """
        ..A...
        .TSAS.
        SAAAAS
        APWWYA
        APyWYA
        .YyyO.
        .ASAA.
        ..TA..
        .SSAS.
        ..SA..
        ..SA..
        ..SA..
        ..SA..
        ..SA..
        ..AA..
        .ASAA.
        .STSA.
        AAAAAA
    """)


def board():
    return stamp(blank(16,20), """
        ...O........O...
        ..CCCCCCCCCCCC..
        .YCCCCCCYCCCCCO.
        COOOOROOOOROOOOR
        RDDDDDDDDDDDDDDR
        .RCCCCCOOCOOOOR.
        .RCWSCWWOOYSYOR.
        .RCWPWWWOCWPPOR.
        .ROWssPWOCYYPOR.
        .RCWPPWWOCYPROR.
        .RCWsWWIODrtrOR.
        .ROWPPWIOROOOOR.
        .RCIIWIROOCCOOR.
        .COOOOCCOOOOOOR.
        .DDDDDDDDDDDDDD.
        ..COR......COR..
        ..COR......OOR..
        ..COR......COR..
        ..OOR......COR..
        ..ORR......ORR..
    """)


def well():
    return stamp(blank(16,16), """
        ....CCCCCCC.....
        ...OYYYCCCOO....
        ..OCCCYCCOCCO...
        .OYYCCOOYCCOCO..
        OCOOCCCOCOCCOOR.
        RDDDDDDDDDDDDDDR
        ..CO...Y....OR..
        ..COCCCOCCCCORO.
        ..CO...O....ORR.
        ..COhh.O.hhhOR..
        .hITSSAYSAAShh..
        hITSAKKOKKAASSh.
        TSSITTTSSAhYYOAd
        ShsshhssTTCOOCSs
        .dssshhssAOCOOA.
        ..ddddddss.OOR..
    """)


def build():
    for name,fn in [('house',house),('inn',inn),('market_stall',market),
                    ('lamp_post',lamp),('notice_board',board),('well',well)]:
        save(fn(),'sprites',name)


if __name__=='__main__':
    build()
