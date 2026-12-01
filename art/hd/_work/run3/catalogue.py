from pathlib import Path

WORK = Path(__file__).resolve().parent
HD = WORK.parents[1]
ART = HD.parent

SIZES = {
    "house": (48, 48), "house_b": (48, 48), "house_c": (60, 60),
    "inn": (72, 60), "tavern": (84, 66), "smithy": (60, 60),
    "stable": (60, 60), "trading_house": (48, 48),
    "workshop_hall": (48, 48), "market_stall": (48, 36),
    "notice_board": (24, 30), "well": (24, 24), "lamp_post": (9, 27),
    "toll_booth": (24, 30), "barrel": (15, 18), "crates": (24, 21),
    "bench": (27, 15), "planter": (24, 15), "haybale": (21, 15),
}
