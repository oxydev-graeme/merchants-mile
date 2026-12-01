"""Draw the HD people and creatures directly on their game-sized canvases."""
from pathlib import Path

from PIL import Image, ImageDraw

WORK = Path(__file__).resolve().parent
HD = WORK.parents[1]
PALETTE = list(Image.open(HD / 'palette.png').convert('RGBA').getdata())
GLYPHS = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijkl'
NEAREST = Image.Resampling.NEAREST


def cel(size, shadow):
    im = Image.new('RGBA', size)
    if shadow:
        ink = PALETTE[0][:3]
        draw = ImageDraw.Draw(im)
        x0, y0, x1, y1 = shadow
        draw.ellipse(shadow, fill=(*ink, 60))
        draw.line((x0 + 2, y1 - 1, x1 - 2, y1 - 1), fill=(*ink, 85))
    return im


def stamp(im, x, y, rows, colors=None):
    mapping = dict(zip(GLYPHS, PALETTE))
    if colors:
        mapping.update({key: PALETTE[value] for key, value in colors.items()})
    for dy, row in enumerate(rows.split()):
        for dx, key in enumerate(row):
            if key != '.' and 0 <= x + dx < im.width and 0 <= y + dy < im.height:
                im.putpixel((x + dx, y + dy), mapping[key])


def shapes(im, coords, color):
    ImageDraw.Draw(im).polygon(coords, fill=PALETTE[color])


def stroke(im, coords, color, width=1):
    ImageDraw.Draw(im).line(coords, fill=PALETTE[color], width=width)


# Skin tones are shared, while the crown and the hood opening have their own ramps.
FACE = dict(o=8, s=9, m=45, l=10, h=11, c=17, v=37, a=46, b=22, e=0,
            r=23, t=25, f=7, g=24, k=21, p=20)
POT = 'o.o moo hls mso .o.'
IRON = dict(o=40, m=4, h=5, l=42, s=41)

# Four separate head drawings preserve the hair part, hood fold and face in each view.
HEADS = {
    'player': (
        '''
        ...llll...
        ..hmllll..
        .hlllmmoo.
        .hlmccsso.
        hlscbbkco.
        hlmbeaevo.
        .lmbkavvo.
        .lmtavvso.
        ..stggro..
        ''',
        '''
        ...llll...
        ..hllllmo.
        .hlmmmlmmo
        .lmsocmmso
        .lcbbvomso
        .sbeavomso
        kbbaavmso.
        .vbatrmso.
        ..stggro..
        ''',
        '''
        ..llll....
        .hhlllmo..
        hlllmmsso.
        hlmmsocc..
        lmmsocba..
        lmsovabe..
        .msovabba.
        .smmgtaav.
        ..osrggv..
        ''',
        '''
        ...llll...
        ..hhlllmo.
        .hllllmmo.
        hlllllmsso
        hlllmmsmso
        .hllmmsmso
        .llmmsmso.
        ..smmsso..
        ...osso...
        ''',
    ),
    'villager_a': (
        '''
        ...llh...
        ..hllmo..
        .hlmllso.
        .hlobkso.
        .lmbeavo.
        .hmtaavo.
        .lssgto..
        .soo..so.
        ''',
        '''
        ...lll...
        ..hhllmo.
        .hlmslmso
        .lscbvmso
        .sbeavsso
        kbbaasoo.
        .vgtao.s.
        ...o...so
        ''',
        '''
        ..lll....
        .hhlllo..
        hllmmloo.
        hlmsoabv.
        lmsovabe.
        msovabba.
        .osogtav.
        .so..o...
        ''',
        '''
        ...llh...
        ..hhllmo.
        .hlllllso
        .hllmlmso
        hlmslmsso
        .lssllsso
        ..osmsso.
        .so.os...
        ''',
    ),
    'villager_b': (
        '''
        ...llll...
        ..hhllmo..
        .hllmmso..
        .lolmssoo.
        ..cbebvc..
        ..vbaavv..
        ..cfffvc..
        ...f66c...
        ''',
        '''
        ...lll....
        ..hlllmo..
        .hllmmso..
        hllmssoo..
        .cbeavc...
        .baavfc...
        .vfffvc...
        ..f66c....
        ''',
        '''
        ..lll.....
        .hlllmo...
        .hllmmso..
        .lmmlssoo.
        ..cvabe...
        ..cfvaab..
        ..cvfffv..
        ...c66f...
        ''',
        '''
        ...llll...
        ..hhllmo..
        .hllllmso.
        .llmmsmso.
        ..cssooc..
        ..f66ovc..
        ...66vc...
        ''',
    ),
    'villager_c': (
        '''
        ...llll..
        ..hlllmo.
        .hllhmmso
        .lmbbkaso
        .lobeavno
        .lobaavv.
        ..aabav..
        ...vvv...
        ''',
        '''
        ...lll...
        ..hlllmo.
        .hllmlmso
        .lscbbmso
        .cbeavso.
        kbbaavo..
        .vtaav...
        ..vvv....
        ''',
        '''
        ..llll...
        .hllllmo.
        hlhllmso.
        lmmsoabv.
        lmsovabe.
        .sovabba.
        ..vvtaav.
        ...vvv...
        ''',
        '''
        ...lll...
        ..hhllmo.
        .hllllmso
        lllllmmso
        lllmmmso.
        .lmssso..
        ..ovaao..
        ''',
    ),
    'pedlar': (
        '''
        ....hlh....
        ...hllms...
        ...lmlmso..
        ..rggttsoo.
        .hllmmsssso
        hooobkvooo.
        ....beav...
        ...cbbaav..
        ....fffv...
        ''',
        '''
        ....hlh....
        ...hllms...
        ...llmmso..
        ..ggttmsoo.
        .hllmmsssso
        hooobkvooo.
        ...beav....
        ..kbaaav...
        ...fffv....
        ''',
        '''
        ...hlh.....
        ..hllms....
        ..lllmso...
        .rggttsoo..
        hllmmssssoo
        .ooocavoooo
        ....vabe...
        ...vabbav..
        ....vfff...
        ''',
        '''
        ....hlh....
        ...hllms...
        ...llmmso..
        ..rggtmsoo.
        .hllmmsssso
        hooosssoooo
        ....lmsc...
        ....cvc....
        ''',
    ),
    'hired_trader': (
        '''
        ....lm....
        ...hllmo..
        ..hmllmso.
        .hllcclso.
        .hmcbbaso.
        .lmsbeavo.
        ..oscavso.
        ...osso...
        ''',
        '''
        ....lm....
        ...hllmo..
        ..hllllso.
        .hllmllsso
        .lscbbmsso
        .lbeavsso.
        .kbbaaso..
        ..ovvso...
        ''',
        '''
        ...lm.....
        ..hlllmo..
        .hlmllmso.
        hllmmsoco.
        hlmsovabv.
        lmsovaabe.
        .sovabbav.
        ..osvvso..
        ''',
        '''
        ....lm....
        ...hllmo..
        ..hlllmsso
        .hllllmmso
        .hllmslmso
        .hllmsmso.
        ..lmsmso..
        ...osoo...
        ''',
    ),
    'ghoul': (
        '''
        ..hff....
        .hfkhl...
        .hfcfs...
        .lcbbeo..
        .lfaavs..
        .orrcso..
        ..rcvo...
        ''',
        '''
        ..hff....
        .hfkhl...
        hflfmls..
        hcfcvso..
        lbafso...
        .rrvo....
        ..vo.....
        ''',
        '''
        ..hff....
        .hffkl...
        .lflmfs..
        .olsfcfo.
        ..soavbl.
        ..ovcrro.
        ...ovr...
        ''',
        '''
        ..hff....
        .hfkhl...
        .hfllls..
        lhllmls..
        .llmsso..
        ..lso....
        ''',
    ),
}

HEAD_RAMPS = {
    'villager_a': dict(o=12, s=13, m=33, l=15, h=16),
    'villager_b': dict(o=40, s=3, m=41, l=4, h=42, f=6),
    'villager_c': dict(o=17, s=18, m=37, l=19, h=38, n=17),
    'pedlar': dict(o=17, s=28, m=47, l=29, h=30, f=6),
    'hired_trader': dict(o=8, s=44, m=9, l=45, h=10),
    'ghoul': dict(o=12, s=32, m=33, l=34, h=35, f=16, k=6, a=15, b=16,
                  c=12, r=1, v=13),
}

# Cloth, leather, and skin for exposed hands. The last four colors are the boot ramp.
CLOTH = {
    'player':        (8,  44,  9, 10, 11, 17, 18, 19, 38),
    'villager_a':    (1,   2, 31, 24, 25, 17, 18, 37, 19),
    'villager_b':    (12, 13, 33, 14, 15, 17, 18, 19, 38),
    'villager_c':    (8,  44,  9, 45, 10, 17, 36, 18, 37),
    'pedlar':        (17, 23, 24, 25, 46, 17, 36, 19, 38),
    'hired_trader':  (8,  44,  9, 10, 11, 17, 36, 19, 38),
    'ghoul':         (12, 32, 33, 34, 35, 12, 13, 14, 35),
}

FRONTS = {
    'player': '''
        .ommms..
        shhgrmso
        lhbgvmmso
        .sWgmllso
        .smlWlmso
        .smXWWXs.
        .shmmvba.
        .lmmsvca.
        .lmssvv..
        .sss..s..
        ''',
    'villager_a': '''
        ..orrs..
        .lmhglso
        .lhfffso
        .sgf66so
        .smf73so
        .lmf76so
        slmf766so
        slmf666so
        .sm66wso.
        ..ossoo..
        ''',
    'villager_b': '''
        ..ommso.
        .lhbhlso
        .hlmlmso
        .llmmsso
        .llahms.
        .oXWWXX.
        .almlms.
        .aalsso.
        ..osso..
        ''',
    'villager_c': '''
        ..oowvs.
        .bbfWkh.
        .fWWddso
        .Wdhmlso
        .ollmms.
        .XWWXWs.
        .hlmmso.
        .hlms.o.
        .oss....
        ''',
    'pedlar': '''
        ..rgg..
        .hlWXso
        .lfXlso
        .mhWWso
        .XfWXXo
        .hllmso
        .hlslso
        .ls..so
        ''',
    'hired_trader': '''
        ..olls..
        .lWWlXso
        .lWmlXso
        .sshhbo.
        .ssmlso.
        .sXaXXo.
        .llmlW..
        .llmsW..
        .lsmso..
        ''',
    'ghoul': '''
        ..lhso..
        .lhflvo.
        lhfmmso.
        .lfchmo.
        .lhlcso.
        .smrrrr.
        .rfrsro.
        .rrs..o.
        ''',
}

BACKS = {
    'player': '''
        .ohhlms.
        shhllmso
        lhmlmlso
        llmsllso
        lmmslmso
        lmmslso.
        lsmslso.
        ss.sso..
        ''',
    'villager_a': '''
        ..oms..
        .hlmms.
        .llmlso
        .lmmmso
        .XfffXo
        .lwflso
        slmlmso
        shlsmso
        .lmslso
        .soo.so
        ''',
    'villager_b': '''
        ..oms..
        .hlmms.
        .lllms.
        .llmsso
        .llllso
        .WXWXWo
        .hlmmso
        .lmmsso
        .ossoo.
        ''',
    'villager_c': '''
        ..ovms.
        .ffWms.
        .llWlso
        .llWmso
        .lmWlso
        .XWWXWo
        .hlmmso
        .lmms.o
        .osso..
        ''',
    'pedlar': '''
        ..omm..
        .hlmms.
        .llmlso
        .llmsso
        .XWWXWo
        .hlmmso
        .lmmsso
        .ossoo.
        ''',
    'hired_trader': '''
        ..oml..
        .hlmms.
        .llmlso
        .llmsso
        .XWWXXo
        .hlmmso
        .lmmsso
        .ossoo.
        ''',
    'ghoul': '''
        ..hfls..
        .lflhlso
        lhclmlso
        .llclms.
        .lcllso.
        .rlmrr..
        .rrs.ro.
        ''',
}

PROFILES = {
    'player': ('lhmllso hggmlso .sWmlso .llWmso .hlWmso .XXWXXo .lbamlso .lcamlso .lsmmso .oss.so',
               'slhllms shlggms slmlXmo smllWso .smlWso .XWXWXo .smlbao .sllcao ..ossoo'),
    'villager_a': ('lhmso .sffso .sf6so .sf7so .lm6so .hl66o .hll6o .lml6o .lmmso .ossoo',
                   'shlmso shlfvo .slf6o .smf7o .sml6o .slm66o .slmm6o .ssml6o .oslsso'),
    'villager_b': ('hlmms ohlmso .hlmso .lmms .hlmso .XWWXo .ahmso .alms .osso',
                   'shlmso shlmso sllmso .slms .slmso .XWWXo .smlao .slmao .osso'),
    'villager_c': ('fhlmso fWWmso .llWso .hlWso .llWso .XWWXo .hlmso .lmso .osso',
                   'slmhff slmWWf smWlso .sWlso .sWmso .XWWXo .smlso .slmo .osso'),
    'pedlar': ('hlWXso flWmso .llWso .mmWso .XfWXo .hlmso .lmsso .oso',
               'shmWXo .slWff .slWlo .smWlo .XXWfX .smlso .slmso .osso'),
    'hired_trader': ('hlWXso hlWmso .llWso .mmWso .XXaXo .hlmWo .lmsWo .osso',
                     'shmWXo .slWmo .slWlo .smWlo .XXaXX .smlWo .slmWo .osso'),
    'ghoul': ('hflms lflcso .lhlso .lcms .llmso .rlmro .rrsro',
              'shflso lflmso .slhlo .slclo .smlro .srrro .srrso'),
}

PACK_REAR = {
    'player': '''
        ..JJJKK...
        .KLLKKKJ..
        KMLLJKJH..
        .JJJJJHH..
        .abbbbXV..
        XbWXbXXVb.
        XbbXXbaVba
        XbcaaavVXa
        XbbbaaXVV.
        .XXXWWX...
        ..VVVV....
        ''',
    'pedlar': '''
        .VaaabV..
        VbcbaXV..
        VXXXWXVo.
        VabbbXV..
        VaffbXVo.
        VWXWWXVo.
        VabbaXVo.
        VbabXXVo.
        VXWXXXV..
        .V...V...
        ''',
    'hired_trader': '''
        .VfffV..
        .V6fbVo.
        .VXWXVo.
        .VfffVo.
        .VbaXVo.
        .VaXXVo.
        .VWXWVo.
        .V...V..
        ''',
    'villager_c': '''
        .....ff.
        ....ff6o
        ..6ff6bo
        .ffffbao
        fff6bao.
        ff6baao.
        .6baao..
        ..ooo...
        ''',
}

PACK_SIDE = {
    'player': '''
        .JJJKK.
        KLLKJHo
        MLKJJHo
        .JJJHXX
        .abbbXX
        XbWXbXV
        XbbbaXV
        XbcaXXV
        XbaXXVV
        .XXXV..
        ''',
    'pedlar': '''
        ..V...
        .aVbb.
        abVcbV
        aWVXXV
        abVbaV
        ffVXXV
        fbVbaV
        XXVXXV
        .VV.V.
        ''',
    'hired_trader': '''
        ....V.
        .fffV.
        fff6Vo
        XWWXVo
        ffaXVo
        faXXVo
        XWXWVo
        .V..V.
        ''',
    'villager_c': '''
        ...ff.
        .fff6o
        fff6bo
        ff6bao
        ffbaao
        .bao..
        ''',
}

# Screen-space step arcs keep the planted foot low through the passing pose.
GAIT = (0, 1, 0, -1, 0, 1, 0, -1)
BOOT_RISE = ((0, 1), (0, 1), (0, 2), (0, 1),
             (1, 0), (1, 0), (2, 0), (1, 0))
PROFILE_STRIDE = ((2, -2), (1, -2), (0, -1), (-1, 1),
                  (-2, 2), (-2, 1), (-1, 0), (1, -1))
ARM_SWING = (-1, -1, 0, 1, 1, 1, 0, -1)
STAFF_TOE = (23, 23, 23, 23, 22, 21, 21, 22)


def boot(im, x, y, far, face, colors, ghoul):
    if ghoul:
        pattern = 'zy. zyy zzB' if face in (0, 3) else 'zy. zyy Bzz'
    elif face == 1:
        pattern = 'zy. zy. BzB XXy'
    elif face == 2:
        pattern = '.yz .yz BzB yXX'
    else:
        pattern = '.yz .yz Byz XXy'
    if far:
        colors = dict(colors, B=colors['z'], y=colors['V'])
    stamp(im, x, y - len(pattern.split()) + 1, pattern, colors)


def shin(im, hip, x, y, face, colors, far=False):
    ankle = (x + (1 if face in (0, 2, 3) else 0), y - 2)
    stroke(im, [hip, (ankle[0], ankle[1] + 1)], colors['V' if far else 's'], 2)
    if not far:
        stroke(im, [(hip[0] - 1, hip[1]), ankle], colors['m'])


def pack(im, name, face, y, phase, colors):
    if name not in PACK_SIDE:
        return
    lag = GAIT[(phase - 1) % 8]
    if name == 'player':
        y -= GAIT[phase]
    if face == 0:
        if name == 'villager_c':
            stamp(im, 10, y + 4, PACK_SIDE[name], colors)
        elif name == 'pedlar':
            stamp(im, 3, y + 5, 'V....V....V oo...V....V ab...V...VV bX...V...aV .V...V...XV', colors)
        elif name == 'player':
            stamp(im, 3, y + 6 + lag, 'a........K Va......KJ V.......aX .......XbX .......VV.', colors)
        else:
            stamp(im, 4, y + 5, 'V.......V V.......V V.......V V.......V', colors)
    elif face == 3:
        stamp(im, 4 if name != 'villager_c' else 6, y + 7 + lag, PACK_REAR[name], colors)
        if name == 'player':
            stamp(im, 12, y + 13 + lag, POT, IRON)
    else:
        x = 11 if face == 1 else (1 if name == 'pedlar' else 2)
        if face == 2:
            # The bedroll's spiral is on the merchant's left end.
            pattern = 'KKJJJ.. HJKKLL. oHJJMLK XXHJJJ. XXbbba. VXbWXbX VXabbbX VXXacbX .VVXXab ..VXXX.' if name == 'player' else PACK_SIDE[name]
        else:
            pattern = PACK_SIDE[name]
        stamp(im, x, y + (4 if name in ('pedlar', 'villager_c') else 7) + lag, pattern, colors)
        if name == 'player' and face == 2:
            stamp(im, 2, y + 13 + lag, POT, IRON)


def arm(im, name, x, y, side, far, colors):
    if name == 'ghoul':
        form = 'ml .ls .lh ..h. ..hf .fs' if side == 1 else 'lm sl hl. h.. fh. .sf'
        stamp(im, x, y, form, colors)
    elif name == 'villager_c':
        form = 'f6 hb ab bv' if side == 1 else '6f bh ba vb'
        stamp(im, x, y, form, colors)
    elif far:
        stamp(im, x, y, 'om ss sv ca', colors)
    else:
        form = 'hl lm so ab vb' if side == 1 else 'lh ml os ba bv'
        stamp(im, x, y, form, colors)


def staff(im, name, face, y, phase, colors):
    x = (2, 3, 14, 15)[face]
    toe = STAFF_TOE[phase]
    tilt = (0, 0, 0, 0, 1, 1, 1, 0)[phase] * (-1 if face == 2 else 1)
    top = y + (11 if name == 'hired_trader' else 13)
    stroke(im, [(x + tilt, top), (x, toe)], 17, 2)
    stroke(im, [(x + tilt, top), (x, toe - 1)], 20 if name == 'hired_trader' else 19)
    stamp(im, x, y + 15, 'ab bv', colors)


def person(name, face, phase):
    im = cel((18, 24), (4, 21, 15, 23))
    colors = FACE | dict(zip('osmlhVzyB', CLOTH[name]))
    colors.update(W=19, X=36, a=20, b=21, c=17, d=45, f=7,
                  r=23, g=24, w=6)
    if name == 'player':
        colors.update(J=32, K=14, L=35, M=16)
    if name == 'ghoul':
        colors.update(a=15, b=16, r=1, f=16)
    base_y = (3 if name == 'ghoul' else 1) + GAIT[phase]
    sway = ARM_SWING[phase]
    rise = BOOT_RISE[phase]
    turn = -1 if face == 1 else 1
    hip_y = base_y + (14 if name == 'ghoul' else 15)
    if face in (1, 2):
        near, far = PROFILE_STRIDE[phase]
        if face == 2:
            near, far = -far, -near
        far_x = 7 + far * turn
        shin(im, (8, hip_y), far_x, 23 - rise[1], face, colors, far=True)
        boot(im, far_x, 23 - rise[1], True, face, colors, name == 'ghoul')
        arm(im, name, 7 + turn * (sway + 1), base_y + 10, 1, True, colors)
    else:
        for side in (0, 1):
            x = (5, 10)[side]
            sole = 23 - rise[side ^ (face == 3)]
            shin(im, (x + 1, hip_y), x, sole, face, colors)
            boot(im, x, sole, False, face, colors, name == 'ghoul')
        arm(im, name, 3, base_y + 11 - sway, -1, True, colors)
    if face != 3:
        pack(im, name, face, base_y, phase, colors)
    head_x = (4, 3, 5, 4)[face] + ((1 if face in (0, 1) else 0) if name.startswith('villager_') else 0)
    if name == 'ghoul':
        head_x += (1, -1, 2, 0)[face]
    if name == 'pedlar':
        head_x -= 1
    core_y = base_y + (6 if name == 'ghoul' else 8)
    if name == 'player':
        lag = ARM_SWING[(phase - 1) % 8]
        hem_x = (5, 9, 4, 5)[face] + lag
        stamp(im, hem_x, core_y + 7, 'lms. mmso .sso', colors)
    if face in (0, 3):
        stamp(im, 5, core_y, (FRONTS if face == 0 else BACKS)[name], colors)
    else:
        near_x = 8 + near * turn
        shin(im, (9, hip_y), near_x, 23 - rise[0], face, colors)
        stamp(im, 5 + (face == 2), core_y, PROFILES[name][face - 1], colors)
        boot(im, near_x, 23 - rise[0], False, face, colors, name == 'ghoul')
    if face == 3:
        pack(im, name, face, base_y, phase, colors)
    if name == 'pedlar':
        lag = ARM_SWING[(phase - 1) % 8]
        pot_x = (2, 13, 2, 3)[face]
        stamp(im, pot_x, base_y + 13 + lag, '.V. 5r5 54o 4oo .o.', colors)
        if face in (1, 2, 3):
            stamp(im, pot_x + (2 if face != 1 else -2), base_y + 16 - lag,
                  '.X. gtt vrX .X.', colors)
    if face in (1, 2):
        x = (6 if face == 1 else 9) - turn * sway
        if name == 'player':
            stamp(im, (2 if face == 1 else 11), base_y + 11,
                  ('..shh ..lhm .hlso lms.. bao.. bv...' if sway < 1 else
                   '...hm ..shm .hls. lms.. bao.. bv...') if face == 1 else
                  ('hhs... mhl... oslh.. ..sml. ...oab ....vb' if sway > -1 else
                   '.hhs.. .lhl.. ..slh. ..sml. ...oab ....vb'), colors)
        else:
            arm(im, name, x, base_y + (10 if name == 'ghoul' else 11), turn, False, colors)
    else:
        arm(im, name, 12 if name != 'ghoul' else 13,
            base_y + 11 + sway, 1, False, colors)
        if name == 'player' and face == 0:
            # The visible right fist lines up with the separate held torch.
            stamp(im, 1, base_y + 11, '..hl .hlm .lmo lms. bao. bv..', colors)
        if name == 'player' and face == 3:
            stamp(im, 13, base_y + 11, 'hl... mhl.. oslm. ..sba ...bv', colors)
        if name == 'ghoul':
            arm(im, name, 2, base_y + 10 - sway, -1, False, colors)
    head_colors = FACE | HEAD_RAMPS.get(name, {})
    if name == 'villager_c':
        head_colors['n'] = 17
    stamp(im, head_x, base_y, HEADS[name][face], head_colors)
    if name in ('villager_b', 'hired_trader'):
        staff(im, name, face, base_y, phase, colors)
    return im


def smuggler():
    im = cel((18, 24), (3, 21, 16, 23))
    stamp(im, 0, 5, '''
        ......222.........
        .....233210.......
        ....23322210......
        ...23321E210......
        ...2320cJ210......
        ...321JJI210......
        ..2331srrr110.....
        ..232rppp110......
        .23321r11l10......
        .233l221ll110.....
        .2323l1ls2110.....
        .232lsaba2210.....
        .231labVY10WWI...
        .221labY10WbWaH..
        .221Y3Y10IabWaH..
        ..1122110IabVXI..
        .ll1000000XIHO...
        ..OOO..OOO.......
        ''', dict(s=2, r=31, p=23, l=40))
    return im


def torch():
    flames = (
        '''
        ....P....
        ...PP....
        ...QP....
        ..QQQP...
        ..R7QQ...
        .QR7RQ...
        .QR77RP..
        ..R7RQ...
        ...RJ....
        ''',
        '''
        .....P...
        .....QP..
        ....QQ...
        ...RQ....
        ...7RQP..
        .QR77RP..
        .QR7RQP..
        ..Q7RQ...
        ...RJ....
        ''',
        '''
        ...P.....
        ..PQ.....
        ..QQP....
        ..RQP.P..
        .R7QQQQ..
        .Q77RQP..
        ..R7RQ...
        ..QRQ....
        ...RJ....
        ''',
    )
    strip = Image.new('RGBA', (27, 18))
    colors = dict(P=24, Q=25, R=27, J=26)
    for i, flame in enumerate(flames):
        im = cel((9, 18), None)
        stamp(im, 0, 0, flame, colors)
        stamp(im, 3, 9, 'IFH VcI WIH VcI .JI .IH .IH .IH .HG')
        strip.paste(im, (i * 9, 0))
    return strip
# Each animal has a hand-pixelled torso and head per bearing. Feet are separate cels so
# the contact pair can stay at ground level while the two swing feet clear the ground.
CANID_BODY = (
    '...omls... ..ohllms.. .ohhllmso. .hllhlmso. .llmmlmso. .smmlmmso. ..smmso...',
    '....omllso... .ollhhlmlms.. olhlhllllmso. lhhlhmlmmmso. lmhlmlmmmsso. .smllmmssso.. ..osssso.....',
    '...ohlmmo... ..ohhlllmlo. .ohhlhllmlso .hlhlmlllms. .slmmmlmms.. .ossmslms... ..ossso.....',
    '..omllo... .ohhlmso.. .hlhlmlso. .hllmllso. .sllmmmso. .smlmmsso. ..ossso...',
)
WOLF_HEAD = (
    '''
    .oh...lo.
    .ols.lso.
    olhlhlms.
    lhlhlhms.
    lhElEhmso
    .hhhhmso.
    .hcchso..
    ..coo....
    ''',
    '''
    ....oh....
    ...hlmh...
    ...hlmso..
    ..hlhllms.
    .hlmElmlso
    ohhhhlmso.
    oohhhmso..
    ..ooc....
    ''',
    '''
    .....ho...
    ....hlmo..
    ....llmso.
    ...olhlmso
    ..olhlElso
    ..oohhhmho
    ...ohhhhco
    ....occo..
    ''',
    '''
    .oh...lo.
    .hls.lms.
    .lllhllso
    ohlhllmso
    .lhlmlsso
    .oslmso..
    ''',
)
HOUND_HEAD = (
    '''
    ol.....so
    .ls...lso
    .lmo.osso
    olmlmlmso
    lEmmmEmso
    .smhhmso.
    .scchso..
    ..coc....
    ''',
    '''
    .....l....
    ....lmo...
    ....lsos..
    ...lmllso.
    ..lmElmlso
    .smhmlms..
    omhhlmso..
    coocco....
    ''',
    '''
    ....l.....
    ....lm...s
    ...olms.sl
    ..olmsmlso
    ..olmmlEo.
    ...osmlmhs
    ....oshmho
    .....occco
    ''',
    '''
    ol.....so
    ols...lso
    .lmo.lsso
    .lmlllmso
    ohhlmlmso
    .oslmsso.
    ''',
)

TROT_SWING = ((1, -1), (0, -2), (-1, 0), (-1, 1), (-2, 0), (0, -1))
TROT_LIFT = ((0, 1), (0, 2), (0, 1), (1, 0), (2, 0), (1, 0))
HEAD_BOB = (0, 0, -1, 0, 0, -1)
HIND_BOB = (0, -1, 0, 0, -1, 0)


def animal_leg(im, x, y, shift, lift, colors, far, hind, face):
    if face in (0, 3):
        pattern = 'lm .m .sh' if not far else 'ms .s .so'
    elif hind:
        pattern = 'lm. .sm .sh' if not far else 'ms. .os .so'
    else:
        pattern = 'lm .m sh' if not far else 'ms .s so'
    stroke(im, [(x, y - 4), (x + shift, y - 2 - lift)], colors['s' if far else 'm'])
    stamp(im, x + shift, y - 2 - lift, pattern, colors)


def canid(name, face, phase):
    hound = name == 'night_hound'
    colors = (dict(o=0, s=40, m=1, l=2, h=31, E=27, c=0) if hound else
              dict(o=40, s=3, m=4, l=42, h=43, E=0, c=40))
    im = cel((21, 15), (3, 12, 18, 14))
    lift = TROT_LIFT[phase]
    shift = TROT_SWING[phase]
    bob = HIND_BOB[phase]
    tail = (0, 0, 1, 1, 0, -1)[phase]
    if face in (1, 2):
        left = face == 1
        front, back = ((6, 14) if left else (13, 5))
        for x, group, hind in ((front, 1, False), (back, 0, True)):
            animal_leg(im, x + 1, 13, shift[group] * (-1 if left else 1),
                       lift[group], colors, True, hind, face)
        if left:
            stamp(im, 14, 3 + bob + tail,
                  '....h. ...ll. ..lls. .lms.. mms...' if not hound else
                  '....l. ...ll. ..lms. .lms.. mso...', colors)
        else:
            stamp(im, 0, 3 + bob + tail, 'h.... ll... slm.. .sml. ..smm', colors)
        stamp(im, 4 if left else 3, 4 + bob, CANID_BODY[face], colors)
        if hound:
            stamp(im, 10 if left else 7, 3 + bob, 'm.... lm.m. mmlmo', colors)
        head_x, head_y = (0 if left else 11), 2 + HEAD_BOB[phase]
        stamp(im, head_x, head_y,
              (HOUND_HEAD if hound else WOLF_HEAD)[face], colors)
        if phase in (1, 4):
            stamp(im, head_x + (5 if left else 3), head_y + 1,
                  'l' if hound else 'h', colors)
        for x, group, hind in ((back, 1, True), (front, 0, False)):
            animal_leg(im, x, 14, shift[group] * (-1 if left else 1),
                       lift[group], colors, False, hind, face)
    else:
        tail_x = (11, 12, 12, 11, 10, 10)[phase] if face == 3 else 13 + tail
        stamp(im, tail_x, 2 if face == 0 else 6, '.h. lls lms sms .o.', colors)
        for x, group in ((5, 0), (13, 1)):
            animal_leg(im, x, 12, 0, lift[group ^ (face == 0)], colors, True, True, face)
        stamp(im, 5, 4 + bob, CANID_BODY[face], colors)
        for x, group in ((7, 0), (11, 1)):
            animal_leg(im, x, 14, 0, lift[group], colors, False, False, face)
        stamp(im, 6, (3 if face == 0 else 1) + HEAD_BOB[phase],
              (HOUND_HEAD if hound else WOLF_HEAD)[face], colors)
    return im


MOSS = dict(o=12, s=32, m=33, l=34, h=35, f=16, e=0, a=27, c=10, v=11)
BOG_SHELL = (
    '''
    .....h..........
    ....hfl.h.......
    ...hhlmmhl......
    ..hflhlmlfls....
    .hhlfllmlflls...
    .hlflmhlmslmso..
    hflhlmlfllslmso.
    hlmmhlhllmmsmso.
    lmsmlmmmlmmssoo.
    .omslmmsmmmsso..
    ..osssmsssoo....
    ''',
    '''
    .......h........
    ....h.hhll.h....
    ....hflhlmhlm...
    ...hfllmlflms...
    ..hlllhlfllmsso.
    .hflmhlfmlmmsso.
    hflhlmllsmmhmsso
    hlmmmlmmlslmmsso
    lmslmmmlmmlmsso.
    .smllmsllsmso...
    ..ossssssso.....
    ''',
    '''
    ......h.........
    ....hhfl.h......
    ...hhllmhlm.....
    ..hflmlhlfls....
    .hlhlhllmlfls...
    hflmlflmlsmlmso.
    hllmhllhllmsmso.
    lmmlmmhlmmmlmms.
    .smmlmmmlsmlmso.
    ..osssmsmmmsso..
    ....oosssssso...
    ''',
    '''
    ......h.........
    ....hhfll.h.....
    ...hflhlmhlm....
    ..hllhlmlflms...
    .hflmlflmlmms...
    hllmhlhlmmlmsso.
    hlmmlmlhlmslmso.
    lmmlmmhlmmmlmso.
    .smllmmlmmmsso..
    ..osssmssssoo...
    ....oooooo......
    ''',
)
BOG_FACE = (
    '..hl...o...ls.. .haesllm.leaos. aheslhllsseeas. .hhhlllllmmls.. .lmlmmmmlmmsso. .lmsoooooossso. ..sllmmmmmlsso. ...ossssssso...',
    '.....hlmm.. ...hhllmso. ..haellmmso .haehlmsmso .hhlmmmsso. .hmmsoooo.. ..sllmmms.. ...osssso..',
    '..hllmlo... .hflhlmlo.. .hllmlhae.. .llllmlhaes .smlmmmmsso ..oossmsso. ..oosllmso. ...osssso..',
    '..hllmlo.. .hllhlmlo. lmlmlmmso. .lmsmmsoo. ..osmsso..',
)


def lurker(face, phase):
    im = cel((24, 21), (3, 18, 21, 20))
    height = (0, 1, 0, -1, 0, 0)[phase]
    lift = TROT_LIFT[phase]
    shift = TROT_SWING[phase]
    if face in (0, 3):
        feet = ((5, 16, 0, True), (15, 16, 1, True),
                (3, 20, 1, False), (16, 20, 0, False))
    else:
        feet = ((5, 17, 1, True), (14, 17, 0, True),
                (5, 20, 0, False), (15, 20, 1, False))
    for x, y, group, far in feet:
        if far:
            stamp(im, x + shift[group], y - 4 - lift[group], 'mll. smlo smmo .slm .os.', MOSS)
    stamp(im, 4, 1 + height, BOG_SHELL[face], MOSS)
    stamp(im, (4, 2, 11, 7)[face], (8, 8, 8, 4)[face] + height, BOG_FACE[face], MOSS)
    for x, y, group, far in feet:
        if not far:
            strike = shift[group]
            stroke(im, [(x + 2, y - 7 + height), (x + strike + 1, y - 4)], MOSS['m'], 2)
            stamp(im, x + strike, y - 4 - lift[group],
                  'hlmo hlls .lms .smmo .looo' if x < 10 else
                  '.hlmo .lmlso .mlso .smmo .oslo', MOSS)
    # Slime stretches for two cels, breaks, and reforms under the opposite cheek.
    drip_x = (8, 5, 17, 9)[face]
    drips = ('c v', 'c v c', 'c . . v', 'c', 'c v', 'c v c')
    stamp(im, drip_x, 14 + height if face != 3 else 12 + height, drips[phase], MOSS)
    return im


CARAPACE = dict(o=17, s=18, m=37, l=38, h=46, f=22, a=24, e=0, b=26)
SCORPION_BODY = (
    '..lhhl.. .lhffls. shlhlhls lhhlhlms .lhlabmo .smmmsso',
    '..lhhlll.... .lhflhhlls.. ohhhlhlhlms. .lsmlslmlmso ..sssssssso.',
    '...llhhl.... ..lhhlhfls.. .lhlhlhlhmo. slmlslmlmso. .ossssssss..',
    '..lhhl.. .lhfhlso lhhlhlms .llhllms .smlmso. ..osso..',
)
# The side-mounted tail pivots over the back, with light stripes on each joint.
TAIL_ARCH = (
    [(10, 8), (12, 6), (12, 4), (11, 2), (9, 1), (7, 2), (7, 3)],
    [(12, 8), (14, 7), (15, 5), (14, 3), (12, 2), (10, 2), (9, 3)],
    [(6, 8), (4, 7), (3, 5), (4, 3), (6, 2), (8, 2), (9, 3)],
    [(8, 9), (9, 7), (10, 5), (10, 3), (9, 1), (7, 1), (6, 2)],
)


def scorpion(face, phase):
    im = cel((18, 15), (3, 12, 16, 14))
    sway = (0, 0, 1, 1, 0, -1)[phase]
    if face in (0, 3):
        endpoints = [(3, 9), (2, 11), (4, 13), (6, 14),
                     (14, 9), (16, 11), (14, 13), (12, 14)]
    else:
        endpoints = [(3, 9), (5, 10), (8, 10), (12, 10),
                     (4, 12), (7, 14), (10, 14), (13, 13)]
        if face == 2:
            endpoints = [(17 - x, y) for x, y in endpoints]
    for index, (x, y) in enumerate(endpoints):
        group = (index + index // 4) % 2
        shift = TROT_SWING[phase][group]
        lift = TROT_LIFT[phase][group]
        root = (6 if x < 9 else 11, 9 if index < 4 else 10)
        end = (x + shift, y - (1 if lift else 0))
        bend = ((root[0] + x) // 2, max(7, end[1] - 1))
        stroke(im, [root, bend, end], 36)
        if index % 2 == 0:
            stroke(im, [((root[0] + bend[0]) // 2, (root[1] + bend[1]) // 2), bend], 38)
    stamp(im, (5, 4, 2, 5)[face], 6 if face != 3 else 7, SCORPION_BODY[face], CARAPACE)
    tail = [(x + (sway if i > 1 else 0), y) for i, (x, y) in enumerate(TAIL_ARCH[face])]
    stroke(im, tail, 17, 3)
    stroke(im, tail, 38, 2)
    for x, y in tail[1:-1]:
        stamp(im, x - 1, y, 'hs', CARAPACE)
    stamp(im, tail[-1][0], tail[-1][1], 'a o', CARAPACE)
    pincers = (
        (1, 8, 'lf.l hhlh .lbs ..ss', 12, 8, '.l.fl .hlhh .sbl. .ss..'),
        (0, 7, '.l.. .hf. hhlm .bll ..so', 1, 10, '.f.h hhlm .bll ..so'),
        (13, 7, '..l. .fh. mlhh llb. os..', 13, 10, 'h.f. mlhh llb. os..'),
        (2, 5, 'l.l. lhl. .bls ..ss', 12, 5, '.l.l .lhl slb. ss..'),
    )
    xa, ya, a, xb, yb, b = pincers[face]
    opening = (0, 1, 1, 0, 0, 0)[phase]
    if face in (0, 3):
        stroke(im, [(7, 9), (5, ya + 2 - opening), (xa + 2, ya + 3 - opening)], 37)
        stroke(im, [(11, 9), (12, yb + 2 + opening), (xb + 2, yb + 2 + opening)], 37)
    stamp(im, xa, ya - opening, a, CARAPACE)
    stamp(im, xb, yb + opening - 1, b, CARAPACE)
    return im


def save_walk(name, size, columns, draw):
    w, h = size
    sheet = Image.new('RGBA', (columns * w, 4 * h))
    for face in range(4):
        for phase in range(columns):
            sheet.paste(draw(face, phase), (w * phase, h * face))
    sheet.save(HD / 'sprites' / f'{name}_walk.png')
    sheet.crop((0, 0, w, h)).save(HD / 'sprites' / f'{name}.png')


def main():
    for name in HEADS:
        save_walk(name, (18, 24), 8, lambda face, phase: person(name, face, phase))
    for name in ('wolf', 'night_hound'):
        save_walk(name, (21, 15), 6, lambda face, phase: canid(name, face, phase))
    save_walk('bog_lurker', (24, 21), 6, lurker)
    save_walk('sand_scorpion', (18, 15), 6, scorpion)
    smuggler().save(HD / 'sprites' / 'smuggler.png')
    torch().save(HD / 'sprites' / 'torch_held.png')


if __name__ == '__main__':
    main()
