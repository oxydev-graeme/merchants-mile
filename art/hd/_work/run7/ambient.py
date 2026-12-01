"""Hand-placed cels, with a separate local ramp for each material."""
from PIL import Image

from audit import HD, SPRITES

with Image.open(HD / "palette.png") as swatches:
    PALETTE = list(swatches.convert("RGBA").getdata())

# Each space separates pixel rows. Dots leave the pixel transparent.
SPARROW = (
    # Chestnut cap, pale cheek, dark eye and folded wing.
    "......... .....hh ..t.hkbs ...stcp ..ssmlp ...spp ....f.f .....ff",
    "......... ......... ..t ...tt ..tsmhh ...mlcks ....pppb .....f.f .....ff",
    "......... ......... .tt ..stmh ...smlhp ....ppck .....f.cb .....ff",
    "......... ......h .....hkhs ....tccp .tsslmpp ..ssmpp ....f.f .....ff",
    # Compress, spring, tuck, land.
    "......... ......... .....hh .tt.hkbs ..ssmcp ...mlpp ....ff.f ....f",
    "......... .....hh ...thkbs ..ssmcp ..slmpp ...pp ...f.f",
    ".....hh ....hkbs .ttsmcp ..slmpp ...pp ....ff",
    "......... .....hh ....hkbs .tssmcp ..smlpp ...pp .....f.f ......ff",
    # High wing, sweep, downstroke, recovery.
    "...s ..sm ..sml.hh ...mmhkbs ttsslmcp ..sppp",
    "......... ...ss ..slm.hh ...lshkbs ttsmmcp ..sppp",
    "......... ......... .....hh ttsmhkbs ..slmcp ...smm ...ssl ....ss ....s",
    "......... ..ss ...smm .....hh ttslshkbs ..smmcp ...ppss",
)

CROW = (
    # The crow carries a longer wedge tail and a heavier black bill.
    "............ .......ss ......shks ......mskt ..ttssmsp ...tsmmlsp ....sslmsp .....sppp ......f.f ......ff.ff",
    "............ ............ ............ ..tt ...ttsss ..tsmmshss ...sslmphks .....pppsst ......f.f ......ff.ff",
    "............ ............ ............ .tt ...ttss ..ttsmmls ...tsmmlhs ....sspphks .....pp.pst ......ff.ff",
    "............ .......ss ......shmsk ......mmst ....tslmsp .ttssmlsp ..tsmlsp ...sspp .....f.f .....ff.ff",
    "............ ............ ............ ......sss .....shks .ttssmskt ..tsmmlsp ...sslmsp ....sppp .....ff.ff",
    "............ ............ .......ss ......shks ..ttssmskt ...tsmmlsp ....sslmsp .....sppp .....f.f ......f.f",
    "............ ............ ......sss .....shks .ttssmskt ..tsmmlsp ...sslmsp ....sppp .....ff",
    "............ ............ .......ss ......shks .ttssmskt ..tsmmlsp ...sslmsp ....sppp ......f.f .......ff.ff",
    "....s ...sms ...smhs ....smls ........ss .tttssmlhks ..ttssmmskt .....sppsp ......ppp",
    "............ ............ ...sss .tssmmss ..tslmmss .tttslmslhks ..ttsslmskt .....sppsp ......ppp",
    "............ ............ ............ ........ss .tttssmmhks ..ttsslmskt .....smmlsp ....ssmlsp ...smmss ..sssss ..ss",
    "............ ..sss ...ssmss .....smls ........ss .tttssmshks ..ttsslmskt .....smmsp ......spps ........ss",
)

GULL = (
    # Pale mantle, charcoal primaries and ochre bill.
    "............ .......hh ......hhkh ......lchbb ..ttsslcp ...tsmmlpp ....sslcpp .....ppp ......f.f ......ff.ff",
    "............ ............ ............ ..tt ...ttssl ..tsmmlhhh ...sslclhkh .....ppplbb ......f.f ......ff.ff",
    "............ ............ ............ .tt ...ttssl ..ttsmmlc ...tsmmlhhh ....sslphkh .....ppp.lbb ......ff.ff",
    "............ ......hh .....hkhhb .....hccpb ...ssclpp .ttsmmlcp ..tsmlpp ...spp .....f.f .....ff.ff",
    "............ ............ ............ ......hhh .....hhkh .ttsslcbb ..tsmmlcp ...sslcpp ....sppp .....ff.ff",
    "............ ............ .......hh ......hhkh ..ttsslcbb ...tsmmlcp ....sslcpp .....sppp .....f.f ......f.f",
    "............ ............ ......hhh .....hhkh .ttsslcbb ..tsmmlcp ...sslcpp ....sppp .....ff",
    "............ ............ .......hh ......hhkh .ttssmlcbb ..tsmmlcp ...sslcpp ....sppp ......f.f .......ff.ff",
    "..ts ..tsl ...tsm ...tsmll ....smlh.hh .ttsslchhkh ..tsllccpbb ....ppppp",
    "............ ............ tts ...smm ..tsmllhh .ttsslchhkh ..tsllccpbb ....ppppp",
    "............ ............ ............ ........hh .ttsslchhkh ..tsllccpbb ....smlcpp ...smlcpp ..tsmlp .ttss tts",
    "............ tts ..tsmm ...tsmls ....smlh.hh .ttsslchhkh ..tsllccpbb ....ppppp .......sp",
)

BIRDS = {
    "bird_sparrow": (9, SPARROW, dict(t=17, s=18, m=19, l=20, h=38,
                                      k=0, c=22, p=21, b=28, f=37)),
    "bird_crow": (12, CROW, dict(t=0, s=40, m=8, l=44, h=41,
                                k=0, p=3, f=40)),
    "bird_gull": (12, GULL, dict(t=40, s=4, m=5, l=6, c=43, h=7,
                                p=42, k=0, b=26, f=19)),
}

# Shared leaf silhouette, with a vein and a shadow rim. The stem is at the lower left.
LEAVES = (
    "....hl ..hmls .hmvms .lvms .ds d",
    ".....h ...hls ..hmms .vmss .ds d",
    "....l ...vs ..vs .ds d",
    "...... .llh ..vml. ..dms ...ds ...d",
)
LEAF_RAMPS = (
    (13, 14, 15, 35, 16, 32),  # green
    (28, 26, 27, 22, 7, 19),   # yellow
    (23, 24, 25, 46, 22, 18),  # orange
    (17, 18, 19, 20, 21, 36),  # brown
)

SMOKE = (
    "............ ............ ............ ............ ............ ............ ............ .....hh .....md ......d",
    "............ ............ ............ ............ ............ .....hh ....hhhq ....hmmd .....ddd ......d",
    "............ ............ ............ ............ .....hh ....hhhh ...hhhmqq ...hmmmdd ....ddddd ......d",
    "............ ............ ............ ....hhh ...hhhqm ...hhmmmm ..hhmqqqdd ..mmdddddd ....dddd.. .......d",
    "............ ............ ....hh ...hhhm.hh ..hhhmqmmm ..hhmqqmmd ...mmmd..dd ...dddd ..dd .....d",
    "............ .....h ...hhhm..h ..hhhm...mq ..hmmq..mmqd ...mdd...dd ..dd ........d .....dd ......d",
)

BUTTERFLIES = (
    "h....h hm..mm .ml.ls ..ds. .ms.ss",
    "...... .h...h .hmdls ..ds. ..ms.s",
    "...... ..h. ..hm ..lms ..ds ...s",
    "...... ..h ..hm.h ..ddms .mls.s ...s",
)

# (cel side, columns, rows) is the engine's sheet contract.
LAYOUT = {
    "bird_sparrow": (9, 4, 3),
    "bird_crow": (12, 4, 3),
    "bird_gull": (12, 4, 3),
    "leaf_fall": (6, 4, 4),
    "smoke_puff": (12, 6, 1),
    "butterfly": (6, 4, 2),
}


def make_sheet(name, art):
    side, columns, rows = LAYOUT[name]
    assert len(art) == columns * rows, name
    sheet = Image.new("RGBA", (columns * side, rows * side))
    for index, (cel, ramp) in enumerate(art):
        x, y = index % columns * side, index // columns * side
        lines = cel.split()
        assert len(lines) <= side and all(len(line) <= side for line in lines), (name, index)
        for dy, line in enumerate(lines):
            for dx, key in enumerate(line):
                if key != ".":
                    sheet.putpixel((x + dx, y + dy), PALETTE[ramp[key]])
    sheet.save(SPRITES / f"{name}.png")


def draw_ambient():
    for name, (_, cels, ramp) in BIRDS.items():
        make_sheet(name, [(cel, ramp) for cel in cels])
    make_sheet("leaf_fall", [(cel, dict(zip("smlvhd", ramp)))
                            for ramp in LEAF_RAMPS for cel in LEAVES])
    make_sheet("smoke_puff", [(cel, dict(h=6, m=43, q=5, d=42)) for cel in SMOKE])
    make_sheet("butterfly", [(cel, dict(zip("smlhd", ramp)))
                            for ramp in ((5, 6, 43, 7, 40), (23, 25, 26, 22, 36))
                            for cel in BUTTERFLIES])


if __name__ == "__main__":
    draw_ambient()
