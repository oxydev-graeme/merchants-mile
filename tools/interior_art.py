"""Draw the static pixel layers. Run with Python + Pillow from the project root."""
import json
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

OUT = Path("art/interiors")
OUT.mkdir(exist_ok=True)
ink, deep, wood, oak, gold, cream = "#241827", "#482533", "#80402f", "#bf7040", "#efad57", "#ffdf96"
leaf, mint = "#387358", "#95bb58"
themes = {
    "harbour": ("#20354d", "#29628a", "#55b8c1"),
    "shipyard": ("#423342", "#976034", "#dfa653"),
    "customs": ("#4e1d32", "#8c2741", "#be6380"),
    "warehouse": ("#284338", "#537361", "#a1bd81"),
    "home": ("#164054", "#267473", "#62b69b"),
    "inn": ("#502339", "#aa3647", "#ea7151"),
    "smithy": ("#263349", "#455a72", "#8da6a7"),
    "stable": ("#304232", "#64793c", "#b1b85a"),
    "traders": ("#37234b", "#6b427c", "#be76a0"),
    "workshop": ("#57302e", "#bc572e", "#ffa94c"),
    "tavern": ("#133b40", "#126456", "#51a773"),
}


def box(x, y, w, h, color):
    pen.rectangle((x, y+24, x+w-1, y+h+23), color)


def diamond(x, y, r, color):
    for j in range(-r, r+1):
        span = r-abs(j)
        box(x-span, y+j, span*2+1, 1, color)


def ledge(x, y, w):
    for offset, color in enumerate((gold, oak, wood, ink)):
        box(x, y+offset, w, 1, color)


def greens(x, y, length):
    for i in range(length):
        a = x + rng.randint(-3, 3)
        b = y+i*2
        diamond(a, b, 3, "#193738")
        diamond(a, b-1, 2, leaf)
        box(a-1, b-2, 2, 1, mint)
        if rng.randrange(5) == 0:
            box(a+1, b, 2, 2, "#f38047")


def shell():
    box(4, -19, 232, 186, ink)
    for j in range(16):
        for x in range(-15*(j%2), 230, 30):
            a, b = max(10, x), min(230, x+29)
            y = 31+j*8
            box(a, y, b-a, 7, rng.choice(["#995235", "#a85b39", "#9a4e34", "#ac6040"]))
            box(a, y, b-a, 1, "#c37746")
            for _ in range(4):
                u = rng.randrange(a, b)
                box(u, y+rng.randint(1, 6), min(b-u, rng.randint(2, 12)), 1, rng.choice(["#8e4631", "#b8653a"]))
            box(a+1, y+3, 1, 1, deep)
    for x in range(6, 230, 8):
        box(x, -14, 7, 44, rng.choice([wood, "#723732", "#673031"]))
        box(x+1, -14, 1, 43, "#995337")
    for y in [-15, 23, 28]:
        ledge(6, y, 226)
    for x in [4, 55, 95, 140, 180, 228]:
        box(x-1, -19, 10, 53, ink)
        box(x, -18, 7, 49, wood)
        box(x+1, -17, 2, 47, oak)
        for y in [-14, 24]:
            ledge(x-2, y, 11)
    for x in [4, 228]:
        box(x, 32, 8, 128, deep)
        box(x+1, 32, 5, 126, wood)
        box(x+2, 32, 1, 126, oak)
        for y in range(34, 160, 30):
            ledge(x-2, y, 12)
    for x in [4, 134]:
        box(x, 158, 102, 9, deep)
        ledge(x, 158, 102)
        for u in (x, x+93):
            box(u, 154, 9, 14, ink)
            box(u+1, 155, 7, 7, oak)
            box(u+2, 156, 5, 4, gold)
    for y in [158, 162, 166]:
        ledge(106, y, 28)
    for x in [67, 151]:
        box(x-2, -10, 26, 34, ink)
        box(x, -8, 22, 29, (0, 0, 0, 0))
        box(x+10, -8, 2, 30, deep)
        box(x, 5, 22, 2, deep)
        for i in range(30):
            w = min(7, abs(i-19)//3+2)
            for a in [x-2, x+24-w]:
                box(a, i-9, w, 1, mid if i != 10 else gold)
                box(a, i-9, 1, 1, light)
        ledge(x-4, 21, 30)
    for x in range(10, 231, 4):
        greens(x, -18, rng.choice([1, 2, 3, 5]))
    for x in [12, 49, 91, 147, 224]:
        greens(x, -15, rng.randint(8, 15))
    for x in [10, 230]:
        greens(x, 146, 11)
    floor_details()


def floor_details():
    # Stagger the timber joints and darken the edges under the walls.
    for x in range(12, 228):
        for y in range(31, 158):
            d = min(x-12, 227-x, y-31, 157-y)
            if d < 13:
                r, g, b, a = image.getpixel((x, y+24))
                f = 0.59 + 0.032*d
                box(x, y, 1, 1, (int(r*f), int(g*f), int(b*f), a))
    if kind in ("stable", "smithy", "shipyard", "warehouse", "workshop"):
        # Leave the work floor bare.
        for x in (23, 188):
            for y in (62, 129):
                for _ in range(35):
                    u, v = x+rng.randrange(31), y+rng.randrange(12)
                    box(u, v, 4, 1, gold if kind == "stable" else deep)
                    box(u+1, v, 1, 1, oak)
        for y in range(58, 156, 8):
            for x in [80, 158]:
                box(x, y, 3, 1, oak)
                box(x, y+1, 3, 1, deep)
        return
    # Woven star carpet
    box(78, 65, 84, 59, deep)
    box(79, 66, 82, 56, mid)
    for i in [1, 3, 7, 8]:
        pen.rectangle((79+i, 90+i, 160-i, 145-i), outline=[low, gold][i in (1, 7)])
    for x in range(84, 160, 6):
        for y in (70, 117):
            diamond(x, y, 1, light)
    for y in range(68, 121, 4):
        for x in (76, 161):
            box(x, y, 3, 2, gold)
    for x in [95, 145]:
        for y in [82, 106]:
            diamond(x, y, 5, low)
            diamond(x, y, 3, gold)
            diamond(x, y, 1, mid)
    for r, c in [(18, low), (16, gold), (15, mid), (12, low), (8, light), (6, low), (3, cream)]:
        diamond(120, 94, r, c)
    for i in [-1, 1]:
        for j in [-1, 1]:
            for k in range(3):
                diamond(120+i*(11+k*4), 94+j*(11-k*4), 2, gold)


    if kind in ("harbour", "traders", "customs"):
        for x, y in [(119, 94), (119, 89), (119, 99)]:
            diamond(x, y, 6, low)
        for i in range(10):
            diamond(119, 87+i, min(i//2, 3), cream)
            diamond(119, 101-i, min(i//2, 3), light)
        diamond(119, 94, 2, gold)


def specialty():
    if kind in ("traders", "customs", "harbour", "shipyard"):
        # Framed chart with coastlines, islands and a dotted passage.
        box(16, -6, 38, 32, ink)
        box(18, -4, 34, 28, "#84abaa")
        for j in range(27):
            w = max(0, 16-j + rng.randint(-2, 2))
            if w:
                box(18, j-4, w, 1, cream)
                if w > 1:
                    box(18, j-4, w-1, 1, "#afa759")
            if j >= 12:
                box(63-j, j-4, j-11, 1, cream)
        for x, y in [(27, 14), (31, 11), (34, 11), (38, 8), (41, 8), (44, 5)]:
            diamond(x, y, 1, "#b04638")
        for y in (-7, 23):
            ledge(15, y, 40)
    if kind == "smithy":
        for x in [20, 29, 38, 47]:
            box(x, 3, 3, 19, "#8292a0")
            box(x, 3, 1, 19, cream)
            box(x-2, 1, 7, 2, gold)
            box(x, -4, 3, 5, deep)
        # Anvil on an iron-bound stump
        box(24, 44, 24, 17, ink)
        box(26, 46, 20, 13, wood)
        for x in [27, 32, 40]:
            box(x, 46, 2, 12, oak)
        box(24, 52, 24, 3, "#3a3640")
        for i in range(12):
            w = 6+abs(i-7)
            box(36-w, 35+i, w*2, 1, "#313442")
            box(37-w, 35+i, 3, 1, "#697282")
        box(16, 33, 36, 4, "#515662")
        box(16, 33, 36, 1, "#c2d3cf")
        box(27, 31, 20, 2, "#fa582b")
        box(31, 31, 12, 1, cream)
    if kind in ("inn", "home"):
        # Fresh flowers in a glazed pot on the sill.
        for x in [79, 161]:
            box(x-3, 16, 7, 5, low)
            box(x-4, 15, 9, 2, light)
            for k in [-3, 0, 3]:
                box(x+k, 10, 1, 5, leaf)
                diamond(x+k, 9+abs(k), 2, "#f26d49")
                box(x+k, 9+abs(k), 1, 1, cream)
    if kind == "tavern":
        for x in range(18, 218, 9):
            y = -12+int(8*(1-((x % 69)/35-1)**2))
            for j in range(6):
                box(x+j//2, y+j, 6-2*(j//2), 1, [mid, gold, "#c04239"][x//9 % 3])
    if kind == "stable":
        for x in range(14, 60, 8):
            box(x, 48, 5, 16, wood)
            box(x, 48, 1, 16, gold)
        ledge(13, 51, 48)



def bed(x):
    box(x, 17, 30, 47, ink)
    box(x+2, 19, 26, 42, wood)
    ledge(x, 18, 30)
    box(x+3, 25, 24, 31, "#d99665")
    box(x+5, 26, 20, 7, cream)
    box(x+6, 27, 17, 2, "#fff1c4")
    box(x+2, 35, 26, 22, mid)
    for i in range(3):
        for j in range(2):
            diamond(x+7+8*i, 41+j*9, 4, low)
            diamond(x+7+8*i, 41+j*9, 2, light if i == 1 else gold)
    box(x+2, 35, 26, 2, cream)
    ledge(x, 56, 30)
    for u in (x, x+26):
        box(u, 53, 4, 10, wood)
        box(u, 53, 4, 3, gold)


def hearth():
    box(180, -20, 30, 71, ink)
    for j in range(14):
        for i in range(3):
            x, y = 181+i*9, -19+j*5
            box(x, y, 8, 4, rng.choice(["#58404a", "#775353", "#906151"]))
            box(x, y, 7, 1, "#ac7661")
    ledge(176, 25, 38)
    ledge(179, 49, 32)
    box(184, 33, 21, 16, ink)
    box(187, 30, 15, 6, ink)
    for x in [181, 204]:
        for h in [7, 4, 9]:
            box(x, 25-h, 2, h, cream)
            x += 3
    for x in range(212, 224, 4):
        for y in (43, 47):
            diamond(x, y, 3, deep)
            diamond(x, y, 2, oak)


def cabinet(x, y, w, rows):
    box(x, y, w, rows*12+5, ink)
    for u in [x+1, x+w-4]:
        box(u, y, 3, rows*12, oak)
    for j in range(rows+1):
        ledge(x-1, y+j*12, w+2)
        if j == rows:
            break
        for a in range(x+5, x+w-6, 4):
            h = rng.randrange(4, 9)
            b = y+j*12+12-h
            c = rng.choice([mid, light, "#a3343c", "#49928a", oak, "#b68a64"])
            box(a, b, 3, h, c)
            box(a, b+1, 2, 1, gold)
            if kind == "tavern":
                box(a+1, b-2, 1, 3, c)


def counter(dx):
    box(dx+80, 43, 80, 21, ink)
    for x in range(82, 158, 6):
        box(dx+x, 45, 5, 16, wood)
        box(dx+x, 45, 1, 16, oak)
    ledge(dx+78, 42, 84)
    ledge(dx+78, 48, 84)
    box(dx+79, 43, 82, 5, oak)
    box(dx+107, 46, 26, 16, low)
    box(dx+108, 46, 24, 15, mid)
    for x in [110, 130]:
        box(dx+x, 46, 1, 15, gold)
    diamond(dx+120, 54, 5, gold)
    diamond(dx+120, 54, 3, low)


def cutaway(side, depth, row):
    """Return the front wall around a recessed entrance."""
    if not depth:
        return
    y = (row+1)*16
    x = 16*(depth+1) if side == 0 else 16*(14-depth)
    a, b = (0, x) if side == 0 else (x, 240)
    box(a, y, b-a, 170-y, (0, 0, 0, 0))
    box(a, y-2, b-a, 9, deep)
    ledge(a, y-2, b-a)
    box(x-4, y-2, 8, 169-y, ink)
    box(x-3, y, 5, 164-y, wood)
    box(x-2, y, 1, 161-y, oak)
    for u in (x, 5 if not side else 234):
        box(u-4, y-5, 9, 10, deep)
        box(u-3, y-4, 7, 7, oak)
        box(u-2, y-3, 5, 4, gold)
        greens(u, y+3, 5)


def architecture(plan):
    if kind in ("smithy", "warehouse", "shipyard"):
        # Flagstone, loading rails and iron rivets.
        if kind == "smithy":
            for j in range(8):
                for i in range(10):
                    x = 13+22*i
                    y = 32+15*j
                    box(x, y, 21, 14, rng.choice(["#49404b", "#584752", "#62515a"]))
                    box(x+1, y, 19, 1, "#81707a")
                    box(x+2, y+3, 4, 1, "#483844")
            for r in range(32, 0, -2):
                # Hot seam between the hearth and the quenching trough
                box(192-r//2, 55+r//3, r, 1, "#944129" if r > 12 else "#f68d39")
        else:
            for x in [73, 164]:
                box(x, 57, 4, 99, ink)
                box(x+1, 57, 2, 99, "#958078")
                for y in range(62, 156, 9):
                    box(x-1, y, 6, 2, deep)
                    box(x+1, y, 2, 1, cream)
    if kind in ("inn", "traders", "customs"):
        for x in (67, 166):
            for y in [27, 132]:
                box(x-5, y, 15, 22, deep)
                box(x-4, y, 13, 21, mid)
                for j in range(9):
                    box(x-3+j//2, y+j, 11-j, 1, low)
                diamond(x+2, y+11, 4, gold)
                diamond(x+2, y+11, 2, mid)
    if kind in ("stable", "workshop"):
        for x, y in [(13, 61), (178, 65)]:
            for u in range(x, x+48, 8):
                box(u, y, 4, 10, deep)
                box(u, y, 2, 9, oak)
            ledge(x-1, y+1, 49)
    for side, row in enumerate((plan["left"], plan["right"])):
        x, y = (17 if side == 0 else 177), row*16-4
        if kind in ("warehouse", "shipyard", "stable"):
            for u in (x, x+23):
                box(u, y-10, 22, 28, ink)
                box(u+1, y-9, 20, 25, wood)
                for j in range(17):
                    box(u+3+j, y-6+j, 2, 3, oak)
                    box(u+3+j, y+10-j, 2, 3, oak)
                ledge(u, y-10, 22)
        elif kind == "inn":
            box(x, y-9, 46, 10, low)
            for u in range(x+3, x+42, 10):
                diamond(u, y-4, 4, light)
        elif kind == "traders":
            cabinet(x+2, y-20, 42, 3)
        box(x, y, 46, 20, ink)
        box(x+2, y+3, 42, 14, wood)
        ledge(x, y+1, 46)
        ledge(x, y+11, 46)
        if kind == "tavern":
            for u in (x+5, x+32):
                box(u, y+19, 10, 6, deep)
                ledge(u, y+18, 10)
        elif kind in ("inn", "workshop", "customs", "traders"):
            box(x+14, y, 18, 18, low)
            box(x+15, y, 16, 17, mid)
            diamond(x+23, y+10, 5, gold)
            diamond(x+23, y+10, 3, low)
        cutaway(side, plan["cut"][side], row)



plans = json.loads(Path("data/interiors.json").read_text())
for kind, (low, mid, light) in (themes.items() if __name__ == "__main__" else []):
    rng = Random(821)
    image = Image.new("RGBA", (240, 200))
    pen = ImageDraw.Draw(image)
    shell()
    if kind != "home":
        plan = plans[kind.capitalize()]
        architecture(plan)
    hearth()
    if kind in ("home", "inn"):
        bed(17)
    else:
        cabinet(18, -4, 33, 3)
    if kind == "home":
        box(103, 10, 34, 34, ink)
        box(105, 12, 30, 28, low)
        for y in [9, 39]:
            ledge(101, y, 38)
        box(29, 110, 22, 18, ink)
        box(30, 111, 20, 14, wood)
        ledge(30, 112, 20)
        for x in [32, 46]:
            box(x, 111, 2, 14, gold)
        box(30, 117, 20, 2, ink)
        box(38, 116, 4, 5, gold)
    else:
        cabinet(103, -5, 34, 2)
        counter(plan["counter"]*16)
    specialty()
    image.save(OUT / (kind+".png"))
