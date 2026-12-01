from PIL import Image

from tiles import SIZE, Tile


def blade(tile, foot, tip, bend, palette):
    x, y = foot
    tx, ty = tip
    bx, by = bend
    shade, body, sun = palette
    tile.poly(shade, ((x - 1, y), (bx - 1, by), (tx, ty), (bx + 1, by), (x + 1, y)))
    tile.line(body, (x, y - 1), bend, tip)
    tile.line(sun, tip, (bx - (tx <= x), by))


GRASS_TUFTS = (
    ((12, 23, ((7, 10, 9, 16), (11, 7, 11, 14), (15, 12, 13, 17),
               (19, 13, 16, 18), (4, 17, 8, 19), (16, 16, 15, 19))),),
    ((8, 20, ((4, 9, 5, 14), (7, 7, 7, 13), (11, 10, 9, 15), (1, 15, 4, 17))),
     (16, 23, ((12, 14, 14, 19), (16, 11, 16, 16), (21, 14, 18, 18), (22, 19, 20, 21)))),
    ((12, 23, ((5, 15, 7, 18), (9, 15, 10, 20), (13, 12, 13, 17), (17, 14, 15, 18),
               (21, 18, 18, 21), (3, 20, 6, 21))),),
    ((8, 22, ((3, 14, 5, 18), (7, 11, 7, 16), (10, 16, 9, 19))),
     (14, 23, ((11, 16, 12, 19), (14, 7, 14, 14), (18, 12, 16, 17))),
     (18, 21, ((19, 8, 19, 14), (21, 13, 20, 17)))),
)


def tall_grass(v, revised):
    tile = Tile()
    tile.shadow(6, 20, 15)
    for x, y, blades in GRASS_TUFTS[v]:
        for i, (tx, ty, bx, by) in enumerate(blades):
            blade(tile, (x + (i % 3) - 1, y), (tx, ty), (bx, by),
                  ((12, 14, 35), (13, 34, 16), (12, 15, 35))[i % 3])
        if revised:
            tile.line(14, (x - 2, y - 1), (x, y - 1), (x + 2, y - 2))
            tile.bar(34, x - 1, y - 2, 2)
    return tile


BLOOMS = {
    "daisy": ({"d": 30, "m": 6, "h": 7, "c": 26},
              "..hh...", ".hhmh..", "hhcchm.", ".hcchm.", "..mmd.."),
    "poppy": ({"d": 23, "m": 24, "h": 25, "c": 17},
              ".hh.hh.", "hhmmhmm", "hmcmmmd", ".mmddd.", "..ddd.."),
    "cornflower": ({"d": 9, "m": 10, "h": 11, "c": 2},
                   ".hh.h..", "hmhmhh.", "mmcmmmd", ".mdmdd.", "..d.d.."),
}
FLOWER_STEMS = (
    ((8, 9, 10, 21, "daisy"), (16, 13, 15, 23, "daisy"), (11, 15, 12, 21, "daisy")),
    ((8, 14, 10, 23, "poppy"), (15, 8, 14, 22, "poppy")),
    ((7, 13, 9, 21, "cornflower"), (13, 9, 12, 23, "cornflower"), (18, 15, 16, 22, "cornflower")),
    ((6, 14, 9, 22, "daisy"), (12, 11, 12, 23, "poppy"), (16, 9, 15, 21, "cornflower")),
)


def flowers(v, revised):
    tile = Tile()
    tile.shadow(7, 20, 13)
    for x, y, fx, fy, species in FLOWER_STEMS[v]:
        tile.line(12, (x, y + 2), (x, y + 5), (fx, fy))
        tile.line(34, (x - 1, y + 2), (x - 1, y + 6), (fx - 1, fy - 1))
        if x >= fx:
            tile.stamp(fx, fy - 5, {"m": 14, "h": 35}, ".hh", "hm.", "m..")
        else:
            tile.stamp(fx - 2, fy - 5, {"m": 14, "h": 35}, "hh.", ".mh", "..m")
    for x, y, _, _, species in sorted(FLOWER_STEMS[v], key=lambda stem: stem[1]):
        colors, *rows = BLOOMS[species]
        tile.stamp(x - 3, y - 2, colors, *rows)
        if revised:
            tile.bar({"daisy": 6, "poppy": 23, "cornflower": 9}[species], x, y + 2, 2)
            if species == "cornflower":
                tile.bar(43, x - 2, y - 1, 2)
    return tile


def trunk(tile, fork=False):
    tile.shadow(9, 20, 11)
    tile.poly(17, ((9, 13), (14, 13), (14, 19), (16, 22), (13, 23), (9, 23), (7, 22), (9, 20)))
    tile.poly(19, ((10, 14), (13, 14), (12, 19), (14, 22), (9, 22), (10, 20)))
    tile.line(20, (10, 17), (10, 20), (8, 22))
    tile.line(18, (12, 18), (12, 21), (13, 22))
    if fork:
        tile.line(18, (12, 20), (12, 17), (15, 15), (16, 13))


OAKS = (
    (
        ((2, 9), (4, 7), (5, 3), (8, 3), (10, 1), (14, 1), (17, 3), (18, 5),
         (20, 6), (21, 10), (20, 14), (17, 16), (14, 17), (10, 18), (6, 17), (3, 15), (2, 12)),
        ((3, 10), (5, 8), (6, 4), (9, 4), (10, 2), (14, 2), (16, 4), (18, 5),
         (19, 9), (18, 12), (15, 13), (15, 16), (10, 17), (7, 15), (5, 15), (3, 13)),
        ((5, 11), (6, 8), (7, 5), (10, 5), (11, 3), (14, 4), (15, 6), (18, 7),
         (17, 10), (13, 11), (13, 14), (9, 15), (8, 12), (6, 13)),
        ((7, 6), (10, 6), (11, 4), (14, 4), (12, 7), (10, 7), (10, 9), (6, 10)),
        ((13, 11), (14, 9), (17, 8), (17, 10), (15, 12)),
    ),
    (
        ((1, 11), (3, 8), (7, 7), (9, 5), (12, 4), (15, 4), (18, 6), (19, 9),
         (22, 11), (22, 15), (20, 17), (15, 18), (12, 16), (8, 18), (4, 17), (1, 15)),
        ((2, 11), (4, 9), (8, 9), (10, 6), (13, 5), (16, 5), (18, 7), (18, 10),
         (21, 11), (21, 14), (19, 16), (16, 16), (13, 14), (9, 16), (5, 16), (3, 14)),
        ((3, 12), (5, 9), (9, 10), (10, 7), (13, 6), (16, 6), (17, 9), (16, 12),
         (14, 12), (12, 11), (9, 13), (7, 15), (4, 15)),
        ((5, 10), (8, 10), (8, 12), (5, 12), (4, 13)),
        ((11, 8), (14, 6), (16, 7), (15, 9), (12, 9)),
    ),
)


def deciduous(tile, v, revised):
    trunk(tile, fork=bool(v))
    outline, middle, face, top, shoulder = OAKS[v]
    tile.poly(12, outline)
    tile.poly(33, middle)
    tile.poly(34, face)
    tile.poly(15, top)
    tile.poly(15, shoulder)
    tile.stamp(13 if v == 0 else 16, 13, {"d": 13, "m": 14, "h": 34},
               "..hh..", "hhmm..", ".mmmd.", "...ddd")
    if revised:
        for x, y in (((9, 4), (5, 9), (13, 7), (9, 12)),
                     ((12, 6), (4, 10), (16, 11), (7, 13)))[v]:
            tile.stamp(x, y, {"h": 35, "l": 15, "m": 34, "d": 14},
                       ".hl..", "hlmd.", ".mdd.")
        for x, y in (((9, 15), (16, 13)), ((6, 15), (17, 15)))[v]:
            tile.stamp(x, y, {"m": 14, "d": 13}, ".mm.", "mddd")


CONIFERS = (
    (
        ((11, 11), (15, 12), (17, 16), (21, 19), (18, 20), (14, 19), (10, 21), (7, 20), (3, 20), (6, 17), (8, 13)),
        ((11, 6), (15, 9), (17, 13), (19, 15), (16, 16), (12, 15), (9, 17), (5, 16), (8, 12)),
        ((12, 1), (14, 4), (14, 6), (18, 10), (15, 11), (13, 10), (11, 13), (7, 13), (9, 10), (9, 7)),
    ),
    (
        ((12, 12), (16, 14), (20, 17), (22, 20), (18, 21), (14, 20), (10, 22), (6, 21), (2, 21), (5, 17), (8, 16)),
        ((12, 8), (16, 9), (18, 13), (21, 16), (17, 16), (14, 15), (10, 18), (4, 17), (7, 14), (9, 13)),
        ((12, 4), (14, 5), (17, 10), (19, 12), (15, 12), (13, 11), (9, 14), (6, 13), (8, 10)),
    ),
)
PINE_PLANES = (
    (((6, 19), (9, 16), (11, 15), (13, 16), (11, 18), (9, 18), (8, 20)),
     ((7, 15), (9, 12), (11, 10), (14, 11), (11, 12), (11, 14), (9, 15)),
     ((9, 11), (10, 8), (10, 6), (12, 2), (13, 5), (12, 7), (13, 8), (11, 9), (11, 11))),
    (((5, 20), (8, 17), (11, 17), (13, 15), (15, 17), (12, 19), (9, 19), (8, 20)),
     ((6, 16), (10, 12), (13, 11), (15, 12), (13, 13), (14, 14), (10, 15), (9, 17)),
     ((8, 12), (11, 7), (12, 5), (14, 6), (13, 8), (15, 9), (11, 10), (10, 12))),
)


def conifer(tile, v, revised):
    trunk(tile)
    for shape, lit in zip(CONIFERS[v], PINE_PLANES[v]):
        tile.poly(12, shape)
        tile.poly(33, [(x, y) for x, y in shape[1:-1]])
        tile.poly(34, lit)
    if revised:
        for x, y in (((10, 6), (8, 12), (7, 17)), ((10, 8), (8, 14), (8, 17)))[v]:
            tile.stamp(x, y, {"h": 35, "l": 15, "m": 34, "d": 14},
                       ".lh..", "llmmd", "mdd..")
        tile.line(13, (14, 10 + v), (16, 13 + v), (17, 14 + v))


def tree(v, revised):
    tile = Tile()
    if v < 2:
        deciduous(tile, v, revised)
    else:
        conifer(tile, v - 2, revised)
    return tile


STONES = {
    "small": ({"d": 40, "m": 41, "f": 4, "h": 42, "l": 5},
              "...lh..", ".lhhff.", "hhfffmd", ".ffmmdd", "..dddd."),
    "chip": ({"d": 40, "m": 41, "h": 42, "l": 5}, ".lh..", "hhmmd", ".mdd."),
    "big": ({"d": 40, "m": 41, "f": 4, "h": 42, "l": 5},
            "......lll....", "....llhhhhd..", "..llhhhffmfd.", ".lhhhffmfmmmd",
            "lhhhffmfffmmd", "hhffmfffmmmdd", ".fmmfmmmmmdd.", "..mdddddddd..", "....ddddd...."),
    "split_l": ({"d": 40, "m": 41, "f": 4, "h": 42, "l": 5},
                "....llh..", "..llhhmd.", ".lhhhfmdd", "hhhfmmdd.", "hffmmmdd.", ".ffmmdd..", "..mddd..."),
    "split_r": ({"d": 40, "m": 41, "f": 4, "h": 42, "l": 5},
                "...l......", ".lhhhd....", "lhhffmdd..", "hhfmfmmm..", "hfmffffmmd",
                "ffmmmfmddd", ".fmmmmddd.", "..dddddd.."),
}
ROCKS = (
    ((8, 19, "small"),),
    ((6, 16, "chip"), (14, 15, "small"), (11, 21, "chip"), (4, 21, "chip")),
    ((5, 15, "big"),),
    ((4, 17, "split_l"), (11, 16, "split_r")),
)


def rock_features(tile, layout):
    for x, y, kind in layout:
        colors, *rows = STONES[kind]
        tile.stamp(x, y, colors, *rows)


def rock(v, revised):
    tile = Tile()
    tile.shadow(*((9, 21, 8, 3), (5, 19, 16, 5), (6, 20, 15, 4), (5, 20, 17, 4))[v])
    rock_features(tile, ROCKS[v])
    if revised:
        x, y = ((10, 21), (16, 17), (9, 18), (15, 19))[v]
        tile.stamp(x, y, {"m": 41, "h": 14 if v in (1, 2) else 42, "l": 34 if v == 2 else 5},
                   ".ll.", "hhm.", "..mm")
    return tile

CACTI = (
    ((7, 23, 7, 3, 11), ((3, 12, 4, 17, 8, 18), (18, 8, 17, 14, 12, 16)), ()),
    ((8, 23, 7, 2, 10), ((4, 8, 5, 12, 9, 15), (18, 13, 17, 17, 13, 20)), ()),
    ((9, 23, 9, 10, 11), ((17, 12, 16, 16, 12, 19),), ()),
    ((10, 23, 9, 6, 14), ((5, 12, 6, 16, 11, 18),), ((12, 5),)),
)


def cactus(v, revised):
    tile = Tile()
    tile.shadow(8, 21, 12, 3)
    (x, y, w, top, ridge), arms, flowers = CACTI[v]
    for tx, ty, mx, my, fx, fy in arms:
        direction = 1 if tx < fx else -1
        tile.poly(12, ((tx - 1, ty + 1), (tx, ty), (tx + 2, ty + 1), (mx + 2, my - 1),
                       (fx, fy - 2), (fx + direction, fy + 1), (mx, my + 2), (tx - 1, my)))
        tile.line(34, (tx, ty + 1), (mx, my), (fx, fy - 1))
        tile.line(14, (tx + 1, ty + 2), (mx + 1, my + 1), (fx, fy))
    tile.poly(12, ((x, y - 1), (ridge - 3, top + 3), (ridge - 2, top + 1),
                   (ridge, top), (ridge + 2, top + 1), (x + w - 1, top + 4),
                   (x + w, y - 1), (x + w - 2, y), (x + 1, y)))
    tile.poly(14, ((x + 1, y - 1), (ridge - 2, top + 3), (ridge - 1, top + 1),
                   (ridge + 1, top + 1), (ridge + 2, top + 4), (x + w - 2, y - 1)))
    tile.line(35, (ridge - 1, top + 2), (ridge - 1, top + 6), (x + 1, y - 3))
    tile.line(33, (ridge + 1, top + 4), (x + w - 2, y - 2))
    for fx, fy in flowers:
        tile.stamp(fx - 2, fy - 2, {"h": 22, "m": 25, "d": 24}, ".h.m.", "hhmdd", ".mdd.")
    if revised:
        for j, yy in enumerate((top + 5, top + 9, y - 4)):
            xx = x + 1 + j % 2
            tile.bar(34 if j else 16, xx, yy, 2)
            tile.bar(13, xx + 2, yy + 1, 2)
    return tile


BRAMBLE_FANS = {
    "round": ("...aa.......", ".abbbaaa....", "abccbbbbaa..", "bccbccbbba..",
              "abbbccbbaaa.", "abbbbbbbaada", ".aaabaaadda.", "..aadddda..."),
    "side": ("....aaa....", "..abbbaa...", ".abccbbba..", "abccbcbbbaa",
             "aabbbbbaada", ".aaababada.", "...adddda.."),
    "small": ("...aa...", ".abbba..", "abcbbaa.", "abccbbba", "aabbbbda", ".aaddda."),
}
BUSHES = (
    (((4, 13, "side"), (11, 12, "small"), (6, 16, "round")), ((7, 16), (14, 14), (11, 20), (16, 18))),
    (((2, 16, "small"), (8, 12, "round"), (14, 16, "small")), ((5, 19), (12, 15), (18, 18), (13, 19))),
    (((3, 12, "round"), (12, 15, "side")), ((6, 15), (10, 16), (16, 18), (19, 19))),
    (((2, 16, "side"), (12, 14, "side"), (7, 12, "small"), (8, 17, "side")),
     ((6, 19), (10, 15), (16, 16), (13, 20))),
)


def berry_bush(v, revised, bare=False):
    tile = Tile()
    tile.shadow(5, 20, 16, 4)
    tile.line(18, (10, 19), (11, 22), (13, 23), (16, 22))
    tile.line(19, (11, 20), (12, 22), (13, 22))
    layout, fruit = BUSHES[v]
    colors = {"a": 12, "b": 33, "c": 14, "d": 32} if bare else {"a": 12, "b": 14, "c": 34, "d": 32}
    for x, y, fan in layout:
        tile.stamp(x, y, colors, *BRAMBLE_FANS[fan])
        if revised:
            tile.stamp(x + 3, y + 2, {"h": 34 if bare else 15, "m": colors["c"]}, "hh.", ".mm")
    if not bare:
        fruit_layer = Tile()
        for i, (x, y) in enumerate(fruit):
            shape = ("hh.", "mmd", ".dd") if i % 2 == 0 else (".h.", "hmd", ".d.")
            fruit_layer.stamp(x, y, {"h": 31, "m": 23, "d": 1}, *shape)
            if revised:
                fruit_layer.dot(2, x + 1, y + 1)
        solid_leaves = tile.image.getchannel("A").point(lambda alpha: 255 if alpha == 255 else 0)
        clipped = Image.composite(fruit_layer.image, Image.new("RGBA", (SIZE, SIZE)), solid_leaves)
        tile.image.alpha_composite(clipped)
    return tile


HERB_SPRIGS = (
    ((7, 13, 9, 22), (13, 9, 12, 23), (17, 15, 15, 22)),
    ((6, 13, 10, 23), (11, 15, 12, 22), (16, 11, 15, 22), (19, 14, 16, 21)),
    ((5, 16, 9, 22), (10, 12, 11, 23), (15, 13, 14, 22), (20, 15, 17, 23)),
    ((8, 10, 10, 23), (13, 12, 13, 23), (17, 11, 15, 22)),
)
LEAF_PALETTE = {"d": 12, "m": 14, "l": 34, "h": 35}
LEAVES = (
    (".hh....", "hll..h.", ".lmlhlh", "..mmld.", "...dd.."),
    ("....hh.", "l..hhll", "hllmld.", ".mmmd..", "...dd.."),
)


def herb_patch(v, revised, bare=False):
    tile = Tile()
    tile.shadow(5, 20, 16)
    for i, (x, y, fx, fy) in enumerate(HERB_SPRIGS[v]):
        mid_x = (x + fx) // 2
        clip = fy - 4
        tip = (mid_x, clip) if bare else (x, y)
        tile.line(12, (fx + 1, fy), (mid_x + 1, clip), (tip[0] + 1, tip[1]))
        tile.line(34 if bare else 35, (fx, fy - 1), (mid_x, clip), tip)
        tile.stamp(fx - 3, fy - 4, LEAF_PALETTE, *LEAVES[i % 2])
        if not bare:
            tile.stamp(mid_x - 3, clip - 5, LEAF_PALETTE, *LEAVES[(i + 1) % 2])
            tile.stamp(x - 2, y - 2, {"h": 7, "m": 22, "s": 26}, ".h.h.", "hhmhh", ".msm.", "..m..")
        if revised:
            if bare:
                tile.bar(30, mid_x, clip, 2)
            else:
                tile.bar(16, fx - 2, fy - 3, 2)
                tile.dot(15, fx - 1, fy - 2)
                tile.stamp(mid_x - 2, clip - 4, {"s": 35, "m": 34}, "s.s", ".m.", "s..")
    return tile


MUSHROOMS = (
    ((10, 12, 10, 22, 1), (16, 16, 15, 23, 0), (5, 18, 6, 23, 0)),
    ((8, 15, 9, 21, 0), (15, 12, 14, 23, 1), (18, 18, 17, 23, 0), (4, 18, 6, 23, 0)),
    ((7, 10, 9, 21, 1), (14, 17, 13, 23, 0), (18, 14, 16, 22, 0)),
    ((8, 16, 9, 23, 0), (13, 11, 13, 22, 1), (19, 17, 17, 23, 0)),
)
CAPS = (
    ("..hh...", ".hllh..", "hlcllmd", ".mlmmd.", "..ddd.."),
    ("...hhh....", "..hhllh...", ".hllcllmm.", "llccclmmmd", ".mmgggmd..", "...ddd...."),
)


def glowcap(v, revised, bare=False):
    tile = Tile()
    tile.shadow(5, 20, 15)
    for cx, cy, fx, fy, large in sorted(MUSHROOMS[v], key=lambda mushroom: mushroom[1]):
        if bare:
            tile.stamp(fx - 1, fy - 3, {"d": 41, "m": 42, "h": 6}, ".hh", ".md", "mmd", ".dd")
            if large:
                tile.stamp(fx + (2 if v < 2 else -5), fy - 2, {"d": 45, "m": 11, "h": 43}, ".hh.", "mmmd", ".dd.")
            if revised:
                tile.dot(5, fx, fy - 2)
        else:
            tile.poly(41, ((cx - 1, cy + 1), (cx + 1, cy + 1), (fx + 1, fy),
                           (fx - 2, fy), (fx - 1, fy - 3)))
            tile.line(6, (cx, cy + 2), (fx - 1, fy - 2), (fx - 1, fy - 1))
            tile.stamp(cx - 3 - large, cy - 2, {"h": 43, "l": 11, "c": 6, "m": 10, "g": 42, "d": 45}, *CAPS[large])
            if revised:
                tile.bar(7 if large else 6, cx - 2, cy - 1, 2)
                if large:
                    tile.stamp(cx - 2, cy + 2, {"g": 5, "d": 45}, "g.g.", ".d.d")
                tile.dot(42, fx, fy - 1)
    return tile


GEMS = (
    (((5, 15, "big"), (14, 20, "chip")), ((10, 18, 8, 9, 4), (15, 19, 16, 6, 5))),
    (((4, 17, "split_l"), (11, 16, "split_r")), ((9, 20, 7, 13, 3), (13, 20, 11, 7, 5), (17, 20, 19, 13, 4))),
    (((3, 18, "split_l"), (10, 15, "big")), ((10, 19, 8, 11, 5), (16, 19, 16, 6, 5), (20, 18, 21, 12, 3))),
    (((5, 16, "big"), (17, 20, "chip")), ((8, 20, 6, 13, 3), (12, 19, 12, 5, 5), (16, 21, 18, 10, 5))),
)


def crystal(tile, x, y, tx, ty, width, revised):
    left = tx - width // 2
    right = left + width - 1
    tile.poly(8, ((tx, ty), (right, ty + 3), (x + width - 2, y - 1), (x + 1, y + 1),
                  (x - 2, y), (left, ty + 3)))
    tile.poly(10, ((tx, ty + 1), (right, ty + 3), (x + 1, y), (x - 1, y - 1), (left, ty + 3)))
    tile.poly(9, ((tx + 1, ty + 2), (right, ty + 3), (x + width - 2, y - 1), (x + 1, y)))
    tile.line(11, (tx, ty + 1), (left, ty + 3), (x - 2, y - 2))
    tile.line(43, (tx, ty + 1), (left + 1, ty + 3))
    if revised:
        tile.line(45, (tx + 1, ty + 5), (x + 1, y - 4))
        tile.line(11, (tx - 1, ty + 5), (x - 1, y - 4))
        if width > 3:
            tile.dot(6, tx, ty + 1)


def gem_rock(v, revised):
    tile = Tile()
    tile.shadow(5, 20, 17)
    foundation, crystals = GEMS[v]
    rock_features(tile, foundation)
    tile.line(40, (7, 18), (10, 17), (13, 18), (16, 17), (19, 19))
    for data in crystals:
        crystal(tile, *data, revised)
    x, y = ((11, 20), (14, 20), (14, 20), (13, 20))[v]
    tile.stamp(x - 2, y, {"d": 40, "m": 41, "l": 42, "h": 5}, ".lllh.", "lmmdd.", ".dd...")
    return tile


DRAW = {
    "tall_grass": tall_grass, "flowers": flowers, "tree": tree, "rock": rock, "cactus": cactus,
    "berry_bush": berry_bush, "berry_bush_bare": lambda v, r: berry_bush(v, r, bare=True),
    "herb_patch": herb_patch, "herb_patch_bare": lambda v, r: herb_patch(v, r, bare=True),
    "glowcap": glowcap, "glowcap_bare": lambda v, r: glowcap(v, r, bare=True), "gem_rock": gem_rock,
}
