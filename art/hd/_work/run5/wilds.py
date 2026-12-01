"""Hand-placed grass, forest and hillside clusters."""

CLOVER = (14, 34, 35, 16, 6, 7, 15)
EARTH = (14, 28, 18, 37, 19, 38, 29)
STONE = (14, 34, 28, 47, 29, 30, 42, 43)
FLOWER = (14, 34, 35, 6, 7, 26, 27)
MUSHROOM = (13, 33, 29, 30, 6, 7, 47, 34)
LITTER = (13, 32, 18, 37, 19, 38, 20, 21, 14, 34, 26)
TOADSTOOL = (32, 12, 29, 30, 23, 24, 25, 7, 6, 38)
CONE = (32, 18, 37, 19, 38, 20, 33, 14, 34)
ROCK = (47, 41, 4, 42, 5, 29, 28)
DRY = (28, 47, 30, 20, 29, 35)

LEAVES = """
    .21..
    32021
    .0232
    ..10.
"""
BLOOM = """
    .4.
    4.5
    .4.
    .1.
"""
CLOVER_PATCH = (
    [(5, 7, CLOVER, LEAVES), (10, 9, CLOVER, LEAVES), (8, 5, CLOVER, BLOOM),
     (6, 11, CLOVER, "12")],
    [(14, 13, CLOVER, LEAVES), (17, 16, CLOVER, "212\n020"), (16, 12, CLOVER, "45\n.1")],
    [(5, 13, CLOVER, LEAVES), (10, 15, CLOVER, LEAVES), (12, 12, CLOVER, "21.\n032\n.10"),
     (6, 11, CLOVER, BLOOM), (13, 15, CLOVER, BLOOM)],
    [(13, 4, CLOVER, "21.21\n.0232\n.210."), (15, 7, CLOVER, LEAVES),
     (16, 9, CLOVER, "45\n10"), (13, 11, CLOVER, "21")],
)

MOLEHILL = (
    [(4, 6, EARTH, """
        ...44...
        ..4544..
        .435332.
        04333220
        .023222.
        ..0100..
    """)],
    [(13, 12, EARTH, """
        ..45....
        .4534...
        4333432.
        .3324320
        ..22200.
    """)],
    [(5, 12, EARTH, """
        .....544....
        ...454344...
        ..54333342..
        .443344322..
        64343232320.
        .02332222200
        ...001000...
    """)],
    [(12, 4, EARTH, """
        ..45....
        .5434...
        .43432..
        4334320.
        .043322.
        ..233220
        ...020..
    """)],
)

STONE_NUB = """
    .55.
    5442
    .301
"""
STONE_SLIVER = """
    .6.
    642
    .30
"""
GRASS_PEBBLES = (
    [(5, 6, STONE, STONE_NUB), (10, 10, STONE, "53\n20"), (7, 11, STONE, "1")],
    [(13, 11, STONE, STONE_SLIVER), (16, 13, STONE, STONE_NUB),
     (14, 15, STONE, "40"), (20, 16, STONE, "1")],
    [(4, 15, STONE, "42\n.1"), (8, 14, STONE, """
        ..65.
        .6542
        15530
        .023.
    """), (14, 16, STONE, "51"), (6, 17, STONE, "10")],
    [(13, 5, STONE, "43\n.0"), (14, 9, STONE, STONE_SLIVER),
     (17, 12, STONE, "54\n01"), (11, 11, STONE, "1")],
)

DAISY = "43\n.5\n.1"
BUTTERCUP = "6.\n56\n1."
DAISY_SPECKS = (
    [(6, 7, FLOWER, DAISY), (9, 9, FLOWER, "3\n1"), (12, 8, FLOWER, BUTTERCUP)],
    [(14, 13, FLOWER, BUTTERCUP), (17, 15, FLOWER, "6\n2"), (19, 13, FLOWER, BUTTERCUP)],
    [(5, 14, FLOWER, DAISY), (9, 16, FLOWER, DAISY), (12, 14, FLOWER, "3\n1"),
     (7, 18, FLOWER, "6\n2")],
    [(15, 5, FLOWER, DAISY), (13, 8, FLOWER, "3\n2"), (16, 10, FLOWER, "34\n.1")],
)

MINI_CAP = "43\n.6"
CAP = ".4.\n453\n.30"
TALL_CAP = "44.\n453\n.20\n.6."
FAIRY_RING = (
    [(4, 10, MUSHROOM, MINI_CAP), (6, 7, MUSHROOM, CAP), (10, 6, MUSHROOM, MINI_CAP),
     (14, 7, MUSHROOM, CAP), (16, 10, MUSHROOM, MINI_CAP), (13, 13, MUSHROOM, TALL_CAP),
     (8, 14, MUSHROOM, MINI_CAP)],
    [(12, 11, MUSHROOM, CAP), (16, 12, MUSHROOM, MINI_CAP), (18, 14, MUSHROOM, TALL_CAP),
     (17, 18, MUSHROOM, CAP), (13, 19, MUSHROOM, MINI_CAP)],
    [(4, 17, MUSHROOM, MINI_CAP), (6, 14, MUSHROOM, TALL_CAP), (10, 13, MUSHROOM, MINI_CAP),
     (13, 14, MUSHROOM, CAP), (16, 16, MUSHROOM, MINI_CAP)],
    [(12, 5, MUSHROOM, MINI_CAP), (15, 4, MUSHROOM, CAP), (18, 6, MUSHROOM, MINI_CAP),
     (16, 8, MUSHROOM, CAP), (12, 9, MUSHROOM, TALL_CAP), (10, 7, MUSHROOM, MINI_CAP)],
)

AMBER_LEAF = ".65\n664\n.4."
DRY_LEAF = "45.\n.43"
GREEN_LEAF = ".98\n88."
LEAF_FLECK = "64"
FALLEN_LEAVES = (
    [(5, 7, LITTER, AMBER_LEAF), (9, 9, LITTER, DRY_LEAF), (12, 10, LITTER, GREEN_LEAF),
     (6, 11, LITTER, LEAF_FLECK), (10, 6, LITTER, "5")],
    [(13, 12, LITTER, "a5\n.4"), (17, 13, LITTER, ".6.\n575\n.4."), (15, 16, LITTER, DRY_LEAF),
     (19, 17, LITTER, LEAF_FLECK), (17, 19, LITTER, "98")],
    [(4, 15, LITTER, DRY_LEAF), (7, 15, LITTER, "66\n.5"), (10, 14, LITTER, AMBER_LEAF),
     (8, 18, LITTER, GREEN_LEAF), (13, 16, LITTER, LEAF_FLECK), (15, 17, LITTER, "4"),
     (11, 19, LITTER, "54")],
    [(12, 6, LITTER, GREEN_LEAF), (15, 5, LITTER, ".a4\n65.\n4.."),
     (15, 9, LITTER, DRY_LEAF), (19, 10, LITTER, "54"), (13, 11, LITTER, "55\n.4")],
)

TWIGS = (
    [(5, 7, LITTER, """
        4...3....
        .4...4...
        ..54.4...
        ...25445.
        ......245
        ........3
    """), (8, 11, LITTER, "4\n3")],
    [(13, 12, LITTER, """
        ......5
        .....4.
        .3..52.
        ..444..
        .52....
        42.....
    """), (15, 19, LITTER, ".54\n4..")],
    [(3, 13, LITTER, """
        ..4......34....
        ...4...342.....
        ...45245.......
        .454223245.....
        42.......2445..
        ............244
        .............2.
    """)],
    [(12, 4, LITTER, """
        .4.......
        ..43..4..
        ...452...
        ....244..
        .....245.
        .....3.24
        ....4...3
        ...3.....
    """), (12, 9, LITTER, "4\n.3")],
)

RED_CAP = """
    ..65..
    .6755.
    655754
    .4444.
    ..30..
    ..201.
"""
UMBER_CAP = ".9.\n994\n.20\n.0."
CREAM_CAP = ".8.\n832\n.20\n.0."
TOADSTOOLS = (
    [(6, 7, TOADSTOOL, RED_CAP), (12, 10, TOADSTOOL, UMBER_CAP)],
    [(16, 12, TOADSTOOL, RED_CAP), (12, 15, TOADSTOOL, CREAM_CAP)],
    [(4, 15, TOADSTOOL, UMBER_CAP), (8, 12, TOADSTOOL, """
        ..665..
        .67575.
        6555554
        .44444.
        ...30..
        ...201.
    """), (14, 15, TOADSTOOL, CREAM_CAP)],
    [(12, 4, TOADSTOOL, ".65.\n6755\n.44.\n.30.\n.201"),
     (17, 6, TOADSTOOL, UMBER_CAP), (15, 9, TOADSTOOL, UMBER_CAP)],
)

PINE_CONE = ".43..\n4352.\n.5432\n.3421\n..210"
SHORT_CONE = ".4.\n432\n.21"
PINECONES = (
    [(5, 8, CONE, ".7..7\n..67.\n676.."), (8, 9, CONE, PINE_CONE),
     (13, 11, CONE, SHORT_CONE), (9, 14, CONE, "67")],
    [(14, 13, CONE, SHORT_CONE), (16, 15, CONE, ".44..\n43532\n.2310"),
     (13, 18, CONE, "67...\n..776\n..6.."), (19, 13, CONE, "7\n.6")],
    [(4, 15, CONE, SHORT_CONE), (9, 13, CONE, PINE_CONE), (13, 16, CONE, SHORT_CONE),
     (6, 18, CONE, "76...7\n..676."), (16, 15, CONE, "67")],
    [(13, 5, CONE, ".4..\n453.\n.432\n..21"), (16, 9, CONE, SHORT_CONE),
     (12, 10, CONE, "..7\n.6.\n7.."), (19, 5, CONE, ".7\n6.")],
)

SCREE_CHIP = ".3.\n321\n.20"
SCREE_SHARD = "..3\n.32\n352\n.21"
SCREE = (
    [(5, 8, ROCK, SCREE_CHIP), (9, 7, ROCK, SCREE_SHARD), (12, 12, ROCK, "32\n.1"),
     (7, 13, ROCK, "5")],
    [(13, 11, ROCK, "3.\n21"), (16, 13, ROCK, """
        ..3..
        .334.
        32221
        .2110
    """), (14, 16, ROCK, SCREE_CHIP), (20, 18, ROCK, "2")],
    [(4, 17, ROCK, "35"), (6, 13, ROCK, """
        ..43.
        .3321
        3221.
        .210.
    """), (11, 16, ROCK, SCREE_SHARD), (14, 15, ROCK, "32\n.1"),
     (8, 19, ROCK, "2"), (15, 19, ROCK, "5")],
    [(12, 5, ROCK, SCREE_SHARD), (16, 7, ROCK, SCREE_CHIP),
     (15, 11, ROCK, "35\n.1"), (18, 10, ROCK, "2")],
)

DRY_CRACK = (
    [(4, 7, DRY, """
        .......2.3..
        ....3..3.2..
        ....23131...
        .1....34....
        ..01.100.11.
        ....0...0...
        .....2...02.
    """)],
    [(13, 10, DRY, """
        ...3....
        .3..2...
        ..23..2.
        ..1333..
        ..00....
        .10.....
        ...02...
        ..0.01..
        .1....1.
    """)],
    [(4, 12, DRY, """
        .......3.......
        .....3..2...2.3
        ......3.0....3.
        .......0....3..
        110...00..13...
        ...00012201....
        .....2...0.....
        ..........10...
        ...........2...
    """)],
    [(11, 4, DRY, """
        ..2.......
        ...3.3....
        ..3.33....
        ...30.....
        ...01..1..
        ..0..00...
        ..01...0..
        .0.2....12
        1.........
    """)],
)
