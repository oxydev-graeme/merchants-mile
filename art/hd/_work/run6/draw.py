"""Draw the run 6 strips at native resolution with hand-placed pixel clusters."""

from pathlib import Path

from PIL import Image, ImageDraw


HD = Path(__file__).resolve().parents[2]
PALETTE = list(Image.open(HD / "palette.png").convert("RGBA").getdata())
TILE = 24

GROUNDS = {
    "shells": ("sand",),
    "driftwood": ("sand",),
    "seaweed": ("sand",),
    "bones": ("desert_sand",),
    "desert_scrub": ("desert_sand",),
    "cracked_earth": ("desert_sand",),
    "swamp_puddle": ("swamp",),
    "reed_stubs": ("swamp",),
    "rotting_log": ("swamp", "forest_floor"),
    "lily_pads": ("water", "bog_water"),
    "bog_bubbles": ("bog_water",),
    "water_weed": ("water",),
    "rock_crack": ("mountain",),
}


def stamp(image, x, y, rows, ink):
    """Place one cluster. Dots leave the underlying pixels intact."""
    for dy, row in enumerate(rows):
        for dx, mark in enumerate(row):
            if mark != ".":
                image.putpixel((x + dx, y + dy), ink[mark])


def clusters(ink, *designs):
    colors = {mark: PALETTE[index] for mark, index in ink.items()}
    frames = []
    for design in designs:
        frame = Image.new("RGBA", (TILE, TILE))
        for x, y, *rows in design:
            stamp(frame, x, y, rows, colors)
        frames.append(frame)
    return frames


def decals():
    yield "shells", clusters(
        dict(l=7, m=22, d=21, s=39, p=30, f=29, r=46),
        [(5, 8, ".ll.", "lmlr", "drrs", ".ds."),
         (11, 11, "..ll", ".lmd", "sdr."), (15, 8, "pf", ".d")],
        [(11, 5, ".ll.", "lmll", "lrmd", ".sf."),
         (7, 9, ".l.", "lrl", ".s."), (16, 10, ".p", "pf", ".d")],
        [(4, 13, "..ll", ".lmd", "lrs.", "ds.."),
         (9, 15, ".ll", "lmr", ".s."),
         (13, 12, "ll.", "lmd", ".dd"), (14, 18, "pf")],
        [(13, 12, ".ll..", "lmlr.", "drmls", "..df."),
         (11, 17, "ll.", "lmd", ".s."), (18, 16, "pf", ".d")],
    )
    yield "driftwood", clusters(
        dict(l=7, m=30, w=22, s=21, d=39, b=29, f=47),
        [(5, 12, "........m..", ".l....mmw..", ".lmmmwwwmd.",
          "mwwwmmmbddd", ".dbdddb..d.")],
        [(12, 4, "..l...", ".lwm..", ".wmb..", "..md..", "..md..",
          ".wmd..", ".mbdm.", "md..md", "d....d")],
        [(4, 7, "..mmm.....", ".mwddm....", "mm..dw....", ".mb.mm....",
          "..dmwd....", "....dmwm..", "......mdmd", ".......d..")],
        [(8, 15, "....l.......", "...lwm......", "..mwmm..mm..",
          ".mwmwwmmwwmd", "lwwdbmmdbdd.", ".dd..dd.....")],
    )
    yield "seaweed", clusters(
        dict(d=28, m=33, f=14, l=34, a=15, s=47),
        [(6, 6, "a........", ".l.......", ".fl..l...", "..mmf....",
          "...mml...", "..fmd.ml.", ".lms.mmdf", "......s..")],
        [(10, 12, "........l", "......fl.", "f...lmf..", ".flmds...",
          "...mm....", ".lfm.m...", "fm....lf.")],
        [(4, 15, ".......f..", ".l...lmf..", "..lmmms.fl",
          "fmds.mmmf.", "....mfs...", ".....l....")],
        [(14, 6, "..l...", ".f....", ".mf...", "..ml..", ".mms..",
          "fmm.fl", "s.mm..", "fmls..", "l.....")],
    )
    yield "bones", clusters(
        dict(l=7, m=22, f=30, w=21, d=39, s=38, b=29),
        # Two ribs, skull, broken jaw, and a curled horn.
        [(5, 8, "...ll...ll.", "..lmf..lmd.", ".lmd..lmd..",
          ".mfd..mfs..", ".mfd..mfd..", "..mfd..mfd.", "...ds...d..")],
        [(13, 6, "..lll..", ".llllm.", "lllfmm.", "lmbfbd.",
          ".mfdfd.", "..mld..", "..fdf..")],
        [(4, 13, "lm.........", "lmf........", ".mfd...lml.",
          "..lmllmlmld", "...mmfmfds.", "....dddd...")],
        [(12, 13, ".....mlll.", "...mlllmmd", "..mllmffd.", ".mllmdd..d",
          ".mlmd.....", "lmfs......", ".d........")],
    )
    yield "desert_scrub", clusters(
        dict(l=35, a=30, g=15, f=34, m=28, d=38, s=39, b=29, w=22),
        [(6, 11, ".....a......", "a....l...l..", ".a...g..g...",
          "..l..f.g..al", "...g.fg..g..", "...dgmgfm...",
          ".sbdmdmbds..", "...s..s.....")],
        [(14, 5, "....a..", ".w..l..", "..a.l.w", "..g.fg.",
          "agfgmb.", "..dmds.")],
        [(4, 15, "...l......a..", ".a..l.....l..", "alg.g.w..g..w",
          "..dgfg.lfg.a.", "...bmfbgmdg..", ".sbdmsdmds...",
          "....s.s......")],
        [(11, 10, "......l...", "...a..g..a", ".l..a.f.g.",
          "..fg.bfg..", "g..fggm.a.", ".gfdmmdg..", "..sds.bds.")],
    )
    yield "cracked_earth", clusters(
        dict(d=38, m=39, h=22),
        [(5, 6, "...m..h...m..", "....d..h.d...", ".....dmmmd...",
          "....dh...hmm.", "...md.....h.d", "..d.h......d.",
          "md...h....d..", "..mmddmmmd...", "......h.d....", "........m....")],
        [(12, 8, "..m.....", ".d.h..m.", ".d....d.", "..dmmmd.",
          "..dh...m", ".d.h....", ".mmdm...", "...h.d..", "......m.")],
        [(3, 14, "...m......m.....", "....d.h..d...m..",
          ".mmdmmmmm...d...", "d..h.....mddd...", "....h...d...hmm.",
          ".....mmd.h.....d", "....m..h........")],
        [(8, 5, "m...........", ".d.h........", "..mdm....m..",
          "..d.hd..d...", "..m...ddm...", "...d.hd..d..", "...mmd.h..d.",
          "..m..h...d..", ".m......m...", ".......m....")],
    )
    yield "swamp_puddle", clusters(
        dict(b=28, v=29, s=33, m=32, d=12, g=14, j=13, h=10, a=11),
        [(5, 9, "...bbbbb....", ".bbggsmmmb..", "bgjsmmhmmmb.",
          "bjmmdhamdmmb", ".bmmmdmdmmvb", "..bvbbbvvb..")],
        [(12, 5, "..bbb...", ".bsgjbb.", "bjmsammb", "bmmdmmvb",
          ".bvbbvb.")],
        [(4, 14, "....bbb...bb..", "..bbgsmmbbmmb.",
          ".bgsmmmjmhmmb.", "bjmmmdjjhammmv", ".bbmdmmmmmmvb.",
          "...bvbbvvbb...")],
        [(10, 8, "..bb......", ".bgjb.....", ".bsmmb....", "bjmhmmb...",
          "bmmdmjmmb.", ".bmmdmmmvb", "..bbvvbb..")],
    )
    yield "reed_stubs", clusters(
        dict(c=36, b=19, w=20, f=34, g=14, d=13, m=33, a=30, s=28),
        [(7, 8, ".....bc...", ".....wc...", ".....bc...", "..a..g....",
          "..f..g..a.", "...g.g.f..", "a..d.mg...", ".gmdmdg.m.",
          "..sssdss..")],
        [(14, 4, ".bc....", ".wc....", ".bc.a..", ".g..g..", ".g.g...",
          ".ggda..", "gmdmf.a", ".sddmg.", "...ss..")],
        [(4, 12, ".......b.....", "......wc.....", "...a..c......",
          "...g.g....a..", "a..g.g...f..a", ".fg.gm..g..g.",
          "..gmdmdmdgg..", "..ssdss.ss...")],
        [(12, 10, "......bc.", "..a...wc.", "..g...bc.", "..g...g.a",
          "a.g..g.f.", ".fgm.g.g.", "..dgmdg..", "..s.dss..")],
    )
    yield "rotting_log", logs()
    yield "lily_pads", lilies()
    yield "bog_bubbles", clusters(
        dict(d=12, r=33, g=14, f=34, l=15, a=11, h=10, m=32),
        [(6, 7, ".....a.....", "....h.d....", ".....d...h.", "..h......d.",
          "...d.......", "..rrggg.r..", ".rr.....gr.", ".r...m..r..",
          "..ggrrrr...")],
        [(12, 5, "...a.....", "..h.d.h..", "...d..d..", ".........",
          "..ggrr...", ".r....r..", "..rrggr..")],
        [(4, 12, "......ah.......", ".....h..d...h..", "...h..dd....d..",
          "...d...........", "..rrgggrr...r..", ".r......grrr...",
          "r........r.....", ".ggrrr.gr......")],
        [(10, 9, "........h.", "..a.....d.", ".h.d...a..", "..d...h.d.",
          ".......d..", "...rrgg...", "..r....g..", ".rr....rr.",
          "..ggrrrr..")],
    )
    yield "water_weed", clusters(
        dict(d=44, s=9, m=45, f=10),
        [(5, 8, "....s.......", "...s.....ss.", "...d....s...",
          "....d..sd..s", ".ss..ds..ss.", "s..ddsdss...", ".smmssds....",
          "....ss.m.f..")],
        [(12, 5, "....s....", "...sd..s.", "..ss..s..", "...d.sd..",
          "....ds...", "..s.sd.s.", ".ssdsds..", "s..sds.f.", "..mms....")],
        [(3, 14, "...s...........", "....ds.....s...",
          ".ss..dds..d..ss", "s..sdsddsdsss..", ".ms..mssd....f.",
          ".......mss.....")],
        [(10, 12, "........s...", "....s..s....", "...s...d....",
          ".s..d.sd..ss", "..s.dddsds..", "...sd.ss....", ".ssds.m.f...",
          "..ss........")],
    )
    yield "rock_crack", clusters(
        dict(d=40, s=0, b=3, m=41, h=4, l=14, a=34, f=35),
        [(4, 7, "d.....d......", ".ddb..d......", "..hsddsb.....",
          "....hhmddb...", ".......hhsdd.", ".....a....hdd",
          "....afl....hb", "...ll........")],
        [(12, 4, "..d....", "..db...", "...db..", "..ddm..",
          ".ds.hm.", "dh.....", ".db.a..", "..h.lf.", "...l...")],
        [(4, 13, "...........a....", ".........alfl...",
          "....d.....l....d", "....db.......ddh", ".....dd..bdsdh..",
          ".ddsdssdddhh....", "d..mh.hhh.......")],
        [(9, 9, "d...........", ".dd.........", "..hsdd..b..d",
          "....mhd.dddh", "......hds...", "......dhh...", "....ddh.....",
          "...dd...a...", "..dh...lf...")],
    )


def logs():
    frames = clusters(
        dict(d=18, s=36, w=37, m=19, e=20, t=39, g=33, f=34, l=15, r=13),
        [(5, 9, "........f...", "......flgg..", "....fgrgwwd.",
          "..mffggwwmwd", ".eemwwmwwds.", "emdmwwdds...",
          "wmmdsds.....", ".dds........")],
        [(13, 6, "..ete..", ".emdmw.", "ewmewwd", ".ewwgfd",
          ".mggfrs", ".wfgwds", "mwwmwds", ".wsddd.")],
        [(3, 14, "........f.....", "...f..ffg..m..", ".fflgggrgmwwd.",
          "mwwggwmmmwwmwd", "wmwwmmwmwwdds.", ".ddwwddsds....")],
        [(11, 11, "....tee..", "...ewmew.", "..emdmwwd", "..emwwmws",
          ".mgfgrwds", "wffgrdds.", ".gmws.d..", "..ds.....")],
    )
    spans = [
        (8, 14, ("..8888...", ".8889998.", "..8899988", "....888..")),
        (12, 12, ("..88888..", ".8899988.", "..888888.", "....888..")),
        (5, 17, ("...88888888...", ".888999999988.", "...8888888888.")),
        (12, 16, (".88888...", "88899988.", ".8889988.", "...8888..")),
    ]
    result = []
    for frame, (x, y, rows) in zip(frames, spans):
        shadow = Image.new("RGBA", frame.size)
        stamp(shadow, x, y, rows, {"8": (*PALETTE[0][:3], 64), "9": (*PALETTE[0][:3], 84)})
        result.append(Image.alpha_composite(shadow, frame))
    return result


def lilies():
    ink = dict(d=32, m=33, g=14, f=34, a=15, l=35, w=6, p=7, y=22)
    small = ("..fg.", ".agm.", "fggmd", ".mmd.")
    wide = ("..ffg..", ".afgg..", "afgmgmd", ".mggmmd", "..ddmd.")
    cupped = ("..fff.", ".afgmd", "..gmmd", "fmgmd.", ".mdd..")
    bloom = ("...p...", "..wpw..", ".gpywg.", "afwggmd", ".mgmmd.")
    return clusters(
        ink,
        [(6, 9, *wide), (13, 7, *bloom)],
        [(12, 5, *small), (7, 9, *bloom), (14, 11, *cupped)],
        [(3, 12, *cupped), (8, 10, *small), (9, 15, *bloom), (16, 13, *small)],
        [(15, 12, *wide), (12, 16, *bloom), (9, 12, ".fg.", "fgmd", ".md.")],
    )


def rail(edge, wear):
    frame = Image.new("RGBA", (TILE, TILE))
    draw = ImageDraw.Draw(frame)
    wood = dict(light=21, top=39, warm=20, face=38, grain=19, dark=36,
                end=37, rope=30, moss=34, moss_dark=33)

    def box(x1, y1, x2, y2, tone):
        draw.rectangle((x1, y1, x2, y2), fill=PALETTE[wood[tone]])

    if edge in "we":
        x = 0 if edge == "w" else 18
        # Narrow side view. Fixed rail profiles and half posts meet at tile joins.
        if edge == "w":
            upper, lower = x, x + 4
        else:
            upper, lower = x + 3, x
        box(lower, 0, lower + 1, 23, "grain")
        box(lower, 0, lower, 23, "face")
        box(upper, 0, upper + 2, 23, "dark")
        box(upper, 0, upper + 1, 23, "top")
        box(upper + 1, 5, upper + 1, 10, "warm")
        if wear == 0:
            box(upper, 13, upper, 17, "light")
            box(upper + 1, 15, upper + 1, 16, "grain")
        elif wear == 1:
            box(upper, 10, upper + 2, 10, "rope")
            box(upper, 12, upper + 2, 12, "rope")
            box(upper, 11, upper + 2, 11, "end")
        elif wear == 2:
            draw.rectangle((lower, 7, lower + 1, 17), fill=(0, 0, 0, 0))
            box(lower, 18, lower, 19, "end")
        for top, bottom in ((0, 2), (21, 23)):
            box(x, top, x + 5, bottom, "dark")
            box(x, top, x + 4, bottom, "top")
            box(x, top, x, bottom, "light")
            box(x + 3, top, x + 4, bottom, "face")
        if wear == 3:
            box(x + 3, 20, x + 5, 20, "moss_dark")
            box(x + 2, 21, x + 4, 21, "moss")
            box(x + 3, 22, x + 4, 22, "moss_dark")
    else:
        # Near edge shows a deeper front face. Both views share a continuous cap.
        y, lower, foot = (0, 5, 9) if edge == "n" else (13, 19, 23)
        box(0, lower, 23, lower + 2, "dark")
        box(0, lower, 23, lower + 1, "grain")
        box(0, lower, 23, lower, "face")
        box(0, y + 1, 23, y + 3, "dark")
        box(0, y + 1, 23, y + 2, "face")
        box(0, y, 23, y + 1, "top")
        box(5, y, 9, y, "light")
        box(15, y + 2, 20, y + 2, "grain")
        if wear == 0:
            box(10, y + 1, 14, y + 1, "end")
            box(13, y + 2, 16, y + 2, "dark")
        elif wear == 1:
            box(6, y, 6, y + 3, "rope")
            box(8, y, 8, y + 3, "rope")
            box(7, y + 1, 7, y + 3, "end")
        elif wear == 2:
            draw.rectangle((7, lower, 17, lower + 2), fill=(0, 0, 0, 0))
            box(6, lower, 6, lower + 1, "end")
            box(18, lower + 1, 18, lower + 2, "end")
        for left, right in ((0, 2), (21, 23)):
            box(left, y, right, foot, "dark")
            box(left, y + 1, right, foot - 1, "end")
            box(left + 1, y + 2, right, foot - 2, "face")
            box(left, y, right, y, "top")
            box(left, y + 1, right, y + 1, "warm")
        if wear == 3:
            box(20, foot - 2, 22, foot - 2, "moss")
            box(19, foot - 1, 22, foot - 1, "moss_dark")
    return frame


def glints():
    ink = {"v": PALETTE[11], "c": PALETTE[6], "l": PALETTE[7]}
    poses = (
        (5, 3, "v"),
        (5, 2, ".c", "cv"),
        (3, 2, "..lcv", "vc..."),
        (3, 2, "..llcv", "vc...."),
        (5, 2, ".cv", "v.."),
        (7, 2, "v"),
    )
    frames = []
    for x, y, *rows in poses:
        frame = Image.new("RGBA", (12, 6))
        stamp(frame, x, y, rows, ink)
        frames.append(frame)
    return frames


def save_strip(path, frames):
    width, height = frames[0].size
    strip = Image.new("RGBA", (width * len(frames), height))
    for index, frame in enumerate(frames):
        strip.paste(frame, (index * width, 0))
    strip.save(path)


def main():
    for name, frames in decals():
        save_strip(HD / "tiles" / f"decal_{name}.png", frames)
    for edge in "wens":
        save_strip(HD / "tiles" / f"bridge_rail_{edge}.png",
                   [rail(edge, wear) for wear in range(4)])
    save_strip(HD / "sprites" / "water_glint.png", glints())


if __name__ == "__main__":
    main()
