from PIL import Image, ImageDraw

from catalogue import HD, SIZES

with Image.open(HD / "palette.png") as swatches:
    COLORS = list(swatches.convert("RGBA").getdata())

INK, DAMSON, HEATHER, GUN, IRON, PEWTER, CHALK, LINEN = range(8)
OFF, SOUND, EST, VERD, FIR, JUN, FERN, MEADOW, LICHEN = range(8, 17)
PEAT, WALNUT, BARK, HIDE, WHEAT, CHAFF, OXIDE, MADDER, CLAY = range(17, 26)
AMBER, GOLD, LOAM, FLINT, FAWN, ROSE = range(26, 32)
DEEPGREEN, IVY, OLIVE, LEAF, DARKWOOD, MIDWOOD, RUSSET, TAN = range(32, 40)
SLATE0, SLATE1, SLATE2, SLATE3, DEEPBLUE, GLASS, APRICOT, PUTTY = range(40, 48)


class Sprite:
    def __init__(self, key):
        self.image = Image.new("RGBA", SIZES[key])
        self.draw = ImageDraw.Draw(self.image)

    def box(self, color, x, y, r, b):
        if r >= x and b >= y:
            self.draw.rectangle((x, y, r, b), fill=COLORS[color])

    def path(self, color, *points, width=1):
        self.draw.line(points, fill=COLORS[color], width=width)

    def shape(self, color, *points):
        self.draw.polygon(points, fill=COLORS[color])

    def dots(self, color, *points):
        self.draw.point(points, fill=COLORS[color])

    def oval(self, color, x, y, r, b):
        self.draw.ellipse((x, y, r, b), fill=COLORS[color])

    def shadow(self, x, y, r, b):
        self.draw.ellipse((x, y, r, b), fill=(*COLORS[INK][:3], 80))


SLATE = (INK, SLATE0, GUN, SLATE1, IRON, SLATE2)
TERRA = (PEAT, OXIDE, MADDER, CLAY, APRICOT, WHEAT)
CEDAR = (PEAT, WALNUT, MIDWOOD, RUSSET, TAN, WHEAT)


def roof_plane(s, points, ramp, courses, pitch=8, phase=0):
    """Stagger the butt joints and clip the drawn slate or tile to the roof plane."""
    edge, shade, field, lit, accent, cap = ramp
    mask = Image.new("L", s.image.size)
    ImageDraw.Draw(mask).polygon(points, fill=255)
    layer = Sprite.__new__(Sprite)
    layer.image = Image.new("RGBA", s.image.size, COLORS[field])
    layer.draw = ImageDraw.Draw(layer.image)
    x0, _, x1, _ = mask.getbbox()
    for row, (top, bottom) in enumerate(courses):
        start = x0 - pitch + (row % 2) * (pitch // 2)
        layer.box(shade, x0, bottom, x1, bottom)
        for i, x in enumerate(range(start, x1, pitch)):
            w = pitch - 1
            tile = (i * 3 + row * 5 + phase) % 11
            if tile in (0, 1, 5):
                layer.box(lit, x + 1, top, x + w - 1, bottom - 1)
            if tile in (6, 9):
                layer.box(shade, x + 1, top + 1, x + w - 1, bottom - 1)
            layer.box(shade, x + w, top + 1, x + w, bottom - 1)
            if tile in (0, 3, 5, 7):
                layer.box(accent if tile in (0, 7) else lit,
                          x + 1, top, x + (3 if tile == 7 else 4), top)
            if tile == 5:
                layer.box(field, x + 2, bottom, x + 3, bottom)
            if tile == 9 and w >= 6:
                layer.box(lit, x + 4, bottom - 1, x + 5, bottom - 1)
    s.image.paste(layer.image, (0, 0), mask)


def hip(s, left, eave, right, ridge_left, ridge_right, ridge_y, ramp, phase=0):
    edge, shade, field, lit, accent, cap = ramp
    shoulder = right - (right-ridge_right)//2 - 1
    s.shape(edge, (left,eave), (ridge_left,ridge_y), (ridge_right,ridge_y),
            (right,eave-3), (right,eave+1), (left,eave+1))
    roof_plane(s, [(left+2,eave-2),(ridge_left+1,ridge_y+1),
                   (ridge_right-1,ridge_y+1),(shoulder,eave-2)], ramp,
               [(y,min(y+3,eave-2)) for y in range(ridge_y+2,eave-1,4)], phase=phase)
    s.shape(shade, (ridge_right,ridge_y+1),(right-1,eave-3),(shoulder+1,eave-2))
    s.path(field, (ridge_right+2,ridge_y+5),(right-4,eave-5))
    for y in range(ridge_y+7,eave-3,4):
        x = ridge_right + (y-ridge_y)*(right-ridge_right)//(eave-ridge_y)
        s.path(edge, (x-1,y),(x,y))
    s.path(lit, (left+2,eave-2),(ridge_left+1,ridge_y+1),(ridge_right-2,ridge_y+1))
    s.path(cap, (ridge_left+2,ridge_y),(ridge_right-2,ridge_y))
    s.path(field, (left+1,eave),(shoulder,eave))
    s.path(shade, (shoulder,eave),(right-1,eave))


def gable(s, x, peak_x, right, top, eave, depth, ramp, phase=0):
    """Front gable and the receding roof plane on its right."""
    edge, shade, field, lit, accent, cap = ramp
    far_x, far_y = peak_x+depth, top+2
    s.shape(edge, (x,eave), (peak_x,top), (far_x,far_y),
            (right+depth,eave-3),(right+depth,eave),(x,eave+2))
    roof_plane(s, [(peak_x+2,top+2),(far_x-1,far_y+1),
                   (right+depth-2,eave-4),(right-1,eave-1)], ramp,
               [(y,min(y+3,eave-1)) for y in range(top+3,eave,4)], phase=phase)
    s.shape(WALNUT, (x+1,eave),(peak_x,top+2),(right-1,eave),(x+1,eave+1))
    s.shape(CHAFF, (x+5,eave-1),(peak_x,top+5),(right-4,eave-1))
    s.shape(TAN, (peak_x,top+5),(peak_x+3,top+8),(right-4,eave-1),
            (right-7,eave-1))
    s.path(lit, (x+1,eave-1),(peak_x,top+1),(far_x-2,far_y))
    s.path(accent, (x+2,eave-1),(peak_x-3,top+5))
    s.path(shade, (peak_x+1,top+2),(right,eave))
    s.path(MIDWOOD, (x+5,eave),(right-3,eave))
    s.path(edge, (x,eave+1),(right+depth,eave-1))


def masonry(s, x, y, r, b, warm=True, phase=0):
    mortar = LOAM if warm else GUN
    stones = (PUTTY, FLINT, FAWN, FLINT, PUTTY, FAWN) if warm else (
        GUN, SLATE1, IRON, SLATE1, SLATE2, IRON)
    s.box(mortar,x,y,r,b)
    for row, yy in enumerate(range(y,b+1,3)):
        dx = (row % 2) * 3
        for col, xx in enumerate(range(x-3+dx,r+1,6)):
            if (row + phase) % 4 == 2 and col % 3 == 1:
                xx -= 1
            left, right = max(x,xx), min(r,xx+4)
            color = stones[(col+row*2+phase) % len(stones)]
            s.box(color,left,yy,right,min(b,yy+1))
            if right-left >= 3 and (row+col+phase) % 3 == 1:
                s.box(FAWN if warm else SLATE2,left+1,yy,right-1,yy)


def plinth(s, x, y, r, b, phase=0):
    s.box(WALNUT, x,y,r,b)
    masonry(s, x+1,y+1,r-1,b-1,phase=phase)
    s.path(LOAM,(x,y),(r,y))
    s.path(FAWN,(x+2,y+1),(x+8,y+1))


def beam(s, x, y, r, b):
    s.box(PEAT,x,y,r,b)
    s.box(MIDWOOD,x,y,max(x,r-1),max(y,b-1))
    if r-x > b-y:
        s.box(BARK,x+1,y,r-2,y)
    else:
        s.box(BARK,x,y+1,x,b-2)


def plaster(s, x, y, r, b):
    s.box(FLINT,x,y,r,b)
    s.box(FAWN,x+1,y+2,r-2,b-2)
    s.box(CHAFF,x+1,y+3,x+2,b-3)
    s.path(PUTTY,(r-1,y+2),(r-1,b-2))


def glass_window(s, x, y, w=10, h=12, lit=False):
    r, b = x+w-1, y+h-1
    s.box(PEAT,x,y,r,b)
    s.box(HIDE,x+1,y+1,r-1,b-1)
    s.box(OFF,x+2,y+2,r-2,b-2)
    s.box(AMBER if lit else GLASS,x+2,y+2,r-3,b-4)
    s.path(CHAFF if lit else VERD,(x+2,y+2),(x+4,y+2),(x+2,y+4))
    if w >= 9:
        cx = x+w//2
        s.box(MIDWOOD,cx,y+2,cx,b-2)
    s.box(BARK,x+2,y+h//2,r-2,y+h//2)
    s.path(FAWN,(x,y),(r-1,y))
    s.path(BARK,(x-1,b),(r+1,b))
    s.path(PEAT,(x-1,b+1),(r+1,b+1))


def door(s, x, bottom, w=12, h=17):
    t, r = bottom-h+1, x+w-1
    s.shape(PEAT,(x,bottom),(x,t+4),(x+2,t+1),(x+4,t),(r-3,t),
            (r,t+4),(r,bottom))
    s.shape(MIDWOOD,(x+1,bottom-1),(x+1,t+4),(x+4,t+1),(r-4,t+1),
            (r-1,t+4),(r-1,bottom-1))
    s.shape(HIDE,(x+2,bottom-1),(x+2,t+4),(x+5,t+2),(r-4,t+2),
            (r-2,t+5),(r-2,bottom-1))
    s.path(TAN,(x+2,bottom-2),(x+2,t+5),(x+5,t+2),(r-4,t+2))
    for xx in range(x+5,r-1,3):
        s.path(BARK,(xx,t+4),(xx,bottom-1))
    for yy in (t+6,bottom-5):
        s.path(DARKWOOD,(x+2,yy),(x+5,yy))
        s.dots(IRON,(x+3,yy))
    s.box(DARKWOOD,r-4,bottom-7,r-3,bottom-6)
    s.dots(GOLD,(r-4,bottom-7))
    s.path(FAWN,(x-1,bottom-1),(r+1,bottom-1))
    s.path(SLATE1,(x-2,bottom),(r+1,bottom))
    s.path(PEWTER,(x+1,bottom),(x+6,bottom))


def chimney(s, x, y, depth=10, smoke=True):
    if smoke:
        s.path(PEWTER,(x+3,y-1),(x+3,y-3),(x+1,y-5),(x+1,y-7),(x+4,y-8),
               width=2)
        s.path(CHALK,(x+1,y-6),(x+1,y-7),(x+4,y-8))
        s.path(SLATE2,(x+4,y-1),(x+4,y-3),(x+3,y-4))
    s.box(PEAT,x,y,x+7,y+depth)
    masonry(s,x+1,y+3,x+5,y+depth-1,phase=x)
    s.box(LOAM,x+6,y+2,x+6,y+depth-1)
    s.box(MIDWOOD,x-1,y,x+8,y+2)
    s.box(PEWTER,x-1,y,x+7,y)
    s.path(SLATE0,(x+1,y),(x+5,y))


def flowerbox(s, x, y, w=10):
    r = x+w-1
    s.box(PEAT,x,y+2,r,y+5)
    s.box(BARK,x+1,y+2,r-1,y+4)
    s.path(TAN,(x,y+2),(r,y+2))
    s.path(JUN,(x,y+1),(r,y+1))
    s.path(LEAF,(x+1,y),(x+3,y+1))
    s.path(OLIVE,(r-3,y+1),(r-1,y))
    s.box(MADDER,x+2,y-1,x+3,y)
    s.box(APRICOT,r-4,y-2,r-3,y-1)
    s.dots(LINEN,(x+2,y-1),(r-4,y-2))


def lantern(s, x, y):
    s.path(PEAT,(x-2,y),(x+2,y),(x+2,y+2))
    s.shape(SLATE0,(x+2,y+1),(x+5,y+3),(x+4,y+8),(x+1,y+8),(x,y+3))
    s.box(AMBER,x+1,y+4,x+4,y+6)
    s.box(LINEN,x+1,y+4,x+2,y+5)
    s.path(HIDE,(x+3,y+4),(x+3,y+6))
    s.path(IRON,(x+1,y+2),(x+3,y+2))


def sign(s, x, y, kind):
    s.path(PEAT,(x-5,y+4),(x-1,y),(x+11,y),(x+11,y+1))
    s.path(IRON,(x-1,y),(x+9,y))
    s.path(SLATE0,(x+2,y+1),(x+2,y+4))
    s.path(SLATE0,(x+9,y+1),(x+9,y+4))
    s.shape(PEAT,(x+1,y+3),(x+10,y+3),(x+12,y+5),(x+12,y+15),
            (x+10,y+17),(x+1,y+17),(x-1,y+15),(x-1,y+5))
    s.box(MIDWOOD,x,y+5,x+11,y+15)
    s.box(HIDE,x+1,y+5,x+10,y+14)
    s.path(TAN,(x+1,y+14),(x+1,y+5),(x+10,y+5))
    s.path(BARK,(x+2,y+8),(x+9,y+8))
    s.path(BARK,(x+2,y+13),(x+9,y+13))
    if kind == "coin":
        s.oval(WALNUT,x+2,y+6,x+9,y+13)
        s.oval(AMBER,x+2,y+6,x+8,y+12)
        s.path(GOLD,(x+3,y+10),(x+3,y+8),(x+4,y+7),(x+6,y+7))
        s.path(CHAFF,(x+5,y+8),(x+5,y+11))
    elif kind == "tankard":
        s.path(WALNUT,(x+7,y+8),(x+10,y+8),(x+10,y+11),(x+7,y+11))
        s.path(CHAFF,(x+8,y+8),(x+9,y+8),(x+9,y+10),(x+8,y+10))
        s.box(FAWN,x+2,y+7,x+7,y+12)
        s.box(LINEN,x+2,y+7,x+6,y+8)
        s.box(LOAM,x+4,y+9,x+4,y+11)
        s.path(PEAT,(x+3,y+13),(x+7,y+13))
    else:
        s.path(CHAFF,(x+7,y+8),(x+9,y+8),(x+9,y+11),(x+7,y+11))
        s.box(CHALK,x+3,y+7,x+7,y+12)
        s.box(LINEN,x+3,y+7,x+6,y+8)
        s.box(LOAM,x+4,y+9,x+4,y+11)
        s.path(PEAT,(x+3,y+13),(x+7,y+13))

