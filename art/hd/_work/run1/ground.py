from tiles import Tile


def scatter(tile, motifs, layout):
    for x, y, name in layout:
        colors, *rows = motifs[name]
        tile.stamp(x, y, colors, *rows)


# Short marks have a body and an edge. The empty pixels around them are open ground.
EARTH = {
    "silt": ({"d": 38, "m": 20, "l": 39}, "..ddd..", ".ddmmd.", "ddmlll.", ".ddd..."),
    "worn": ({"d": 38, "m": 20, "l": 39}, "..dddd...", "ddmmmmdd.", ".mllmmddd", "...ddd..."),
    "grit": ({"d": 37, "m": 47, "l": 30}, "...ll", "mm.ld", ".d..."),
    "pebble": ({"d": 37, "m": 47, "l": 30}, ".lm.", "lmmd", ".dd."),
    "hoof": ({"d": 37, "m": 38, "l": 39}, ".mm..", "mddm.", "m..dm", ".l.ld", "..l.."),
    "crack": ({"d": 37, "m": 38, "l": 39}, "..m..m.", "mmm.m..", "...dd..", "....md.", ".....ml"),
    "tuft": ({"d": 28, "m": 14, "l": 34}, "l...m", ".m.m.", "..md.", "..dd."),
    "dust": ({"d": 38, "l": 39}, ".lll.", "ld..d"),
}
ROAD = (
    ((0, 2, "dust"), (12, 0, "worn"), (4, 7, "hoof"), (17, 9, "grit"),
     (8, 15, "silt"), (1, 20, "pebble"), (17, 20, "dust"), (0, 13, "dust")),
    ((2, 1, "grit"), (11, 4, "worn"), (4, 8, "silt"), (17, 11, "crack"),
     (0, 17, "dust"), (8, 20, "worn"), (19, 21, "grit"), (21, 0, "pebble")),
    ((9, 0, "dust"), (15, 2, "silt"), (0, 6, "silt"), (8, 8, "grit"),
     (4, 12, "worn"), (16, 16, "pebble"), (0, 20, "tuft"), (10, 22, "dust")),
    ((1, 1, "worn"), (15, 2, "dust"), (0, 9, "grit"), (11, 7, "silt"),
     (19, 10, "dust"), (4, 15, "pebble"), (8, 19, "grit"), (14, 20, "worn")),
)


def road(v, revised):
    tile = Tile(20)
    if revised:
        patches = (
            ((0, 4), (3, 3), (8, 4), (11, 3), (15, 4), (12, 6), (7, 7), (4, 6), (0, 7)),
            ((9, 14), (14, 12), (20, 13), (22, 15), (19, 17), (13, 16), (10, 17)),
            ((1, 13), (6, 11), (10, 12), (14, 12), (15, 14), (10, 16), (6, 16), (2, 15)),
            ((10, 4), (15, 3), (18, 3), (21, 6), (19, 8), (16, 8), (13, 7), (10, 8)),
        )
        tile.poly(38, patches[v])
    scatter(tile, EARTH, ROAD[v])
    if revised:
        # Dark grit sits below the small chip highlights, separated from the hoof and crack.
        scatter(tile, EARTH, (((19, 4, "dust"),), ((2, 14, "dust"),),
                              ((19, 10, "dust"),), ((2, 21, "dust"),))[v])
        tile.line(38, *(((6, 9), (6, 10)), ((20, 14), (21, 15)),
                        ((2, 11), (4, 11)), ((17, 18), (19, 18)))[v])
    return tile


MEADOW = {
    "fan": ({"d": 14, "m": 34, "h": 35}, "h...h.", ".m.m..", ".mhd..", "..dd.."),
    "blades": ({"d": 14, "m": 34, "h": 35}, "..h..", "m.m.h", ".d.d.", "..dd."),
    "short": ({"d": 14, "m": 34, "h": 35}, "....h", "hm.m.", ".ddd."),
    "mat": ({"d": 34, "m": 15, "h": 35}, "..hhh..", ".hmmmd.", "mmmddd.", "..ddd.."),
    "clover": ({"d": 14, "m": 34, "h": 35}, ".hh..", "mmdh.", ".hdmd", "..d.."),
    "bloom": ({"d": 14, "h": 22, "m": 35}, ".hh..", "..m.m", "..dd.", "...d."),
    "stone": ({"d": 28, "h": 30, "m": 47}, ".hh.", "hmmd", ".dd."),
}
FOREST = {
    "fan": ({"d": 12, "m": 33, "h": 14}, "h...h.", ".m.m..", ".mhd..", "..dd.."),
    "blades": ({"d": 12, "m": 32, "h": 14}, "..h..", "m.m.h", ".d.d.", "..dd."),
    "short": ({"d": 12, "m": 33, "h": 14}, "....h", "hm.m.", ".ddd."),
    "mat": ({"d": 32, "m": 33, "h": 14}, "..hhh..", ".hmmmd.", "mmmddd.", "..ddd.."),
    "leaf": ({"d": 18, "m": 28, "h": 19}, "..hh", ".hmd", "mmdd", ".d.."),
    "leaves": ({"d": 18, "m": 28, "h": 19}, "hh..m.", ".md.hh", "..dmd.", "....d."),
    "twig": ({"d": 12, "m": 28, "h": 37}, "....hm", "m..mm.", ".hhdd.", "..d..."),
    "moss": ({"d": 32, "m": 33, "h": 14}, "..mm...", ".hmmdm.", "hmdmmmd", ".ddddd."),
}
GREENS = (
    ((2, 2, "fan"), (14, 0, "mat"), (9, 6, "short"), (20, 9, "blades"),
     (0, 12, "mat"), (12, 14, "fan"), (5, 19, "short"), (17, 21, "short")),
    ((0, 0, "short"), (9, 1, "blades"), (16, 5, "fan"), (2, 9, "mat"),
     (11, 12, "short"), (20, 15, "short"), (4, 19, "blades"), (14, 20, "mat")),
    ((12, 1, "short"), (18, 3, "mat"), (2, 5, "blades"), (7, 10, "short"),
     (17, 13, "fan"), (1, 17, "short"), (10, 20, "mat"), (19, 21, "short")),
    ((2, 1, "mat"), (14, 2, "blades"), (19, 7, "short"), (5, 8, "fan"),
     (11, 13, "mat"), (2, 17, "short"), (18, 18, "blades"), (7, 21, "short")),
)


def grass(v, revised):
    tile = Tile(15)
    scatter(tile, MEADOW, GREENS[v])
    scatter(tile, MEADOW, (
        ((10, 9, "clover"), (19, 14, "short")),
        ((18, 0, "clover"), (2, 5, "bloom")),
        ((14, 7, "clover"), (0, 12, "stone")),
        ((7, 5, "clover"), (20, 13, "short")),
    )[v])
    if revised:
        scatter(tile, MEADOW, (((0, 6, "short"),), ((14, 10, "short"),),
                                ((6, 16, "blades"),), ((14, 9, "short"),))[v])
    return tile


def forest_floor(v, revised):
    tile = Tile(13)
    scatter(tile, FOREST, GREENS[(v + 2) % 4])
    scatter(tile, FOREST, (
        ((9, 2, "twig"), (4, 12, "leaves"), (12, 16, "moss"), (20, 20, "leaf")),
        ((9, 0, "leaves"), (1, 12, "twig"), (18, 13, "leaf"), (11, 19, "moss")),
        ((9, 2, "leaf"), (17, 5, "moss"), (6, 12, "twig"), (14, 18, "leaves")),
        ((5, 4, "leaf"), (0, 15, "leaves"), (13, 15, "twig"), (1, 20, "moss")),
    )[v])
    if revised:
        scatter(tile, FOREST, (((0, 1, "short"),), ((11, 8, "short"),),
                                ((2, 15, "moss"),), ((19, 10, "short"),))[v])
    return tile


DRY = {
    "straw": ({"d": 47, "m": 30, "h": 35}, "h...m.", ".hmh..", "..dd.."),
    "rough": ({"d": 47, "m": 28, "h": 30}, "..hhh..", ".dmmmdd", "dd..dd.", "..dd..."),
    "chip": ({"d": 28, "m": 47, "h": 30}, ".hh.", "hmm.", ".ddd"),
    "twin": ({"d": 28, "m": 47, "h": 30}, "..hh.", "h.mmd", "dmdd."),
    "exposed": ({"d": 47, "m": 28, "h": 30}, "...ddd..", ".ddmmmd.", "ddmmmdd.", ".ddd..hh", "..hh...."),
    "dry_mat": ({"d": 47, "m": 30, "h": 34}, "..hhm..", ".hhmmd.", "mmmddd.", "..ddd.."),
}


def hills(v, revised):
    tile = Tile(29)
    scatter(tile, DRY, (
        ((1, 2, "dry_mat"), (12, 0, "twin"), (15, 5, "exposed"), (6, 8, "straw"),
         (1, 13, "chip"), (10, 16, "rough"), (0, 21, "straw"), (18, 20, "twin")),
        ((8, 0, "exposed"), (0, 6, "rough"), (15, 7, "straw"), (9, 12, "chip"),
         (17, 13, "rough"), (3, 17, "dry_mat"), (11, 20, "straw"), (19, 21, "chip")),
        ((0, 1, "twin"), (8, 3, "straw"), (16, 4, "dry_mat"), (3, 11, "exposed"),
         (17, 11, "twin"), (10, 16, "straw"), (2, 20, "rough"), (16, 20, "dry_mat")),
        ((2, 0, "straw"), (13, 1, "rough"), (3, 7, "chip"), (8, 10, "dry_mat"),
         (19, 8, "twin"), (15, 14, "exposed"), (1, 17, "dry_mat"), (10, 21, "straw")),
    )[v])
    if revised:
        scatter(tile, DRY, (((18, 12, "straw"),), ((5, 2, "straw"),),
                             ((20, 16, "chip"),), ((2, 12, "twin"),))[v])
    return tile


BEACH = {
    "lip": ({"d": 21, "m": 22, "h": 7}, ".....hhh.", "..hhmmmdd", ".hmdddd..", "dd......."),
    "curl": ({"d": 21, "m": 22, "h": 7}, "h......", "mhhh...", ".dmmd..", "...dddd"),
    "shell": ({"d": 39, "m": 21, "h": 7}, ".hhh.", "hmmh.", "hdhmd", ".ddd."),
    "chip": ({"d": 21, "h": 7}, ".hh", "hdd", ".d."),
    "grains": ({"d": 21, "h": 7}, "..hh.", "dd..d", ".h..."),
    "sift": ({"d": 21, "h": 7}, "....dd.", "hhh.d..", "..dd.h."),
}
DUNE = {
    "lip": ({"d": 39, "m": 21, "h": 22}, "....hhh..", ".hhhmmmdd", "hmmdddd..", ".dd......"),
    "curl": ({"d": 39, "m": 21, "h": 22}, "hhh....", "mmmhh..", ".dddmd.", "....ddd"),
    "grains": ({"d": 39, "h": 22}, "..hh.", "dd..d", ".h..."),
    "sift": ({"d": 39, "h": 22}, "....dd.", "hhh.d..", "..dd.h."),
    "scrub": ({"d": 38, "m": 29, "h": 35}, ".h..h..", "..mm.m.", ".mmhd..", "..dddd."),
    "gravel": ({"d": 38, "m": 39, "h": 22}, ".hh...", "mmdd.h", ".d..dd"),
}
SAND_LAYOUTS = (
    ((12, 0, "sift"), (1, 4, "curl"), (13, 8, "lip"), (0, 14, "grains"),
     (8, 15, "curl"), (17, 19, "sift"), (1, 21, "sift")),
    ((3, 0, "sift"), (15, 4, "curl"), (4, 8, "lip"), (16, 11, "grains"),
     (0, 16, "curl"), (9, 18, "sift"), (15, 21, "grains")),
    ((1, 0, "grains"), (10, 2, "curl"), (17, 7, "sift"), (0, 10, "lip"),
     (9, 13, "sift"), (15, 17, "lip"), (1, 20, "grains")),
    ((0, 2, "lip"), (15, 1, "grains"), (8, 7, "curl"), (19, 10, "grains"),
     (1, 14, "sift"), (7, 18, "lip"), (16, 21, "sift")),
)


def sand(v, revised, desert=False):
    tile = Tile(21 if desert else 22)
    palette = DUNE if desert else BEACH
    scatter(tile, palette, SAND_LAYOUTS[(v + int(desert)) % 4])
    extras = (
        (((5, 10, "gravel"),), ((9, 8, "scrub"),), ((15, 10, "gravel"),), ((7, 5, "gravel"),))
        if desert else
        (((18, 3, "shell"),), ((12, 13, "chip"),), ((3, 15, "shell"),), ((1, 8, "chip"),))
    )
    scatter(tile, palette, extras[v])
    if revised:
        scatter(tile, palette, (((18, 13, "grains"),), ((9, 4, "grains"),),
                                 ((7, 22, "grains"),), ((18, 5, "grains"),))[v])
    return tile


MARSH = {
    "pool": ({"d": 28, "m": 32, "s": 13, "g": 42},
             "...dddd...", ".ddmmmdd..", "dmmmggmmd.", ".dmmmmmsmd", "..ddssddd."),
    "seep": ({"d": 47, "m": 32, "s": 13, "g": 10},
             "..dddd", ".dsmm.", "dsmggd", ".dddd."),
    "mud": ({"d": 47, "m": 28, "s": 29}, "....ss.", ".ddmmmd", "dmmdddd", ".dd..s."),
    "reed": ({"d": 28, "m": 13, "h": 34}, ".h...h.", ".m.h.m.", "..mmmd.", "..dddd."),
    "reedbed": ({"d": 28, "m": 13, "h": 34}, "....h...", "h.h.m..h", ".mmdm.m.", "..mmmmdd", "...dd..."),
    "moss": ({"d": 28, "m": 33, "h": 14}, "..hhh.", ".hmmd.", "hmmdmd", ".ddd.."),
}


def swamp(v, revised):
    tile = Tile(47)
    scatter(tile, MARSH, (
        ((0, 0, "reed"), (12, 2, "mud"), (3, 8, "pool"), (18, 10, "seep"),
         (12, 15, "reedbed"), (1, 19, "mud"), (17, 20, "moss")),
        ((0, 4, "seep"), (8, 1, "moss"), (13, 7, "pool"), (1, 10, "reedbed"),
         (8, 16, "mud"), (18, 19, "reed"), (0, 20, "mud")),
        ((0, 1, "mud"), (11, 2, "reedbed"), (2, 8, "moss"), (13, 11, "mud"),
         (1, 14, "pool"), (17, 19, "seep"), (8, 21, "reed")),
        ((1, 0, "moss"), (9, 2, "pool"), (1, 8, "seep"), (18, 9, "reed"),
         (6, 12, "mud"), (14, 16, "moss"), (0, 19, "reedbed"), (17, 20, "mud")),
    )[v])
    if revised:
        for x, y in (((5, 9), (14, 4)), ((15, 9), (4, 14)),
                     ((4, 15), (15, 14)), ((10, 4), (8, 14)))[v]:
            tile.bar(28, x, y, 2)
    return tile

# The stones in each course project over the left and right edges in matching places.
# The first course also wraps vertically. Interiors have independent joints and chips.
COURSES = (
    ((-3, 6, 0), (4, 5, 1), (10, 5, 0), (16, 5, 1)),
    ((-2, 5, 1), (4, 6, 0), (11, 6, 1), (18, 4, 0)),
    ((-4, 6, 0), (3, 4, 1), (8, 7, 0), (16, 4, 1)),
    ((-1, 5, 1), (5, 5, 1), (11, 5, 0), (17, 5, 0)),
)
JOINT_SHIFTS = ((0, 0, 0, 0), (0, 1, 0, -1), (0, -1, 1, 0), (0, 0, -1, 1))


def cobble(tile, x, y, width, shape, ramp, wear, revised):
    shade, face, highlight = ramp
    # These silhouettes have separate bottom bevels and offset shoulders.
    rows = ((1, width - 2), (0, width - 1), (0, width), (0, width), (1, width - 1),
            (2, width - 3)) if shape == 0 else (
                (2, width - 1), (1, width), (0, width), (0, width), (1, width), (2, width - 1))
    for dy, (left, right) in enumerate(rows):
        for dx in range(left, right):
            color = face
            if dy == 5 or (dy >= 3 and dx == right - 1):
                color = shade
            elif (dy == 0 and dx < right - 1) or (dy == 1 and dx == left):
                color = highlight
            if wear and dy == 1 and dx == left + 1:
                color = face
            if revised and wear and dy == 3 and dx == right - 2:
                color = shade
            tile.dot(color, (x + dx) % 24, (y + dy) % 24)
    if revised and wear and width > 4:
        tile.dot(face, (x + 2) % 24, (y + 4) % 24)


def paving(v, revised, square=False):
    gap = 30 if square else 29
    ramps = ((43, 6, 7), (5, 43, 6), (29, 30, 6)) if square else (
        (47, 30, 22), (47, 29, 30), (29, 30, 43))
    finishes = ((0, 1, 0, 0), (0, 0, 1, 2), (0, 2, 0, 1), (0, 0, 1, 0))
    tile = Tile(gap)
    for row, stones in enumerate(COURSES):
        for col, (x, width, shape) in enumerate(stones):
            crosses = row == 0 or col == 0
            shift = 0 if crosses else JOINT_SHIFTS[(v + row) % 4][col]
            # Anchor the stones that straddle a seam. Local stones may settle by a pixel.
            y = -2 + row * 6 + (0 if crosses else ((v + row + col) % 3 == 0))
            tone = finishes[(row + (0 if crosses else v)) % 4][col]
            if revised and (crosses or shift <= 0):
                width += 1
            if revised and row == 2 and col == 2 and v == (3 if square else 1):
                scatter(tile, {"socket": ({"s": 29, "m": 47, "h": 30}, ".ss...", "smmms.", "smms.h", ".sshh.")},
                        ((x + shift, y + 1, "socket"),))
            else:
                cobble(tile, x + shift, y, width, shape, ramps[tone], (row + col + v) % 3 == 0 and not crosses, revised)
    if revised:
        x, y = ((13, 9), (5, 16), (16, 7), (8, 15))[v]
        tile.bar(35 if square else 34, x, y, 2)
        tile.dot(15 if square else 28, x + 1, y + 1)
    return tile


# Faults and strata are groups of pixels within several overlapping rock faces.
CLIFF = {
    "shelf": ({"d": 40, "m": 41, "l": 42, "h": 5, "s": 4},
              ".....hh.", "...hhlls", ".hhlldss", "hlssdmss", "ssmdmss.", "mmdss...", ".dd....."),
    "face": ({"d": 40, "m": 41, "l": 42, "s": 4},
             ".....lll..", "...llsssl.", ".llmsssmm.", "lssmdmmmm.", "ssmddmmd..", "mddmmd....", "dd........"),
    "fault": ({"d": 40, "m": 41, "l": 4, "s": 42}, "..mmms", ".mddsl", "mdsll.", ".sll..", "llm..."),
    "chip": ({"d": 41, "h": 42, "m": 4}, ".hh.", "hmmd", ".dd."),
}

ROCK_PLANES = (
    (((2, 3), (5, 2), (9, 2), (11, 4), (10, 7), (14, 8), (13, 11), (8, 13), (3, 12), (1, 9)),
     ((11, 15), (15, 12), (18, 10), (22, 10), (21, 14), (20, 17), (18, 20), (13, 20), (11, 18))),
    (((3, 6), (6, 3), (10, 2), (13, 3), (12, 6), (9, 8), (8, 11), (3, 13), (1, 11)),
     ((8, 17), (12, 15), (15, 11), (20, 10), (22, 13), (20, 16), (15, 20), (12, 21), (8, 20))),
    (((4, 5), (8, 2), (13, 2), (16, 4), (16, 6), (13, 8), (10, 8), (8, 12), (4, 14), (2, 10)),
     ((8, 16), (12, 15), (15, 12), (17, 12), (20, 9), (22, 11), (21, 16), (18, 19), (12, 21), (10, 20))),
    (((3, 5), (7, 3), (10, 3), (12, 5), (12, 8), (8, 8), (7, 13), (4, 13), (1, 10)),
     ((5, 19), (9, 15), (12, 14), (14, 10), (19, 10), (21, 13), (19, 17), (16, 17), (13, 20), (9, 21))),
)

def mountain(v, revised):
    tile = Tile(3)
    if revised:
        for plane in ROCK_PLANES[v]:
            tile.poly(41, plane)
            tile.line(4, *plane[:4])
            tile.line(40, *plane[-4:])
    # The two faces that cross opposite sides share their edge profile on all four cells.
    scatter(tile, CLIFF, ((-3, 10, "shelf"), (21, 10, "shelf"),
                          (11, -4, "face"), (11, 20, "face")))
    layouts = (
        ((8, 3, "shelf"), (14, 10, "face"), (3, 15, "face"), (18, 19, "chip"), (1, 3, "fault")),
        ((2, 2, "face"), (14, 5, "face"), (8, 12, "shelf"), (17, 16, "fault"), (2, 20, "chip")),
        ((11, 3, "fault"), (4, 7, "shelf"), (14, 12, "face"), (1, 18, "face"), (19, 4, "chip")),
        ((14, 2, "shelf"), (3, 4, "face"), (10, 11, "face"), (6, 17, "shelf"), (17, 17, "chip")),
    )
    scatter(tile, CLIFF, layouts[v])
    tile.line(41, *(((4, 2), (6, 2), (8, 1), (10, 1)),
                    ((16, 14), (20, 12), (23, 12)),
                    ((0, 4), (3, 3), (6, 3), (9, 1)),
                    ((2, 20), (4, 19), (6, 19), (8, 18)))[v])
    if revised:
        tile.line(4, *(((7, 11), (10, 10), (12, 10), (14, 9)),
                       ((2, 14), (3, 16), (2, 17), (2, 18)),
                       ((5, 17), (8, 16), (10, 16), (11, 15)),
                       ((10, 8), (13, 7), (16, 7), (18, 6)))[v])
        tile.line(40, *(((8, 12), (11, 11), (12, 11), (14, 10)),
                        ((3, 14), (4, 16), (3, 18)),
                        ((6, 18), (8, 17), (10, 17), (12, 16)),
                        ((11, 9), (14, 8), (16, 8), (18, 7)))[v])
        tile.line(3, *(((6, 4), (8, 6), (7, 8), (9, 11)),
                       ((9, 3), (10, 5), (8, 7), (6, 8)),
                       ((8, 3), (10, 4), (11, 6), (10, 9)),
                       ((5, 5), (6, 7), (5, 9), (7, 10)))[v])
    return tile


RIPPLE_SHAPES = {
    "shoal": (".....hhmm", "..hhhmmdd", "mmmmmddd.", ".ddd....."),
    "wave": ("...hh....", ".mhmmhmm.", "mmd..mdd.", "dd......."),
    "tip": ("..hhm", "mmmd.", ".dd.."),
    "eddy": (".mmm...", "mm.hhm.", "....mdd", "..ddd.."),
    "drift": ("...mmm..", ".mmmmmd.", "mdddddd."),
    "spark": ("..h.", ".hhm", "..d."),
}
RIPPLE_LAYOUTS = (
    ((0, 2, "tip"), (11, 3, "shoal"), (2, 9, "wave"), (17, 12, "eddy"),
     (8, 16, "drift"), (1, 20, "eddy"), (18, 21, "tip")),
    ((10, 0, "drift"), (1, 5, "shoal"), (15, 7, "wave"), (3, 11, "tip"),
     (11, 14, "eddy"), (0, 18, "drift"), (16, 21, "tip")),
    ((0, 1, "drift"), (13, 3, "eddy"), (4, 7, "wave"), (18, 10, "tip"),
     (1, 15, "eddy"), (10, 17, "shoal"), (2, 21, "tip")),
    ((3, 0, "eddy"), (14, 6, "shoal"), (1, 9, "wave"), (12, 13, "tip"),
     (0, 17, "shoal"), (15, 17, "drift"), (12, 21, "tip")),
)
WATER_COLORS = {
    "deep_water": (8, 40, 44, 45, 10),
    "water": (45, 9, 10, 11, 43),
    "bog_water": (32, 12, 13, 33, 10),
    "ford": (10, 45, 11, 43, 6),
}
BANK = {
    "gravel": ({"d": 45, "m": 42, "h": 5}, ".hh..m.", "hmmd.mh", ".dd.mmd", ".....d."),
    "pebble": ({"d": 45, "m": 42, "h": 5}, ".hh.", "mmmd", ".dd."),
    "submerged": ({"d": 45, "m": 42, "h": 5}, "..mmm.", ".mhhmd", "hmmmdd", ".ddd.."),
}
SCUM = {
    "pad": ({"d": 12, "m": 33, "s": 14, "h": 35}, "..sss..", ".hsssm.", "hsmss..", "mmssmmd", ".mddd.."),
    "film": ({"d": 12, "m": 33, "s": 14}, "..sss...", "mmmsmm..", ".mdddms.", ".....mdd"),
}


def water(name, v, revised):
    base, dark, mid, crest, spark = WATER_COLORS[name]
    tile = Tile(base)
    if revised:
        depths = (
            ((2, 12), (5, 10), (9, 11), (10, 13), (7, 15), (3, 15)),
            ((13, 12), (16, 11), (20, 12), (22, 14), (19, 16), (14, 16)),
            ((10, 4), (13, 3), (19, 4), (22, 6), (18, 8), (15, 6), (12, 6)),
            ((4, 6), (8, 5), (11, 6), (13, 8), (10, 10), (6, 9), (2, 9)),
        )
        tile.poly(mid if name != "ford" else dark, depths[v])
    if name == "ford":
        scatter(tile, BANK, (
            ((2, 2, "gravel"), (9, 11, "submerged"), (16, 18, "gravel"), (2, 19, "pebble")),
            ((3, 2, "pebble"), (17, 3, "gravel"), (5, 14, "gravel"), (17, 16, "submerged")),
            ((15, 0, "pebble"), (1, 5, "submerged"), (13, 12, "gravel"), (4, 19, "gravel")),
            ((0, 6, "pebble"), (16, 2, "gravel"), (3, 13, "gravel"), (11, 19, "submerged")),
        )[v])
    for x, y, mark in RIPPLE_LAYOUTS[(v + (name == "deep_water")) % 4]:
        tile.stamp(x, y, {"d": dark, "m": mid, "h": crest}, *RIPPLE_SHAPES[mark])
    if name == "bog_water":
        scatter(tile, SCUM, (
            ((8, 8, "pad"), (14, 18, "film")),
            ((10, 4, "film"), (1, 15, "film")),
            ((9, 11, "film"), (16, 20, "film")),
            ((10, 3, "pad"), (10, 17, "film")),
        )[v])
    if revised:
        x, y = ((9, 5), (15, 4), (9, 12), (12, 10))[v]
        if name in ("water", "ford") and v % 2 == 0:
            tile.stamp(x, y, {"h": spark, "m": crest, "d": mid}, *RIPPLE_SHAPES["spark"])
        else:
            tile.stamp(x, y, {"h": crest if name != "bog_water" else 10, "m": mid, "d": dark}, "..hh", "mmdd")
        tile.bar(mid, (x + 8) % 21, (y + 12) % 22, 3)
    return tile


def bridge(v, revised):
    tile = Tile(36)
    plank_rows = ((0, 5), (5, 6), (11, 7), (18, 6))
    joints = ((4, 18, 9, 15), (10, 4, 17, 7), (16, 8, 4, 18), (7, 15, 11, 4))
    grain = ((2, 12, 17, 7), (15, 8, 2, 13), (8, 14, 12, 2), (13, 3, 16, 10))
    for row, (y, height) in enumerate(plank_rows):
        tile.rect(20, 0, y, 24, height - 1)
        tile.bar(39, 0, y, 24)
        tile.bar(38, 0, y + height - 2, 24)
        joint = joints[v][row]
        gx = grain[v][row]
        tile.line(37, (joint, y + 1), (joint, y + height - 2))
        tile.dot(38, joint, y)
        tile.dot(39, joint + 1, y + 1)
        tile.bar(38, gx, y + 2, 5)
        tile.bar(39, gx + 1, y + 1, 3)
        tile.dot(47, joint - 2, y + 1)
        tile.dot(36, joint - 2, y + 2)
        tile.dot(36, joint + 2, y + 2)
        if revised:
            # Smooth boot-polish in the centre, with a short grain split to either side.
            tile.bar(39, 10 + (row + v) % 3, y + 2, 4)
            tile.bar(38, 2 if row % 2 else 19, y + height - 3, 3)
            tile.dot(29, joint + 2, y + 1)
            kx = (gx + 7) % 19
            tile.stamp(kx, y + 2, {"h": 39, "m": 38, "d": 37}, ".hh..", "mdmmm")
    return tile


DRAW = {
    "road": road, "grass": grass, "forest_floor": forest_floor, "hills": hills,
    "sand": sand, "desert_sand": lambda v, r: sand(v, r, desert=True), "swamp": swamp,
    "street": paving, "town_floor": lambda v, r: paving(v, r, square=True), "mountain": mountain,
    "bridge": bridge,
}
for water_name in WATER_COLORS:
    DRAW[water_name] = lambda v, r, name=water_name: water(name, v, r)
