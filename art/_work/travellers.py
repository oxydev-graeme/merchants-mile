"""Direction-specific silhouette drawings, fitted to three planted-foot poses."""
from atelier import *
from PIL import ImageOps
import merchant

# Each body is drawn above a separate set of feet. Profile drawings face left.
ACTORS = {
'player': ((12,16), {
'down':"""
....EEEE....
...EFFFFE...
..EFFTEEEB..
..EFEBBBBB..
..EBYPYOBB..
.RBBYKCKBB..
.COBCYCOBO..
.YCOOtttCBR.
.COEWPttrBR.
.ROEYBBBECB.
..BEECBBEO..
..EEBBCBEB..
.EEEBBBCBB..
.BBBBCCOBB..""",
'left':"""
....EEE.....
...EFFFEB...
..EFTFEEEB..
.EFFEEBBBB..
..YPCCEBB...
.CYKOOBBER..
..PCOOBCCOO.
..rttrOCYYOR
..EPtBOCYCOR
.EFEBBCOOCOR
..EBCCBOCCOR
..EBCYBOOOR.
.EEEBBBRR...
.BBBBBBB....""",
'up':"""
....EEEE....
...EFFFEE...
..EFTFEEEB..
..EFFEEEBB..
..EEEBBBBB..
..BBEEBBBB..
.RROrrrrOR..
.CCYYYYCCOB.
.CYPPPYYCOB.
.CYCCgCCCOB.
.ROCYCOCORB.
..OCYCCCOR..
.EERRRRRRB..
.BBBEEEEBB.."""}),
'ghoul': ((12,16), {
'down':"""
....GGG.....
...GHTTG....
...HITTHG...
...HKHKKG...
...LHGHIG...
....HGJG....
..GGTIGGG...
.GHHLTHLLG..
.HGJHIHGLH..
.HG.GHLG.LH.
.LG.HHLJ.GH.
.HG.rRrV..H.
IH..VVrVr.IH
H...V.VV...H""",
'left':"""
...GGG......
..HITHG.....
.HITTTHG....
.HKHLHLG....
.IHGJGG.....
.HIHLG......
..HJHGGLG...
...GTHHLHG..
..GHHGLLLG..
..HL.HLLG...
..HG.GLHG...
.HH..rRVV...
.IH..VVrrV..
.H...V.VV...""",
'up':"""
....GGG.....
...GTHHG....
...HTTHLG...
...HHTLGG...
...LHLLGG...
....LGGG....
..GGLTHGG...
.GHHLTHLLG..
.HGGLTHGGH..
.HG.GTLG.HG.
.LG.LTLG.GH.
.HG.RRrV..H.
IH..VrVVr.IH
H...V.VV...H"""}),
'wolf': ((14,10), {
'left':"""
...S.A........
...TSTA.......
..STITS......I
..TKSTTS...ATS
KTIITITTTSTTSA
.AIWIITSSSSSA.
..AAITSSSASSA.
...ASTAA..SSA.""",
'down':"""
...A.....A....
...TS...SA....
...TITSTTS....
..ASTTITSSA...
..ATKTTKTAA..S
..ASTIITIASSAS
...AIIKIIASSS.
...ASIIITASA..""",
'up':"""
...A.....A....
...TS...TA....
...STTTTSS....
...ASTSSSA....
..ASSTTSSAA...
..ATSTTSSSA...
..ATSATASSA...
...ASATSSAA..."""}),
'night_hound': ((14,9), {
'left':"""
....U.K......V
....UVV.....VU
...UUVV.....KV
..yyKVUU..UUUV
UuVVVUVAUUUVK.
KKKK.VUUKKVK..
....VUK..VVK..""",
'down':"""
....V....K....
....UV..VU....
....UUVVUU....
...VUUVVVVK..U
...VyyVVyyKVVU
...VVUVVUVKKV.
....VVKKVVKK..""",
'up':"""
....V....K....
....UV..VU....
....UUUVVU....
...VUUUVVVK...
...VUVUVVUK...
...VUVUVVUK...
....VUVUVVK..."""}),
'bog_lurker': ((16,14), {
'down':"""
.....L...H......
...GHLG.LL.G....
...MLHMLLGMG....
..MLLMHLMLMMG...
..MLHLLMMGMMMG..
.GHHLMLLGMLHMG..
.MgKHMMLGMgKMG..
.GLLHLHHMLMLGG..
..GGGGJJJJGGG...
.GMLHLLLLMGMMG..
GLLMMHLLMGGLLMG.
GMLG.GMMG..GMMG.""",
'left':"""
.......H..L.....
.....GHL.LL.G...
.....MLMLHMLG...
...GLLHLLMMLMG..
..MLHLMLMMGMMMG.
.GHHLMLGMLMMGMG.
.MgKHMMLMLGMMMG.
GHLHLLLMMMLMMGG.
GGGJJJJGGMMGGGG.
..MLHLLLMMGGMMG.
.GLLMGMLMGGLLMG.
.GMMG..GG..GMMG.""",
'up':"""
.....L...H......
...GHLG.LL.G....
...MLHMLLGMG....
..MLLMHLMLMMG...
..MLHLLMMGMMMG..
.GLLLMLLGMLLMG..
.MMHMMGMLHLLMG..
.GLLGMLLMLMLGG..
..GMLHLLMLMGG...
.GMMLLLMMGGMMG..
GLLMMMLMMGGLLMG.
GMLG.GGGG..GMMG."""}),
'sand_scorpion': ((12,9), {
'down':"""
.....OCCO...
....OY..YO..
....gu..CO..
........CO..
.CC...OCO.CC
gY.O.OgCO.Yg
CO.OYggCOROC
.CCOgOKKCOC.""",
'left':"""
.......OCCO.
......OYO.YO
......gr..CO
.CY....r..CO
gYO....CCCOR
.OOOCCYgCOR.
gYOOCYgCOOR.
.CY.OCOCO...""",
'up':"""
.CY.....CYC.
gYO.OO..OYg.
.COOCgO.OO..
...OCgCO....
.COOCgCOOOC.
...OCgCO....
.C.OYgCO.C..
..OCR..CY..."""})
}

# The tuple for each limb is its (x at standing, colour family).
# Two rows are reserved for legs on all actors except the low scorpion.
LEGS={
    'player': ([(3,'boot'),(7,'boot')], [(3,'boot'),(6,'boot')]),
    'ghoul': ([(4,'claw'),(7,'claw')], [(4,'claw'),(7,'claw')]),
    'wolf': ([(3,'fur'),(8,'fur')], [(3,'fur'),(9,'fur')]),
    'night_hound': ([(4,'dark'),(8,'dark')], [(4,'dark'),(9,'dark')]),
    'bog_lurker': ([(1,'web'),(11,'web')],[(1,'web'),(11,'web')])}
PAWS={'boot':('OR','DRR'),'claw':('LG','HHG'),'fur':('TS','ISA'),
      'dark':('UV','VKK'),'web':('MLG','HMLG')}

def render(name,face,step):
    (w,h),views=ACTORS[name]
    side=face in ('left','right')
    rows=views['left' if side else face].split()
    assert len(rows)==h-(1 if name=='sand_scorpion' else 2)
    assert all(len(row)==w for row in rows),(name,[(row,len(row)) for row in rows if len(row)!=w])
    im=stamp(blank(w,h),rows)
    if name=='sand_scorpion':
        if face=='up':
            stamp(im,['..OrO.OO.','...OOOCO.','..OOr.OCO.'][step],1,8)
        elif side:
            stamp(im,['O...OR','OR.OR.OR','OO..R..R'][step],3,8)
        else:
            stamp(im,['O..ROC..R','OR..OO.OR','R..COR..O'][step],2,8)
        if step!=1:
            # The pincers open alternately; the tail has a separate flick.
            x,y=(0,3 if step==0 else 6) if side else (0 if step==0 else 11,4)
            dot(im,x,y,'Y')
            if face=='up':
                dot(im,5 if step==0 else 8,7,'u')
            else:
                dot(im,6 if side else 3,1 if step==0 else 2,'C')
    else:
        limbs=LEGS[name][int(side)]
        if side and name in ('wolf','night_hound'):
            shadow='A' if name=='wolf' else 'K'
            for x,offset in ((5,step-1),(10,1-step)):
                line(im,[(x,6),(x+offset,7),(x+offset+1,8)],shadow)
        for i,(x,paw) in enumerate(limbs):
            shin,toes=PAWS[paw]
            if face=='up':
                toes=toes.replace('I','T').replace('H','L')
            phase=(step-1)*(1 if i==0 else -1)
            if side:
                stamp(im,shin,x,h-2)
                stamp(im,toes,x-1+phase,h-1 if phase<=0 else h-2)
            else:
                stamp(im,shin,x,h-2)
                stamp(im,toes,x+(i if name=='ghoul' else 0),h-1 if phase>=0 else h-2)
        if name in ('player','ghoul','bog_lurker') and step!=1:
            # A forward hand and an alternating receding elbow.
            if name=='player':
                stamp(im,'YP' if face!='up' else 'CO',2 if step==0 else 8,10 if not side else 11)
            if name=='ghoul':
                stamp(im,'IH',1 if step==0 else (3 if side else 10),14)
            if name=='bog_lurker':
                stamp(im,'HML',1 if step==0 else 11,12)
        if not side and face=='up' and name in ('wolf','night_hound'):
            # The tail crosses the rump when viewed from behind.
            c='TSA' if name=='wolf' else 'UVK'
            x=6+(step-1)
            stamp(im,[c,c[1:],c[0:2]],x,5)
    if face=='right':
        im=ImageOps.mirror(im)
        # Re-light the upper left of the newly exposed profile.
        for x,y,k in {'player':[(5,1,'F'),(1,8,'Y')],'ghoul':[(6,2,'T')],
                      'wolf':[(3,4,'T')],'night_hound':[(3,4,'U')],
                      'bog_lurker':[(4,4,'L')],'sand_scorpion':[(2,1,'Y')]}[name]:
            if im.getpixel((x,y))[3]:
                dot(im,x,y,k)
    return im

def build():
    for name,((w,h),_) in ACTORS.items():
        if name == 'player':
            sheet = merchant.walk_sheet()
        else:
            sheet=blank(w*3,h*4)
            for row,face in enumerate(('down','left','right','up')):
                for step in range(3):
                    sheet.paste(render(name,face,step),(w*step,h*row))
        save(sheet,'sprites',name+'_walk')
        save(render(name,'left' if name in ('wolf','night_hound') else 'down',1),'sprites',name)
    save(merchant.torch_strip(), 'sprites', 'torch_held')

if __name__=='__main__':
    build()
