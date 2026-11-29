"""Four compatible swatches per terrain. Coordinates are native pixels."""
from atelier import *

# Interior motifs may move between variants. The marks crossing a boundary
# are wrapped around the tile and are common to all four swatches.
def wrap(im, pattern, x, y):
    for dy,row in enumerate(pattern.split()):
        for dx,c in enumerate(row):
            if c != '.':
                im.putpixel(((dx+x)%16,(dy+y)%16), PAL[c])

def ground(base, boundary, patches, v):
    im=blank(16,16,base)
    for x,y,p in boundary:
        wrap(im,p,x,y)
    offsets=[(0,0),(2,-1),(-1,2),(1,1)]
    for i,(x,y,patterns) in enumerate(patches):
        ox,oy=offsets[(i+v)%4]
        p=patterns[(v+i)%len(patterns)]
        w=max(map(len,p.split()))
        h=len(p.split())
        stamp(im,p,max(1,min(15-w,x+ox)),max(1,min(15-h,y+oy)))
    return im

def grass(v):
    return ground('L',[(15,9,'ML. .ML'),(5,15,'H. .L')],[
        (2,5,['H.H .M.','..H HM.','H.. .MM']),
        (8,10,['MLM .M.','.H.. LMM.','..H .MM']),
        (9,2,['M. .M','H','ML'])],v)

def forest(v):
    return ground('G',[(15,11,'MM'),(4,15,'JG .J')],[
        (2,2,['.MM MMM','MM. .LM','MML .M.']),
        (8,7,['..d. dsd. .RJ.','..d. ssR. .R..','Md.. .sd. ..RJ']),
        (4,10,['.M MJ','JJ .J','MJ']),
        (10,3,['J. .J','M','d'])],v)

def hills(v):
    return ground('s',[(15,6,'dd'),(4,15,'Ls .d')],[
        (2,3,['.L. LLd .dd','LL. .dd','L.. .Ld']),
        (8,8,['.hh .sd','hd','hh s.']),
        (3,11,['dss .dd','dd. .d.','Ld .d']),
        (11,2,['h','L','dd'])],v)

def desert(v):
    return ground('Y',[(14,5,'PP.. ..CC'),(4,15,'P')],[
        (2,9,['...PP .PP.. CC...','..PP PP.. C...','..P. PP.. .CC.']),
        (7,3,['...P PPP. .CC.','..PP PP.. C...','PP. .CC']),
        (10,11,['C. .C','C','P'])],v)

def terrain(name,v):
    variants = {
      'grass':grass, 'forest_floor':forest, 'hills':hills, 'desert_sand':desert,
      'deep_water':lambda n:ground('N',[(15,5,'BB')],[
          (2,9,['...BBBB BBBB...','...BBB BBBB..','..BBBB BBB...']), (8,3,['BBB','BB','..BB BBB.'])],n),
      'water':lambda n:ground('E',[(15,12,'FEF'),(5,15,'B')],[
          (2,4,['...FF .FFF. BB...','..FF FF.. .BB.','..FFF FF...']),
          (8,10,['..F FF. B..','FF. .BB','..FF BB..']),
          (9,2,['B','BB','F'])],n),
      'sand':lambda n:ground('P',[(15,8,'YPY'),(7,15,'Y')],[
          (2,3,['Y. .Y','YY','Y']), (8,9,['.h YY','.Y Y.','Y.. ..h']),
          (4,11,['W','Y','YY'])],n),
      'road':lambda n:ground('C',[(15,10,'ss'),(6,15,'O')],[
          (3,4,['sss.. ..sss','ss.. .sss','Csss ..ss']),
          (9,9,['YY. .s.','sYY','Y. .s']), (3,11,['O','s','ss']),
          (7,2,['s','Y','ss'])],n),
      'swamp':lambda n:ground('d',[(15,11,'GsG'),(8,15,'G')],[
          (2,4,['...L.. .LGMG. GMMMGG .GGG..','..L.M. GMMGMM .GGG..','G.LMM. GMMGMG .GGG..']),
          (7,9,['..GGGG .GJEEJG GGJJGG.','..GGGG GJEEJJ .GJJG.','..GGGG GEJJJG .GGGG.']),
          (8,2,['L. MG','MLG','GG'])],n),
      'bog_water':lambda n:ground('J',[(15,7,'GG'),(3,15,'G')],[
          (2,4,['.MMM GMG.','MMG .G.','.MG GG.']),
          (7,10,['..GG BGG.','BB. .GG','BGGG']), (10,2,['G','MG','G'])],n)}
    if name in variants:
        return variants[name](v)
    if name in ('tall_grass','flowers'):
        im=blank(16,16)
        loc=[[(1,2),(9,5),(4,11)],[(5,3),(1,10),(10,12)],[(2,5),(10,2),(7,10)],[(9,8),(1,3),(2,12)]][v]
        if name=='flowers' and v%2:
            loc=loc[:2]
        for i,(x,y) in enumerate(loc):
            a=(i+v)%4
            if name=='tall_grass':
                motifs=['.H... .H..M MH.LM .MLMG ..GG.','...H. M..LM .MHL. .MLM. ..GG.',
                        '..H.L ..H.M L.MLM .MLM. ..GG.','...L. H..LM .L.HM .MLMG ..GG.']
            else:
                motifs=['.W.. WyW. .M.H G.ML .GG.','.u.. tyu. .M.L .MG. ',
                        '.y.. ygy. .M.H .GM.','.W.. WPy. .M.. HM.L .GG.']
            stamp(im,motifs[a],x+(v+i)%2,y-((v+i)%3))
        return im
    if name in ('tree','rock','cactus','mountain'):
        return obstacle(name,v)
    if name=='bridge':
        im=blank(16,16,'O')
        for i,y in enumerate((0,4,8,12)):
            rect(im,(0,y,15,y), 'C')
            rect(im,(0,y+3,15,y+3),'R')
            x=(3+7*i+v*3)%12+1
            stamp(im,['CC','CCC','CC','C'][v],x,y+1)
            if (i+v)%3==0:
                stamp(im,'O R R',x+1,y)
            elif (i+v)%3==1:
                stamp(im,'COC .RR',x-1,y+1)
            elif i%2==0:
                stamp(im,'Y . R',x+1,y)
        return im
    if name=='town_floor':
        return cobbles(v)
    if name=='street':
        return street(v)
    raise KeyError(name)

def cobbles(v):
    # Courses follow shallow arcs. Heights and upright joints match across
    # tile edges, while the widths of the interior cobbles vary.
    im=blank(16,16,'I')
    courses = [(-2, (5,6,5)), (1, (5,4,7)), (-3, (5,5,6)), (0, (5,6,5))]
    profiles = [(0,0,0,1,1,2,2,3,3,3,2,2,1,1,0,0),
                (0,0,1,1,2,2,2,3,3,2,2,1,1,1,0,0)]
    for row,(start,widths) in enumerate(courses):
        x=start
        shift=0 if row==0 else (0,1,-1,0)[(v+row)%4]
        for i,width in enumerate((widths[0],widths[1]+shift,widths[2]-shift)):
            for dx in range(width):
                xx=(x+dx)%16
                yy=row*4+profiles[row%2][xx]
                # Light dust fills part of the joint between each pair.
                if dx==0:
                    wrap(im,'h h h',xx,yy+1)
                else:
                    tint='P' if i==(row+v)%3 and dx>2 else 'h'
                    wrap(im,tint,xx,yy)
                    if dx==width-1 and (row+i)%2==0:
                        wrap(im,'P',xx,yy+1)
            x+=width
    return im

def street(variant):
    im = blank(16, 16, 'h')
    # Shallow courses drift across the edge. Keep the crossing stones
    # the same while shifting interior joints and the worn highlights.
    courses = (
        (-1, (4, 9, 14), (0,0,0,0,1,1,1,0,0,0,0,1,1,0,0,0)),
        (3,  (2, 7, 12), (0,0,0,1,1,1,0,0,0,0,0,0,-1,-1,0,0)),
        (7,  (4, 9, 14), (0,0,0,0,0,1,1,1,0,0,0,1,1,0,0,0)),
        (11, (2, 7, 12), (0,0,0,1,1,0,0,0,0,0,1,1,1,0,0,0)),
    )
    offsets = (0, 1, -1, 0)
    for row, (height, joints, bend) in enumerate(courses):
        for x in range(16):
            if (x + 2*row) % 6 != 3:
                wrap(im, 's', x, height + bend[x])
        offset = offsets[(variant+row) % 4] if row else 0
        for i, x in enumerate((joints[0], joints[1]+offset, joints[2])):
            y = height + bend[x]
            wrap(im, 's s', x, y+1)
            wrap(im, 's', x+1, y+3)
            if i != 2 and (i+row+variant) % 3 != 1:
                wrap(im, 'I', x+2, y+2)
                if row and (i+variant) % 2 == 0:
                    wrap(im, 'I', x+3, y+2)
    return im


CROWNS=[
""".....GGGG......
...GMLHLLGG....
..MLHLLLMLMGG..
.GLLHLMLHLLMMG.
GMLLLMMLLLMLMG.
GLLLMMLLMLLMGGG
GLHMLMLHLLMLMMG
.MLLGGLLLLMMMGG
GMLMLMLLMMGLLMG
.GLLLMMGGMLLMGJ
..GMMGMLLLMMGJ.
...GGGMMLMMGJJ.
.....GGGMGGJ...""",
""".....GGG......
...GMLHLGG....
..GLLHLLLMG...
.GLLLMLLLMMG..
.MLLMGMMHLLMG.
GMLMLLLLLLMMMG
GLHLLLMLMMMLMG
GLLLLMMMMLLLMG
.MMMMLLMLLLMGJ
..GGMLLLMMGGJ.
...GMMMLMMGJ..
.....GGGGJJ...""",
"""......GM......
.....GLLG.....
.....MHLM.....
....MLHLLG....
...GLLMLMMG...
..GLLMMGLLMG..
....MLHLLMG...
...MLLLMMLMG..
..GLLLMGGLLMG.
.GLLMMGMLLMMG.
...MLLHLLLLG..
..MLLLLLMMLMG.
.GMMMGMGGMMGGJ
...GGGGJJGGJ..""",
"""......MG......
.....MLLG.....
....GHLMMG....
....MLHLLG....
...MLLLMMLG...
..GLLLMGLLMG..
....MLLHMG....
...MLHLLMMG...
..GLLLMMGLLG..
.GLLMGMLLMMMG.
...MLLLMMLG...
..GLLMMMLMMG..
.GMMMGGGMMMGJ.
...GGGJJGGJ..."""]
ROCKS = (
    (5, 9, """
        ..TTS..
        .TITSA.
        TTTSASA
        .SSSAA.
        ..AAA..
    """),
    (2, 7, """
        ........ST...
        .......TSSA..
        ......STTSAA.
        ..TS...SAAA..
        .TSSA........
        .SAAS.....TS.
        .....TS..TSAA
        ....SSAA..AA.
        .....AA......
    """),
    (2, 5, """
        .....STT....
        ...STITTSA..
        ..STTITSSSA.
        .STTTSSASSSA
        TTSTSSATSSAA
        TSSSSATSSAAA
        .STSSSSSAAAS
        ..ASSSAAAAA.
        ...AAAAAAA..
    """),
    (1, 4, """
        ...STSS.......
        ..STITS..TTS..
        .STTTSS.STTSA.
        TTSTSA..TITSSA
        TSSSSA.STTSSAA
        .STSSSA.TSSASA
        .ASSASA.TSAAAA
        ..ASSSAA.SSAA.
        ...ASSSAAAAA..
        ....AAAAA.....
    """),
)
CACTI=[
""".....GG....
....MLMG...
....MHMG...
....MLMG.GG
.GG.MLMG.LG
.LG.MLMG.LG
.LG.MHMGMMG
.LG.MLMGGG.
.LMMMLMG...
..GGMLMG...
....MLMG...
....MLMG...
....MGGG...""",
"""....GG.....
...MLMG....
...MHMG....
.G.MLMG....
.LGMLMG....
.LGMLMG..G.
.MLMLMG.LMG
..GMLMG.LMG
...MLMGMLMG
...MHMMMGG.
...MLMGG...
...MLMG....
...MGGG...."""]
CACTI += [
"""...GG......
..MLMG.....
..MHMG..GG.
..MLMG.LLMG
..MLMG.LMG.
..MLMLMMMG.
..MHLMMGG..
..MLMG.....
..MLMG.....
..MGGG.....""",
"""......t....
.....uyGG..
....MLHLMG.
....MLHLMG.
.GG.MLLLMG.
.LG.MLMLMG.
.LGMMLMLMG.
..MMMLMLMG.
...GMLMLMG.
....MLMLMG.
....MLMLMG.
....MGGMGG."""]

def obstacle(name,v):
    if name=='tree':
        im=blank(16,16)
        x=[0,1,1,0][v]
        stamp(im,'JJJJ. .JJJJ',x+6,13)
        stamp(im,'COOR CORR COOR ORR.',x+6,12)
        stamp(im,CROWNS[v],x,[0,1,0,0][v])
        return im
    if name=='rock':
        im=blank(16,16)
        x, y, marks = ROCKS[v]
        return stamp(im, marks, x, y)
    if name=='cactus':
        im=blank(16,16)
        stamp(im,CACTI[v],1+v//2,[1,1,4,2][v])
        return im
    # A small spur straddles both axes. The larger outcrop stays inside
    # the crop, so a different summit can meet the same continuation.
    im=blank(16,16,'A')
    wrap(im, """....SS.....
                ...STSAA...
                ..STTSSAA..
                .STSTASASA.
                STTSAAASAA.
                SSASAAASSSA
                .SAAASSSA..
                ..AASS.....""", -5,11)
    wrap(im,'..SS STSA SA..',12,-1)
    crags=[
      """........TS....
         .......TISA...
         ......TTSSAA..
         ....STISTASA..
         ...STTSTSASAA.
         ..STSSSTASSSAA
         ..TTASTASSASAA
         .STAASTASSAAS.
         STAASTSSAASASA
         TSSSTSSAAASAA.
         .SSTSSAASSA...
         ..SSAAASS.....""",
      """....TT........
         ...TISAA......
         ..STTTASS.....
         ..TTSTASTSA...
         .SSTSSSASSTA..
         .TSTSASSASSSA.
         TTATASSSASASA.
         TSASASSTSSAASA
         SASSAATSSAA.S.
         .SSAASTSSA....
         .....TSSA.....
         .....SS.......""",
      """........TS....
         ......STIS....
         .....STTSAS...
         ...SSTTASAAS..
         ..STSTSAASSS..
         .STTSSASSTASA.
         STTSASSTSAASSA
         SSASSTSTASASAA
         ..STTSASSASAA.
         .STTSAASSAA...
         .SSSAA..SA....
         ..SA..........""",
      """.....TS.......
         ....TISA......
         ...STTSSA.....
         ...TTASSS.....
         ..STSASSTA....
         .STSASSTAAS...
         STTASSTASSAS..
         TSASSTASAASSSA
         .ASSTSSASSSAAS
         ..STSAASSTA...
         .STSA..SSA....
         .SSA.........."""]
    stamp(im,crags[v],1,[2,1,1,3][v])
    return im


NAMES='deep_water water sand grass tall_grass flowers forest_floor tree hills rock mountain desert_sand cactus swamp bog_water road bridge town_floor street'.split()

def build():
    for name in NAMES:
        strip=blank(64,16)
        for v in range(4):
            strip.paste(terrain(name,v),(v*16,0))
        save(strip,'tiles',name)

if __name__=='__main__':
    build()
