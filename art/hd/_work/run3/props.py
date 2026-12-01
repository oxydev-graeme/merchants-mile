from pixels import *


def market():
    s = Sprite("market_stall")
    s.shadow(3,29,47,35)
    beam(s,4,12,7,35)
    beam(s,39,12,42,34)
    s.box(DARKWOOD,7,19,39,26)
    # Produce is arranged in three shallow bins along the counter.
    for x in (5,17,29):
        s.shape(PEAT,(x,26),(x+3,20),(x+13,20),(x+12,26))
        s.path(TAN,(x+3,20),(x+13,20))
    for x,y in ((8,22),(12,21),(14,23)):
        s.shape(JUN,(x-1,y+1),(x,y-1),(x+2,y-1),(x+3,y+2),(x+1,y+3))
        s.path(LEAF,(x,y),(x+1,y-1),(x+2,y))
        s.path(OLIVE,(x,y+1),(x+2,y+2))
    for x,y in ((20,22),(24,21),(27,23)):
        s.oval(OXIDE,x-1,y-1,x+2,y+2)
        s.box(MADDER,x,y,x+1,y+1)
        s.dots(CLAY,(x,y))
    for x,y in ((32,23),(35,22),(38,23)):
        s.shape(HIDE,(x-2,y+2),(x-2,y),(x,y-2),(x+2,y-2),(x+3,y),(x+2,y+2))
        s.path(GOLD,(x-1,y),(x,y-1),(x+2,y-1))
        s.dots(WHEAT,(x+1,y))
    s.box(PEAT,4,25,42,33)
    s.box(MIDWOOD,6,27,40,32)
    s.path(WHEAT,(4,25),(42,25))
    s.path(HIDE,(5,26),(42,26))
    for x in (10,17,25,33):
        s.path(PEAT,(x,27),(x,32))
        s.path(BARK,(x+1,28),(x+1,31))
    s.shape(OXIDE,(8,26),(14,26),(13,32),(8,33))
    s.box(CHAFF,9,26,10,31)
    s.box(CLAY,11,26,12,31)
    # A spare apple crate in front, and tensioned awning above.
    s.shape(PEAT,(34,29),(38,27),(46,27),(47,29),(47,35),(34,35))
    s.box(HIDE,35,30,44,34)
    s.path(TAN,(35,29),(38,28),(46,28))
    s.path(WALNUT,(35,34),(43,30))
    s.path(MIDWOOD,(45,30),(45,34))
    s.shape(OXIDE,(0,13),(5,2),(10,0),(37,0),(42,2),(47,13),(47,16),(0,16))
    for i, (a,b,l,r) in enumerate(((7,13,1,9),(13,20,9,19),(20,27,19,28),
                                      (27,34,28,38),(34,40,38,46))):
        red = i % 2 == 0
        s.shape(MADDER if red else CHAFF,(a,1),(b,1),(r,14),(l,14))
        s.shape(CLAY if red else LINEN,(a,1),(b,1),(b+2,5),(max(l,a-3),5))
        s.shape(OXIDE if red else HIDE,(l,13),(r,13),(r,16),(r-2,18),(l+2,18),(l,16))
        s.path(CLAY if red else WHEAT,(l+1,14),(r-1,14))
    s.path(PEAT,(2,17),(5,21))
    s.path(TAN,(3,19),(5,21))
    s.path(WHEAT,(15,7),(17,7),(18,10))
    s.path(APRICOT,(21,8),(25,8),(26,10))
    s.path(WHEAT,(29,8),(32,8),(34,10))
    s.path(BARK,(24,27),(24,32))
    s.path(HIDE,(38,32),(41,32))
    return s


def notice_board():
    s = Sprite("notice_board")
    s.shadow(3,26,22,29)
    beam(s,4,4,7,29)
    beam(s,17,3,20,29)
    s.box(PEAT,2,7,22,22)
    s.box(MIDWOOD,3,8,21,20)
    s.path(BARK,(3,14),(21,14))
    s.path(TAN,(3,21),(21,21))
    s.shape(PEAT,(0,6),(3,2),(19,2),(23,5),(23,8),(0,8))
    s.shape(BARK,(1,6),(4,3),(19,3),(22,6))
    s.path(TAN,(3,5),(5,3),(14,3))
    # Left proclamation, curled corner, and portrait on the wanted poster.
    s.shape(TAN,(4,9),(11,9),(11,19),(10,20),(4,20))
    s.shape(LINEN,(4,9),(10,9),(10,18),(8,19),(4,19))
    s.path(PUTTY,(5,12),(9,12))
    s.path(FLINT,(5,14),(8,14))
    s.path(PUTTY,(5,16),(9,16))
    s.dots(OXIDE,(7,10))
    s.shape(WHEAT,(13,10),(20,9),(20,18),(14,19))
    s.path(PEAT,(14,11),(18,11))
    s.box(RUSSET,15,13,18,16)
    s.box(WALNUT,16,13,17,14)
    s.path(MIDWOOD,(15,16),(16,15),(17,15),(18,16))
    s.path(HIDE,(15,17),(19,17))
    s.path(CHAFF,(4,18),(6,18),(7,19))
    s.dots(CLAY,(17,10))
    return s


def well():
    s = Sprite("well")
    s.shadow(2,19,23,23)
    s.oval(LOAM,0,12,22,23)
    s.shape(PUTTY,(1,17),(20,17),(21,20),(19,22),(4,23),(1,21))
    s.path(FAWN,(2,19),(4,21),(9,21))
    s.path(FAWN,(11,21),(16,20))
    s.path(LOAM,(6,21),(7,23))
    s.path(LOAM,(14,19),(15,22))
    s.oval(CHALK,0,12,22,19)
    s.oval(OFF,3,13,19,17)
    s.path(EST,(4,16),(7,17),(15,17))
    s.path(SLATE2,(1,15),(5,13),(16,13),(20,15))
    s.path(FAWN,(2,17),(5,18),(16,18),(20,17))
    beam(s,3,6,5,15)
    beam(s,17,6,19,15)
    s.path(PEAT,(6,10),(17,10))
    s.path(TAN,(7,9),(16,9))
    s.path(WHEAT,(11,9),(11,16))
    s.path(BARK,(12,10),(12,15))
    hip(s,0,8,23,5,15,0,CEDAR,phase=8)
    s.path(CHAFF,(6,1),(12,1))
    s.shape(PEAT,(15,18),(17,16),(21,16),(23,18),(22,22),(20,23),(17,23))
    s.path(IRON,(16,18),(17,16),(20,16),(22,18))
    s.box(BARK,17,19,21,21)
    s.path(TAN,(17,18),(21,18))
    s.path(SLATE1,(17,21),(22,21))
    s.path(WHEAT,(18,19),(18,20))
    s.path(OLIVE,(7,22),(9,22))
    s.path(LOAM,(10,19),(10,20))
    return s


def lamp_post():
    s = Sprite("lamp_post")
    s.shadow(2,24,8,26)
    s.shape(INK,(0,26),(1,24),(2,24),(2,22),(3,21),(3,11),
            (2,11),(2,10),(1,10),(0,5),(2,3),(3,3),(3,1),(4,0),
            (5,1),(5,3),(6,3),(8,5),(7,10),(6,10),(6,11),(5,11),
            (5,21),(6,22),(6,24),(7,24),(8,26))
    s.path(SLATE2,(1,5),(3,3),(5,3))
    s.box(SLATE1,2,5,6,5)
    s.shape(GOLD,(1,6),(7,6),(6,9),(2,9))
    s.box(LINEN,2,6,3,8)
    s.box(AMBER,5,6,6,8)
    s.path(HIDE,(4,6),(4,9))
    s.path(IRON,(3,11),(5,11))
    s.path(SLATE2,(3,12),(3,21),(2,23))
    s.dots(IRON,(3,16),(3,17))
    s.path(SLATE1,(4,13),(4,23))
    s.path(IRON,(2,23),(5,23))
    s.path(SLATE1,(1,25),(7,25))
    s.path(SLATE2,(1,25),(3,25))
    s.path(PEWTER,(2,4),(3,4))
    s.path(SLATE1,(2,10),(6,10))
    return s


def toll_booth():
    s = Sprite("toll_booth")
    s.shadow(3,24,23,29)
    s.box(PEAT,2,10,20,27)
    s.box(BARK,3,11,19,26)
    for x in (3,8,13,18):
        s.path(HIDE,(x,13),(x,26))
        s.path(WALNUT,(x+2,12),(x+2,26))
    plinth(s,2,25,20,29,phase=3)
    hip(s,0,11,23,4,15,4,SLATE,phase=2)
    s.box(PEAT,4,14,16,21)
    s.box(INK,6,15,14,20)
    s.box(MIDWOOD,5,14,10,20)
    s.path(TAN,(5,14),(10,14))
    s.path(BARK,(7,15),(7,19))
    s.path(IRON,(5,18),(6,18))
    s.box(PEAT,3,21,17,23)
    s.path(WHEAT,(3,21),(17,21))
    s.box(DARKWOOD,11,18,15,21)
    s.box(AMBER,11,18,14,19)
    s.path(WALNUT,(12,18),(13,18))
    s.path(WALNUT,(19,8),(14,28),width=3)
    s.path(LINEN,(19,9),(14,27),width=2)
    s.path(OXIDE,(19,9),(18,11),width=2)
    s.path(MADDER,(17,15),(16,17),width=2)
    s.path(OXIDE,(16,21),(15,23),width=2)
    s.path(MIDWOOD,(14,27),(14,28),width=2)
    s.path(TAN,(5,24),(8,24))
    s.path(WALNUT,(17,23),(17,25))
    return s


def barrel():
    s = Sprite("barrel")
    s.shadow(2,13,14,17)
    s.shape(PEAT,(1,4),(3,1),(10,0),(13,3),(14,7),(14,11),
            (12,15),(10,17),(4,17),(2,15),(0,11),(0,7))
    s.shape(MIDWOOD,(1,5),(12,4),(13,8),(13,11),(11,15),(10,16),
            (4,16),(2,14),(1,11))
    s.shape(HIDE,(2,5),(10,5),(11,9),(10,14),(8,16),(4,16),(2,13),(1,9))
    s.path(TAN,(3,5),(2,8),(2,11),(4,15))
    s.path(BARK,(6,5),(5,9),(6,15))
    s.path(BARK,(9,5),(10,9),(9,15))
    s.path(WALNUT,(11,5),(12,9),(11,15))
    s.oval(HIDE,2,1,12,5)
    s.oval(MIDWOOD,3,2,11,4)
    s.path(WHEAT,(3,3),(4,2),(9,2))
    s.path(TAN,(4,4),(9,4))
    s.path(WALNUT,(7,3),(9,3))
    for y in (6,12):
        s.path(GUN,(1,y),(4,y+1),(10,y+1),(13,y),width=2)
        s.path(SLATE2,(1,y),(4,y+1),(6,y+1))
        s.path(IRON,(7,y+1),(9,y+1))
    s.path(RUSSET,(7,9),(7,11))
    s.path(TAN,(4,9),(4,11))
    s.dots(PEWTER,(4,7),(4,13))
    return s


def crate(s, x, y, w, h, depth):
    r, b = x+w-1, y+h-1
    s.shape(PEAT,(x,y+3),(x+depth,y),(r-1,y),(r,y+2),(r,b-2),
            (r-depth,b),(x,b))
    s.shape(TAN,(x+1,y+3),(x+depth,y+1),(r-2,y+1),(r-depth-1,y+3))
    s.shape(MIDWOOD,(r-depth,y+4),(r-1,y+2),(r-1,b-2),(r-depth,b-1))
    s.box(HIDE,x+1,y+4,r-depth-1,b-1)
    s.path(WALNUT,(x+1,y+h//2+1),(r-depth-1,y+h//2+1))
    s.path(BARK,(x+1,b-2),(r-depth-1,y+5),width=2)
    s.path(TAN,(x+1,b-3),(r-depth-2,y+5))
    s.path(WHEAT,(x+1,y+4),(r-depth-1,y+4))
    s.path(BARK,(x+1,b-1),(r-depth-1,b-1))
    s.dots(PEAT,(x+1,y+5),(r-depth-1,b-2))


def crates():
    s = Sprite("crates")
    s.shadow(2,17,23,20)
    crate(s,1,8,22,13,4)
    crate(s,9,0,14,14,3)
    s.path(WHEAT,(10,3),(12,1),(19,1))
    s.path(TAN,(3,14),(5,14),(6,13))
    s.path(BARK,(11,6),(13,6),(14,7))
    s.path(TAN,(5,16),(8,16))
    s.path(WALNUT,(19,16),(21,15))
    return s


def bench():
    s = Sprite("bench")
    s.shadow(3,11,26,14)
    beam(s,3,0,5,14)
    beam(s,21,0,23,14)
    s.shape(PEAT,(3,1),(24,1),(24,8),(3,8))
    s.box(HIDE,4,2,23,4)
    s.box(BARK,4,6,23,7)
    s.path(WHEAT,(4,2),(17,2))
    s.path(TAN,(5,6),(15,6))
    s.path(BARK,(12,3),(18,3),(19,4))
    s.dots(GUN,(5,3),(22,3))
    s.shape(PEAT,(0,10),(4,7),(24,7),(26,9),(26,12),(0,12))
    s.shape(HIDE,(1,10),(4,8),(24,8),(25,10))
    s.path(TAN,(3,9),(11,9),(12,8))
    s.path(WHEAT,(1,10),(25,10))
    s.path(BARK,(1,11),(25,11))
    s.path(TAN,(18,9),(21,9))
    s.path(MIDWOOD,(12,11),(16,11))
    return s


def planter():
    s = Sprite("planter")
    s.shadow(3,11,23,14)
    s.shape(PEAT,(0,8),(4,5),(19,5),(23,8),(22,10),(20,14),(4,14),(2,11))
    s.shape(MIDWOOD,(2,9),(21,9),(20,13),(4,13))
    s.shape(HIDE,(3,9),(19,9),(18,13),(5,13))
    s.path(WALNUT,(8,10),(8,13))
    s.path(BARK,(13,10),(13,13))
    s.path(WALNUT,(18,10),(17,13))
    s.path(TAN,(2,9),(21,9))
    s.shape(JUN,(1,7),(5,4),(8,6),(10,3),(13,5),(16,4),
            (19,5),(21,5),(23,7),(19,8),(4,8))
    for x,y,stem,petal in ((5,3,FERN,LINEN),(10,4,LEAF,CLAY),
                           (15,1,OLIVE,LINEN),(20,4,FERN,MADDER)):
        s.path(stem,(x,y),(x,y+2),(x+1,7))
        s.path(stem,(x-2,y+2),(x, y+3))
        s.path(petal,(x-1,y),(x+1,y))
        s.path(petal,(x,y-1),(x,y+1))
        s.dots(AMBER if petal==LINEN else APRICOT,(x,y))
    s.path(LEAF,(2,7),(4,6))
    s.path(OLIVE,(12,7),(14,6),(16,7))
    s.path(RUSSET,(5,11),(6,12))
    s.path(BARK,(17,11),(16,12),(15,12))
    return s


def haybale():
    s = Sprite("haybale")
    s.shadow(2,10,20,14)
    s.shape(WALNUT,(0,8),(2,4),(6,1),(12,0),(16,2),(20,6),
            (20,10),(17,13),(13,14),(5,14),(1,11))
    s.shape(HIDE,(2,7),(4,4),(7,2),(12,1),(16,3),(19,6),(19,10),
            (16,12),(13,13),(5,13),(2,11))
    s.shape(AMBER,(1,8),(3,5),(6,3),(10,3),(12,6),(12,10),
            (9,13),(5,13),(2,11))
    s.path(GOLD,(2,8),(4,5),(7,4),(10,5))
    s.path(TAN,(2,10),(5,12),(8,12),(10,10))
    s.path(WHEAT,(4,10),(4,8),(6,6),(8,7),(8,9),(6,10),(5,9))
    s.path(AMBER,(10,3),(13,2),(16,4))
    s.path(GOLD,(14,5),(17,4))
    s.path(AMBER,(16,8),(19,7))
    s.path(DARKWOOD,(10,2),(13,4),(14,7),(14,11),(12,14))
    s.path(WHEAT,(11,2),(14,4),(15,7),(15,10),(13,13))
    s.path(TAN,(9,6),(10,7),(10,9))
    s.path(AMBER,(16,11),(18,10))
    return s


PROPS = {
    "market_stall": market, "notice_board": notice_board, "well": well,
    "lamp_post": lamp_post, "toll_booth": toll_booth, "barrel": barrel,
    "crates": crates, "bench": bench, "planter": planter, "haybale": haybale,
}
