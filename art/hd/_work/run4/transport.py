from common import Cel, SIZES, WALKS, WORK, save
from PIL import Image


class Profile:
    """Profile coordinates run tail-to-muzzle. The facing controls the light."""
    def __init__(self, cel, flip):
        self.cel = cel
        self.flip = flip

    def project(self, points):
        return [(self.cel.image.width-1-x if self.flip else x, y) for x, y in points]

    def poly(self, color, *points):
        self.cel.poly(color, *self.project(points))

    def line(self, color, *points, width=1):
        self.cel.line(color, *self.project(points), width=width)

    def dot(self, color, x, y):
        self.line(color, (x, y))


# Each foot stays low through three stance cels and lifts on return.
STRIDE = [(1, 0), (0, 0), (-1, 0), (-1, 1), (0, 2), (1, 1)]
BOB = (0, 1, 0, 0, 1, 0)


def profile_leg(c, x, y, floor, frame, hide, hoof):
    dx, lift = STRIDE[frame % 6]
    foot = (x+dx, floor-lift)
    c.line(hide, (x, y), (x, floor-3), (foot[0], foot[1]-1), width=2)
    c.line(hoof, (foot[0]-1, foot[1]), foot)


def end_leg(c, x, hip, floor, frame, hide, hoof):
    dx, lift = STRIDE[frame % 6]
    c.line(hide, (x, hip), (x, floor-2+dx//2), (x, floor-lift), width=2)
    c.line(hoof, (x-1, floor-lift), (x, floor-lift))


def pannier(c, x, y, blue, bright=True):
    trim, face, dark, edge = (11, 45, 8, 10) if blue else (22, 20, 18, 39)
    c.poly(dark, (x+1, y), (x+5, y), (x+6, y+2), (x+6, y+5),
           (x+5, y+6), (x+1, y+6), (x, y+4), (x, y+1))
    c.poly(face, (x, y+1), (x+4, y+1), (x+5, y+2), (x+5, y+5),
           (x+1, y+5), (x, y+4))
    c.line(edge, (x+1, y+1), (x+4, y+1), (x+4, y+2))
    c.line(dark, (x+3, y+2), (x+3, y+5))
    c.line(trim if bright else edge, (x+1, y+2), (x+2, y+3))
    c.dot(26 if blue else 27, x+3, y+4)


def mule_profile(c, right, camel, f):
    p = Profile(c, not right)
    w, h = c.image.size
    b = BOB[f]
    base = h-1
    back, front = (6, w-8) if camel else (5, w-8)
    flank = (9 if camel else 8) + b
    p.line(36, (back-3, flank+2), (back-4, flank+4),
           (back-4+(f in (2, 3)), flank+6))
    for x, phase in ((back+1, f+3), (front+2, f)):
        profile_leg(p, x, flank+2, base-1, phase, 37, 17)
    for x, phase in ((back, f), (front, f+3)):
        profile_leg(p, x, flank+2, base, phase, 19 if camel else 37, 17)
    if camel:
        p.poly(18, (3, 12+b), (5, 10+b), (7, 7+b), (11, 6+b), (14, 9+b),
               (15, 11+b), (16, 10+b), (17, 5+b), (19, 2+b), (20, 2+b),
               (21, b), (22, 1+b), (22, 3+b), (23, 4+b), (23, 6+b),
               (20, 7+b), (19, 13+b), (18, 16+b), (14, 18+b), (7, 17+b), (3, 15+b))
        p.poly(39, (4, 12+b), (8, 8+b), (11, 7+b), (14, 11+b), (16, 12+b),
               (18, 6+b), (20, 3+b), (22, 4+b), (21, 6+b), (19, 7+b),
               (17, 15+b), (15, 16+b), (7, 16+b), (4, 15+b))
        p.line(21, (7 if not right else 9, 9+b), (10, 8+b), (12, 9+b))
        p.line(22, (18, 7+b), (19, 5+b), (20, 4+b))
        p.line(36, (20, 6+b), (22, 5+b))
        p.line(30, (19, 6+b), (19, 8+b), (18, 10+b), (18, 11+b))
        p.dot(17, 21, 4+b)
        p.line(25, (7, 11+b), (12, 11+b))
        pannier(p, 5 if right else 7, 11+b+(f in (2, 5)), True, not right)
    else:
        p.poly(17, (2, 11+b), (5, 8+b), (12, 8+b), (14, 6+b), (14, 1+b),
               (16, 2+b), (17, 3+b), (18, 1+b), (19, 2+b), (18, 5+b),
               (20, 7+b), (20, 9+b), (17, 10+b), (16, 12+b), (14, 13+b),
               (6, 13+b), (3, 12+b))
        p.poly(19, (3, 11+b), (6, 9+b), (12, 10+b), (15, 7+b), (15, 4+b),
               (17, 4+b), (18, 6+b), (19, 7+b), (18, 9+b), (16, 9+b),
               (14, 12+b), (6, 12+b), (4, 11+b))
        p.line(39, (15, 5+b), (16, 5+b), (17, 6+b))
        p.line(38, (5 if not right else 9, 9+b), (11, 9+b), (13, 10+b))
        p.line(28, (18, 8+b), (19, 8+b))
        p.dot(17, 17, 6+b)
        p.line(10, (14, 8+b), (15, 10+b))
        p.line(10, (7, 8+b), (11, 8+b))
        pannier(p, 5 if right else 6, 7+b+(f in (2, 5)), False, not right)


def mule_end(c, rear, camel, f):
    w, h = c.image.size
    x = w//2
    b = BOB[f]
    y = (11 if camel else 7)+b
    coat = 39 if camel else 19
    light = 21 if camel else 38
    floor = h-1
    far = ((x-3, f+3), (x+4, f))
    near = ((x-4, f), (x+3, f+3))
    if rear:
        far, near = near, far
    for lane, phase in far:
        end_leg(c, lane, y+1, floor-2, phase, 37, 17)
    for lane, phase in near:
        end_leg(c, lane, y+3, floor, phase, coat, 17)
    c.poly(17, (x-6, y+1), (x-4, y-2), (x+3, y-2), (x+6, y+1),
           (x+6, y+4), (x+4, y+6), (x-4, y+6), (x-6, y+4))
    c.poly(coat, (x-5, y+1), (x-3, y-1), (x+3, y-1), (x+5, y+2),
           (x+4, y+5), (x-4, y+5), (x-5, y+3))
    c.line(light, (x-3, y), (x-1, y-2), (x+2, y-2))
    sway = f in (2, 3)
    pannier(c, x-8, y-1+int(sway), camel)
    pannier(c, x+2, y-int(sway), camel, False)
    head = 3+b if camel else 4+b
    ear = head-(3 if camel else 4)
    for side in (-1, 1):
        ear_x = x+side*(4 if camel else 3)
        tip = ear+(f in (3, 4) and side == 1)
        c.poly(18, (ear_x, tip), (ear_x+side, tip+1), (ear_x, head+1), (x, head+1))
        c.line(light, (ear_x, tip), (ear_x, tip+1))
    c.poly(18, (x-3, head), (x+2, head), (x+3, head+2),
           (x+2, y+1), (x-2, y+1), (x-3, head+4))
    if rear:
        c.poly(coat, (x-2, head+1), (x+1, head+1), (x+2, head+3), (x+1, y-2), (x-2, y-1))
        c.line(light, (x-2, head+1), (x-2, head+3))
        c.line(23 if camel else 45, (x-3, y), (x+3, y))
        c.line(36, (x, y+3), (x+int(sway), y+5), (x+int(sway), y+7))
    else:
        c.poly(coat, (x-2, head+1), (x+1, head+1), (x+2, head+3), (x+1, y), (x-2, y))
        c.line(light, (x-2, head+2), (x-1, head+1), (x, head+1))
        c.dot(17, x-2, head+3)
        c.dot(17, x+2, head+3)
        c.line(22 if camel else 10, (x-2, head+4), (x+2, head+4))
        muzzle = head + (6 if camel else 5)
        c.line(29 if camel else 39, (x-1, muzzle), (x+1, muzzle))
        c.dot(17, x, muzzle)


def animal(name, direction, f):
    c = Cel(SIZES[name])
    w, h = c.image.size
    c.shadow(w//2+1, h-3, w//2-2)
    camel = name == "camel"
    if direction in (1, 2):
        mule_profile(c, direction == 2, camel, f)
    else:
        mule_end(c, direction == 3, camel, f)
    return c.image


QUARTERS = [(0, -3), (2, 0), (0, 3), (-2, 0)]
SIXTHS = [(0, -3), (2, -2), (2, 2), (0, 3), (-2, 2), (-2, -2)]


def wheel(c, x, y, frame, far=False, wagon=False):
    c.poly(17, (x-3, y-2), (x-2, y-4), (x+1, y-4), (x+3, y-2), (x+3, y+2),
           (x+1, y+4), (x-1, y+4), (x-3, y+2))
    c.line(19 if far else 20, (x-2, y+1), (x-2, y-2), (x-1, y-3), (x+1, y-3), (x+2, y-2))
    c.line(37, (x+2, y-1), (x+2, y+2), (x+1, y+3), (x-1, y+3))
    rim = SIXTHS if wagon else QUARTERS
    spoke = frame % len(rim)
    for dx, dy in rim:
        c.line(37 if far else 38, (x, y), (x+dx, y+dy))
    dx, dy = rim[spoke]
    c.line(38 if far else 39, (x, y), (x+dx, y+dy))
    c.dot(28 if far else 43, x, y)


def sacks(c, x, y, rear):
    c.poly(18, (x, y+7), (x, y+4), (x+2, y+2), (x+4, y+2),
           (x+5, y), (x+8, y), (x+9, y+3), (x+11, y+2),
           (x+13, y+4), (x+14, y+7), (x+11, y+9), (x+3, y+9))
    c.poly(39, (x+1, y+6), (x+3, y+3), (x+5, y+3), (x+6, y+1),
           (x+8, y+1), (x+9, y+4), (x+12, y+3), (x+13, y+5), (x+13, y+7),
           (x+8, y+8), (x+3, y+8))
    c.line(22, (x+2, y+6), (x+3, y+4), (x+5, y+4), (x+6, y+2), (x+8, y+2))
    c.line(37, (x+8, y+3), (x+8, y+5), (x+7, y+7))
    c.line(30, (x+9, y+5), (x+11, y+4), (x+12, y+5))
    c.line(24 if rear else 23, (x+10, y+7), (x+12, y+6))


def cart(direction, f):
    c = Cel(SIZES["hand_cart"])
    c.shadow(11, 12, 9)
    bounce = (0, 1, 0, 0)[f]
    if direction in (1, 2):
        p = Profile(c, direction == 1)
        wheel(p, 7, 8, -f, True)
        sacks(p, 1, bounce, False)
        p.poly(17, (0, 7), (14, 7), (16, 9), (14, 12), (3, 12), (0, 10))
        p.line(38, (1, 8), (13, 8))
        p.line(20, (12, 9), (16, 8), (20, 8))
        p.line(37, (12, 11), (16, 10), (20, 10))
        wheel(p, 9, 10, -f)
    else:
        rear = direction == 3
        if rear:
            c.line(19, (6, 7), (5, 0))
            c.line(38, (15, 7), (16, 0))
        sacks(c, 3, 1+bounce, rear)
        c.poly(17, (2, 8), (18, 8), (18, 12), (15, 13), (5, 13), (2, 12))
        c.line(20, (3, 9), (17, 9))
        c.line(19, (4, 11), (16, 11))
        for x in (3, 17):
            c.rect(17, x-1, 9, x+1, 14)
            c.line(38, (x, 9+f%2), (x, 13))
            c.dot(29, x, 10+f%3)
        if not rear:
            c.line(39, (7, 10), (6, 14))
            c.line(38, (13, 10), (14, 14))
        else:
            c.line(20, (9, 14), (11, 14))
    return c.image


def canvas_top(c, x, y, front, sway):
    c.poly(28, (x, y+11), (x+1, y+5), (x+3, y+2), (x+7+sway, y),
           (x+12+sway, y), (x+16, y+3), (x+18, y+8), (x+18, y+13), (x, y+13))
    c.poly(30, (x+1, y+10), (x+2, y+5), (x+4, y+2), (x+7+sway, y+1),
           (x+12, y+1), (x+15, y+3), (x+17, y+7), (x+16, y+12), (x+1, y+12))
    c.poly(7, (x+2, y+7), (x+3, y+4), (x+7+sway, y+1), (x+12+sway, y+1),
           (x+14, y+3), (x+11, y+4), (x+10, y+7), (x+6, y+7), (x+4, y+10), (x+2, y+10))
    c.line(22, (x+7, y+2), (x+5, y+5), (x+5, y+11))
    c.line(29, (x+12+sway, y+2), (x+10, y+6), (x+10, y+11))
    if front:
        c.poly(17, (x+12, y+11), (x+12, y+7), (x+14, y+5), (x+16, y+8), (x+16, y+11))
        c.line(22, (x+11, y+8), (x+13, y+5), (x+14, y+5), (x+16, y+7))
    else:
        c.line(22, (x+14, y+7), (x+15, y+10), (x+15, y+11))
    c.line(28, (x+1, y+12), (x+17, y+12))


def wagon_profile(c, right, f):
    p = Profile(c, not right)
    bounce = BOB[f]
    wheel(p, 5, 15, f, True, wagon=True)
    wheel(p, 14, 16, f+1, True, wagon=True)
    canvas_top(p, 0, 1+bounce, True, f in (2, 3))
    p.poly(17, (0, 13), (17, 13), (20, 15), (19, 18), (13, 19), (2, 19), (0, 17))
    p.line(39, (1, 14), (16, 14), (18, 15))
    p.line(19, (1, 16), (14, 16))
    p.line(20, (16, 16), (26, 16))
    wheel(p, 4, 18, f, wagon=True)
    wheel(p, 14, 18, f+1, wagon=True)
    for x, phase in ((22, f+3), (29, f)):
        profile_leg(p, x, 17, 22, phase, 18, 17)
    for x, phase in ((21, f), (28, f+3)):
        profile_leg(p, x, 17, 23, phase, 19, 17)
    p.poly(17, (18, 15+bounce), (20, 12+bounce), (25, 11+bounce), (28, 12+bounce),
           (30, 12+bounce), (32, 14+bounce), (32, 17+bounce), (29, 18+bounce),
           (25, 19), (20, 19), (18, 17))
    p.poly(19, (19, 15+bounce), (21, 13+bounce), (25, 12+bounce), (28, 13+bounce),
           (30, 13+bounce), (31, 15+bounce), (29, 17+bounce), (24, 18), (20, 18))
    p.line(39, (20, 14+bounce), (22, 13+bounce), (25, 13+bounce))
    p.line(30, (29, 13+bounce), (31, 11+bounce), (32, 9+bounce))
    p.line(7, (31, 11+bounce), (32, 9+bounce))
    p.line(21, (27, 12+bounce), (26, 16+bounce), width=2)
    p.line(36, (26, 15+bounce), (27, 17+bounce))
    p.dot(17, 30, 15+bounce)
    p.line(29, (30, 17+bounce), (32, 16+bounce))


def ox_front(c, f):
    b = BOB[f]
    for x, phase in ((13, f+3), (21, f)):
        end_leg(c, x, 17, 21, phase, 18, 17)
    for x, phase in ((14, f), (19, f+3)):
        end_leg(c, x, 17, 23, phase, 19, 17)
    c.poly(17, (10, 14+b), (13, 12+b), (20, 12+b), (23, 15+b),
           (21, 19+b), (18, 20+b), (13, 19+b), (11, 17+b))
    c.poly(19, (11, 14+b), (14, 13+b), (20, 13+b), (21, 15+b),
           (19, 18+b), (14, 18+b), (12, 17+b))
    c.line(39, (12, 14+b), (15, 13+b), (19, 13+b))
    c.line(37, (16, 16+b), (18, 16+b), (19, 18+b))
    c.line(30, (13, 15+b), (10, 13+b), (9, 11+b))
    c.line(7, (9, 11+b), (10, 13+b))
    c.line(30, (20, 15+b), (23, 13+b), (24, 11+b))
    c.line(22, (23, 12+b), (24, 11+b))
    c.line(39, (12, 16+b), (15, 15+b), (19, 15+b), (21, 16+b))
    c.dot(17, 15, 17+b)
    c.dot(17, 19, 17+b)
    c.poly(29, (15, 19+b), (16, 18+b), (18, 18+b), (19, 19+b), (18, 20+b), (16, 20+b))
    c.line(30, (16, 19+b), (18, 19+b))


def wagon_end(c, rear, f):
    b = BOB[f]
    canvas_top(c, 7, (5 if rear else 0)+b, False, f in (2, 3))
    y = 16 if rear else 12
    if rear:
        # Ears and horns clear the shoulders of the canvas from the rear.
        c.line(28, (12, 6+b), (10, 4+b), (10, 2+b))
        c.line(30, (21, 6+b), (23, 4+b), (23, 2+b))
    else:
        c.poly(28, (11, 9+b), (11, 5+b), (14, 3+b), (18, 3+b),
               (21, 5+b), (22, 10+b), (20, 11+b), (13, 11+b))
        c.poly(17, (13, 9+b), (13, 6+b), (15, 5+b), (18, 5+b), (20, 7+b), (20, 10+b))
        c.line(22, (12, 8+b), (12, 6+b), (14, 4+b), (18, 4+b))
    c.poly(17, (6, y), (26, y), (26, y+4), (22, y+5), (10, y+5), (6, y+4))
    c.line(39, (7, y+1), (25, y+1))
    c.line(19, (9, y+3), (24, y+3))
    for x in (7, 25):
        c.rect(17, x-1, y+1, x+1, y+7)
        c.line(38, (x, y+2+f%2), (x, y+6))
        c.dot(29, x, y+3+f%3)
        c.line(17, (x+(2 if x<16 else -2), y-1), (x+(2 if x<16 else -2), y+2))
    if rear:
        c.line(19, (12, 19), (14, 22), (19, 22), (21, 19))
        end_leg(c, 14, 21, 23, f, 18, 17)
        end_leg(c, 20, 21, 23, f+3, 19, 17)
        c.line(22, (10, 17), (12, 16))
    else:
        ox_front(c, f)


def wagon(direction, f):
    c = Cel(SIZES["ox_wagon"])
    c.shadow(17, 21, 15)
    if direction in (1, 2):
        wagon_profile(c, direction == 2, f)
    else:
        wagon_end(c, direction == 3, f)
    return c.image


def build():
    for name, count in WALKS.items():
        w, h = SIZES[name]
        sheet = Image.new("RGBA", SIZES[name+"_walk"])
        for direction in range(4):
            frames = []
            for f in range(count):
                if name in ("camel", "pack_mule"):
                    frame = animal(name, direction, f)
                else:
                    frame = cart(direction, f) if name == "hand_cart" else wagon(direction, f)
                sheet.paste(frame, (f*w, direction*h))
                if f == direction == 0:
                    save(name, frame)
                bg = Image.new("RGBA", frame.size, "#83836a")
                bg.alpha_composite(frame)
                frames.append(bg.convert("RGB").resize((w*4, h*4), Image.Resampling.NEAREST))
            frames[0].save(WORK / f"{name}_{direction}.gif", save_all=True,
                           append_images=frames[1:], duration=120, loop=0, disposal=2)
        save(name+"_walk", sheet)


if __name__ == "__main__":
    build()

