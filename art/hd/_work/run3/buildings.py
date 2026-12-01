from pixels import *


def cottage():
    s = Sprite("house")
    s.shadow(6,42,45,47)
    plaster(s,6,22,42,43)
    beam(s,6,23,9,44)
    beam(s,22,23,25,44)
    beam(s,39,22,42,44)
    plinth(s,6,43,42,46)
    hip(s,1,23,46,12,31,8,TERRA,phase=2)
    # Small cross-gable shelters the door from runoff.
    gable(s,21,34,44,9,24,2,TERRA,phase=4)
    s.path(BARK,(34,15),(34,22))
    s.path(MIDWOOD,(26,23),(31,18))
    chimney(s,15,6,9,smoke=False)
    s.path(PEWTER,(16,3),(19,3),(20,1),(23,1))
    s.path(CHALK,(20,1),(23,1))
    glass_window(s,11,27,10,12)
    flowerbox(s,10,39,12)
    s.path(LEAF,(12,40),(15,40),(16,42))
    s.path(OLIVE,(18,40),(20,40),(20,42))
    s.path(CHAFF,(26,25),(29,25),(30,26))
    door(s,26,47,12,19)
    lantern(s,38,28)
    return s


def stone_cottage():
    s = Sprite("house_b")
    s.shadow(7,42,47,47)
    s.shape(WALNUT,(6,22),(43,21),(43,42),(36,46),(6,46))
    masonry(s,7,25,37,44,phase=2)
    s.shape(LOAM,(38,23),(42,22),(42,42),(38,44))
    s.path(FLINT,(39,31),(41,30))
    s.path(PUTTY,(39,38),(41,37))
    s.path(FAWN,(7,28),(10,28))
    s.path(FAWN,(8,35),(10,35))
    hip(s,1,23,46,11,34,8,SLATE,phase=5)
    chimney(s,13,5,11,smoke=False)
    s.path(PEWTER,(15,3),(15,1),(18,1))
    s.path(CHALK,(15,1),(17,1))
    glass_window(s,11,28,10,12)
    door(s,26,47,12,18)
    # Broom by the lintel and moss where the runoff meets the foundation.
    s.path(WALNUT,(40,33),(37,43))
    s.path(TAN,(39,35),(37,43))
    s.shape(AMBER,(37,41),(39,42),(40,45),(36,45))
    s.path(WALNUT,(36,45),(40,45))
    s.path(JUN,(8,44),(10,43),(15,43))
    s.path(OLIVE,(9,43),(11,43))
    s.path(FERN,(12,44),(14,43),(16,43))
    s.path(CHAFF,(19,43),(22,43),(22,44))
    s.path(WALNUT,(37,43),(39,43))
    return s


def townhouse():
    s = Sprite("house_c")
    s.shadow(9,54,58,59)
    s.shape(WALNUT,(37,25),(56,24),(56,50),(40,57))
    s.shape(PUTTY,(41,30),(53,28),(53,49),(41,54))
    s.path(MIDWOOD,(42,53),(52,43),(52,31),width=2)
    s.shape(DARKWOOD,(45,36),(50,34),(50,41),(45,43))
    s.shape(SOUND,(46,37),(49,36),(49,40),(46,41))
    s.path(VERD,(46,38),(48,37))
    s.path(RUSSET,(45,43),(50,41))
    plaster(s,7,24,43,55)
    for x in (7,24,40):
        beam(s,x,24,x+3,56)
    beam(s,6,40,44,43)
    plinth(s,6,55,43,58)
    chimney(s,44,6,15,smoke=False)
    s.path(PEWTER,(45,4),(45,2),(48,1))
    s.path(CHALK,(46,2),(48,1))
    gable(s,1,23,44,1,27,14,TERRA,phase=7)
    s.path(MIDWOOD,(22,8),(22,25),width=2)
    glass_window(s,18,15,10,9)
    glass_window(s,10,30,11,9)
    glass_window(s,28,30,11,9)
    glass_window(s,10,46,9,8)
    door(s,22,59,12,15)
    s.path(MIDWOOD,(34,45),(39,51),width=2)
    # Apron and a towel airing on the upper gallery rail.
    s.path(WALNUT,(10,42),(38,42))
    s.shape(ROSE,(13,41),(19,41),(19,47),(13,48))
    s.path(LINEN,(14,42),(14,46))
    s.path(MADDER,(18,42),(18,46))
    s.path(CHAFF,(13,47),(17,47))
    s.path(PEAT,(18,41),(18,42))
    lantern(s,35,45)
    return s


def inn():
    s = Sprite("inn")
    s.shadow(9,52,65,59)
    plaster(s,7,21,58,55)
    s.box(PUTTY,56,25,60,54)
    for x in (7,22,39,55):
        beam(s,x,21,x+3,55)
    beam(s,6,36,59,40)
    plinth(s,6,54,60,58)
    hip(s,1,23,61,12,46,7,SLATE,phase=3)
    chimney(s,42,4,9,smoke=False)
    s.path(PEWTER,(44,2),(45,1),(49,1))
    s.path(CHALK,(45,1),(48,1))
    gable(s,14,23,32,10,21,1,SLATE,phase=1)
    glass_window(s,19,16,8,5,lit=True)
    for x in (12,27,44):
        glass_window(s,x,26,9,9,lit=True)
    for x in (12,44):
        glass_window(s,x,43,10,11)
    door(s,26,59,13,18)
    flowerbox(s,44,53,11)
    s.path(LEAF,(46,53),(47,54),(47,55))
    s.path(LEAF,(52,52),(53,53),(53,54))
    lantern(s,39,43)
    s.path(TAN,(10,38),(19,38),(20,37))
    s.path(BARK,(45,38),(51,38))
    sign(s,59,26,"inn")
    return s


def tavern():
    s = Sprite("tavern")
    s.shadow(7,59,78,65)
    plaster(s,6,25,72,61)
    for x in (6,22,40,57,69):
        beam(s,x,24,x+3,62)
    beam(s,5,43,73,47)
    plinth(s,6,60,73,64,phase=3)
    hip(s,1,27,76,16,56,6,TERRA,phase=6)
    chimney(s,59,5,11,smoke=False)
    s.path(PEWTER,(62,3),(62,1),(65,1))
    s.path(CHALK,(62,1),(65,1))
    gable(s,11,28,42,9,25,2,TERRA,phase=1)
    s.path(BARK,(26,16),(26,24),width=2)
    glass_window(s,24,19,8,5,lit=True)
    for x in (11,28,46,62):
        glass_window(s,x,31,8 if x==62 else 10,11,lit=x==46)
    for x in (12,50):
        glass_window(s,x,50,12,11)
    door(s,33,65,14,18)
    sign(s,71,28,"tankard")
    # Bench and folded cloth. The far leg sits against the plinth.
    s.box(PEAT,10,59,12,65)
    s.box(PEAT,24,59,26,64)
    s.shape(PEAT,(6,62),(10,58),(24,58),(28,61),(27,63),(6,64))
    s.shape(HIDE,(7,61),(11,58),(24,58),(26,61))
    s.path(CHAFF,(9,60),(24,60))
    s.path(BARK,(8,62),(26,62))
    s.path(MADDER,(13,59),(17,59),(16,62),(14,62))
    s.path(APRICOT,(13,59),(16,59))
    s.path(TAN,(58,44),(66,44),(68,45))
    s.path(FLINT,(61,57),(64,57),(64,59))
    lantern(s,47,50)
    return s


def smithy():
    s = Sprite("smithy")
    s.shadow(3,53,58,59)
    plinth(s,5,54,52,59,phase=5)
    s.box(PEAT,6,24,52,54)
    s.box(WALNUT,32,27,49,40)
    s.box(INK,34,40,49,53)
    masonry(s,7,27,31,54,phase=1)
    beam(s,31,26,34,54)
    beam(s,49,26,53,54)
    hip(s,2,26,57,15,43,10,SLATE,phase=4)
    chimney(s,15,9,12)
    # Radiating voussoirs around the recessed firebox.
    s.shape(LOAM,(9,51),(9,42),(12,37),(17,34),(23,35),(27,39),
            (28,43),(28,51))
    s.shape(FAWN,(10,49),(10,42),(14,37),(18,36),(23,38),(25,41),
            (25,49))
    s.shape(WALNUT,(12,50),(12,42),(15,39),(20,38),(24,42),(25,50))
    s.shape(OXIDE,(13,49),(13,43),(16,40),(20,40),(23,43),(24,49))
    s.shape(MADDER,(14,49),(14,46),(17,43),(17,46),(20,42),(22,48),(23,49))
    s.shape(AMBER,(15,49),(16,46),(18,47),(20,44),(21,49))
    s.path(GOLD,(17,49),(19,47),(20,49))
    s.path(LINEN,(17,49),(19,49))
    s.path(CHAFF,(10,51),(26,51))
    s.path(OXIDE,(10,52),(27,52))
    s.path(PUTTY,(10,42),(12,43))
    s.path(LOAM,(14,37),(15,39))
    s.path(LOAM,(22,37),(21,39))
    s.path(PUTTY,(25,42),(27,41))
    # Wall rail with a hammer and tongs; horn of the anvil points left.
    s.path(BARK,(36,31),(47,31))
    s.path(HIDE,(39,32),(39,38))
    s.path(SLATE2,(37,34),(41,34))
    s.path(IRON,(44,33),(45,36),(44,39))
    s.path(SLATE1,(46,33),(45,36),(47,39))
    s.shape(INK,(26,47),(46,46),(46,50),(40,52),(39,54),(43,56),
            (43,58),(31,58),(31,56),(35,53),(34,51),(30,51))
    s.shape(GUN,(27,48),(45,47),(45,49),(39,51),(37,54),(40,56),
            (33,56),(36,53),(34,50),(30,50))
    s.path(SLATE2,(27,48),(35,47),(44,47))
    s.path(CHALK,(33,47),(40,47))
    s.path(IRON,(34,56),(39,56))
    s.box(PEAT,32,58,42,59)
    # Quench cask with the waterline visible from above.
    s.shape(PEAT,(49,44),(52,42),(56,42),(58,44),(58,54),(56,57),(50,57),(48,54),(48,47))
    s.box(HIDE,50,46,56,55)
    s.path(MIDWOOD,(55,46),(55,55))
    s.oval(TAN,49,43,57,47)
    s.oval(GLASS,51,44,56,46)
    s.path(VERD,(51,44),(54,44))
    s.path(SLATE1,(49,48),(57,48))
    s.path(SLATE1,(49,53),(57,53))
    s.path(SLATE2,(49,48),(51,48))
    s.path(HIDE,(51,49),(51,52))
    s.path(BARK,(53,49),(53,52))
    return s


def stable():
    s = Sprite("stable")
    s.shadow(5,54,59,59)
    s.shape(WALNUT,(36,28),(56,27),(56,53),(41,58))
    plaster(s,6,28,47,55)
    for x in (6,16,43,51):
        beam(s,x,27,x+3,56)
    plinth(s,5,54,49,59,phase=4)
    gable(s,2,20,43,5,30,14,TERRA,phase=9)
    # Black loft behind slumped straw. A bird sits just off the ridge.
    s.box(PEAT,14,17,29,27)
    s.box(BARK,15,18,28,26)
    s.box(INK,16,19,27,25)
    s.shape(AMBER,(16,26),(17,23),(21,23),(23,21),(27,24),(28,26))
    s.path(GOLD,(17,24),(21,25),(24,23),(27,25))
    s.path(HIDE,(21,26),(22,24),(24,26))
    s.path(WALNUT,(14,27),(30,27))
    s.shape(SLATE0,(32,7),(32,4),(34,3),(36,4),(36,6),(40,7),(36,8),(33,8))
    s.path(IRON,(32,5),(34,4),(35,5))
    s.dots(AMBER,(31,5))
    # Split barn door with wide diagonal braces.
    s.box(PEAT,12,35,44,57)
    for x in (14,29):
        s.box(MIDWOOD,x,37,x+13,55)
        s.box(HIDE,x,37,x+11,54)
        for xx in (x+3,x+7,x+11):
            s.path(BARK,(xx,38),(xx,55))
        s.path(WALNUT,(x,39),(x+12,39))
        s.path(WALNUT,(x,52),(x+12,52))
        s.path(MIDWOOD,(x,50),(x+11,40),width=3)
        s.path(TAN,(x+1,49),(x+10,41))
    s.path(SLATE0,(14,42),(17,42))
    s.path(SLATE0,(39,51),(42,51))
    s.dots(GOLD,(26,48),(30,48))
    s.path(WALNUT,(24,31),(24,34),(26,36),(29,36),(31,34),(31,31),width=2)
    s.path(AMBER,(24,32),(24,34),(26,35),(28,35),(30,33),(30,31))
    s.shape(PEAT,(43,50),(47,47),(57,47),(59,49),(58,56),
            (55,58),(44,58),(42,55))
    s.shape(BARK,(43,51),(47,48),(57,48),(58,50),(56,56),(44,56))
    s.shape(SOUND,(45,51),(48,49),(56,49),(56,51),(54,52),(46,52))
    s.path(VERD,(47,50),(53,50))
    s.path(TAN,(44,53),(55,53),(58,51))
    s.path(DARKWOOD,(46,54),(46,57))
    s.path(DARKWOOD,(54,54),(54,57))
    s.path(IRON,(45,53),(45,55))
    s.path(BARK,(23,46),(23,49))
    s.path(RUSSET,(19,49),(19,52))
    s.path(TAN,(37,45),(37,48))
    return s


def trading_house():
    s = Sprite("trading_house")
    s.shadow(7,42,44,47)
    plaster(s,7,23,38,44)
    for x in (7,21,35):
        beam(s,x,24,x+2,45)
    plinth(s,7,43,38,46,phase=1)
    hip(s,2,24,39,12,29,7,TERRA,phase=1)
    gable(s,13,23,33,12,23,2,TERRA,phase=3)
    glass_window(s,19,18,8,5)
    glass_window(s,12,28,9,10)
    s.box(DARKWOOD,9,27,12,37)
    s.box(BARK,10,28,11,36)
    s.box(DARKWOOD,20,27,23,37)
    s.box(HIDE,20,28,21,36)
    s.path(RUSSET,(9,30),(12,30))
    s.path(MIDWOOD,(20,34),(23,34))
    door(s,24,47,11,16)
    s.shape(INK,(8,40),(12,38),(20,38),(22,40),(22,45),(8,45))
    s.shape(SLATE1,(9,41),(12,39),(20,39),(21,41))
    s.box(GUN,9,42,21,44)
    s.path(IRON,(9,41),(20,41))
    s.box(AMBER,14,42,16,44)
    s.dots(WALNUT,(15,43))
    s.path(SLATE0,(10,40),(10,44))
    s.path(SLATE0,(19,40),(19,44))
    s.dots(SLATE2,(10,41),(19,41))
    sign(s,35,24,"coin")
    return s


def workshop():
    s = Sprite("workshop_hall")
    s.shadow(2,41,46,47)
    s.box(PEAT,6,20,42,43)
    s.box(INK,9,24,38,39)
    s.box(WALNUT,10,23,36,28)
    plinth(s,5,40,40,45,phase=2)
    beam(s,6,22,10,43)
    beam(s,37,22,41,43)
    s.path(BARK,(10,28),(15,23),width=2)
    s.path(MIDWOOD,(33,23),(37,27),width=2)
    hip(s,1,21,46,10,35,5,SLATE,phase=8)
    # Peg rail and a carpenter's square inside the open shed.
    s.path(MIDWOOD,(15,25),(31,25))
    s.path(IRON,(18,25),(18,30),(21,30))
    s.path(HIDE,(27,26),(27,31))
    s.path(SLATE2,(26,27),(29,27))
    beam(s,12,34,15,40)
    beam(s,31,34,34,40)
    s.shape(PEAT,(10,33),(14,30),(32,30),(35,32),(35,36),(10,36))
    s.shape(TAN,(11,33),(15,31),(32,31),(34,33))
    s.path(WHEAT,(13,32),(29,32))
    s.path(BARK,(11,35),(33,35))
    s.box(SLATE2,27,33,31,34)
    s.box(DARKWOOD,28,34,30,37)
    # Stepped end grain on the plank pile, and angled sawhorse legs.
    s.shape(PEAT,(2,46),(2,42),(8,38),(20,38),(24,41),(23,47),(2,47))
    s.shape(HIDE,(3,42),(8,39),(20,39),(22,42),(19,46),(3,46))
    s.path(TAN,(3,42),(9,39),(19,39))
    s.path(WHEAT,(3,44),(20,44))
    s.path(BARK,(3,45),(19,45),(23,42))
    s.path(MIDWOOD,(17,43),(20,43),(22,41))
    s.path(PEAT,(30,42),(27,47),width=2)
    s.path(PEAT,(39,42),(43,47),width=2)
    s.path(RUSSET,(29,42),(27,46))
    s.path(BARK,(40,42),(41,46))
    s.path(MIDWOOD,(30,44),(40,44))
    s.shape(PEAT,(26,41),(30,38),(42,38),(44,41),(42,43),(26,43))
    s.shape(TAN,(27,41),(31,39),(42,39),(43,41))
    s.path(WHEAT,(29,41),(40,41))
    s.path(BARK,(6,43),(11,43),(13,42))
    s.path(RUSSET,(9,46),(15,46))
    s.path(WALNUT,(31,40),(35,40))
    return s


BUILDINGS = {
    "house": cottage, "house_b": stone_cottage, "house_c": townhouse,
    "inn": inn, "tavern": tavern, "smithy": smithy, "stable": stable,
    "trading_house": trading_house, "workshop_hall": workshop,
}
