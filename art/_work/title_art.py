"""Paint and assemble the title vista at its native pixel grid."""
from functools import lru_cache
from math import hypot, sin
from random import Random

import numpy as np
from PIL import Image, ImageDraw

from title_wordmark import ART, PAL, build as build_wordmarks

OUT = ART / "title"
HD = ART / "hd"
OX, OY = 200, 65
W, H = 1040, 490
SIZE = (W, H)
RNG = Random(191)
RAMP = np.array([(*color, 255) for color in PAL], dtype=np.uint8)
Y, X = np.mgrid[-OY:H - OY, -OX:W - OX]
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])
GRAIN = np.random.default_rng(518).random(SIZE[::-1])
DITHER = (BAYER[(Y+OY) % 4, (X+OX) % 4] + GRAIN * 4) / 20


def blank():
    return Image.new("RGBA", SIZE)


def rgb(index, alpha=255):
    return (*PAL[index], alpha)


def XY(p):
    return round(p[0]) + OX, round(p[1]) + OY


def polygon(im, points, color):
    ImageDraw.Draw(im).polygon([XY(p) for p in points], fill=rgb(color))


def line(im, points, color, width=1):
    ImageDraw.Draw(im).line([XY(p) for p in points], fill=rgb(color), width=width)


def box(im, bounds, color):
    x, y, u, v = bounds
    ImageDraw.Draw(im).rectangle((XY((x,y)), XY((u,v))), fill=rgb(color))


def ellipse(im, bounds, color):
    x, y, u, v = bounds
    ImageDraw.Draw(im).ellipse((XY((x,y)), XY((u,v))), fill=rgb(color))


def mask(points):
    im = Image.new("L", SIZE)
    ImageDraw.Draw(im).polygon([XY(p) for p in points], fill=255)
    return im


def paint(im, region, material):
    im.paste(material, (0, 0), region)


def dither(indices, values, pattern=DITHER):
    low = np.floor(np.clip(values, 0, len(indices) - 1)).astype(int)
    high = np.minimum(low + 1, len(indices) - 1)
    colors = np.array(indices)[np.where(values - low > pattern, high, low)]
    return Image.fromarray(RAMP[colors])


def curve(points, step=2):
    result = []
    for i, (b, c) in enumerate(zip(points, points[1:])):
        a, d = points[max(0, i-1)], points[min(len(points)-1, i+2)]
        count = max(2, round(hypot(c[0]-b[0], c[1]-b[1]) / step))
        for j in range(count):
            t = j / count
            result.append(tuple(.5 * (2*q + (-p+r)*t + (2*p-5*q+4*r-s)*t*t +
                                       (-p+3*q-3*r+s)*t*t*t)
                                for p,q,r,s in zip(a,b,c,d)))
    return result + [points[-1]]


def ridge(points):
    return curve(points) + [(points[-1][0], H - OY), (points[0][0], H - OY)]


def save(im, name):
    # Composited contact shadows can introduce off-ramp RGB values.
    # Bring those pixels back to a swatch while keeping the coverage mask.
    pixels = np.array(im)
    painted = pixels[:, :, 3] > 0
    colors, indices = np.unique(pixels[painted, :3], axis=0, return_inverse=True)
    swatches = RAMP[:, :3].astype(np.int32)
    distance = ((colors[:, None, :] - swatches[None, :, :]) ** 2).sum(axis=2)
    pixels[painted, :3] = swatches[np.argmin(distance, axis=1)][indices]
    Image.fromarray(pixels).save(OUT / (name + ".png"), optimize=True)


@lru_cache(maxsize=None)
def source(group, name):
    return Image.open(HD / group / (name + ".png")).convert("RGBA")


def relight(im, swaps):
    colors = dict(swaps)
    result = im.copy()
    result.putdata([rgb(colors.get(LOOKUP[p[:3]], LOOKUP[p[:3]]), p[3]) if p[3] else (0,0,0,0)
                    for p in im.getdata()])
    return result


LOOKUP = {c: i for i, c in enumerate(PAL)}
LEAF_HAZE = [(0,40),(12,8),(32,44),(13,3),(33,41),(14,41),(34,4),(15,4),(35,4),
             (16,42),(17,40),(18,8),(19,3),(20,41),(37,3),(38,41)]
TWILIGHT = [(7,22),(22,30),(27,21),(26,20),(46,38),(25,37),(24,23),(19,37),
            (4,41),(16,35),(35,15),(15,34),(34,14),(14,33),(33,13),(13,32)]


@lru_cache(maxsize=None)
def prop(name, size=1., variant=0, swaps=(), group="sprites"):
    im = source(group, name)
    if group == "tiles":
        im = im.crop((24*variant, 0, 24*(variant+1), 24))
    elif name in ("tree_large", "pine", "boulder"):
        w = im.width // (4 if name == "boulder" else 3)
        im = im.crop((w*variant, 0, w*(variant+1), im.height))
    if swaps:
        im = relight(im, swaps)
    return im.resize((max(1, round(im.width*size)), max(1, round(im.height*size))),
                     Image.Resampling.NEAREST)


def place(canvas, im, x, y):
    canvas.alpha_composite(im, XY((x-im.width//2, y-im.height+1)))


def terrain_texture(name, swaps=()):
    a = np.stack([np.asarray(prop(name, 1., i, swaps, "tiles")) for i in range(4)])
    # Vary each tile's motif and offset alternate rows.
    u = X + 7 * (Y // 24 % 2)
    variant = (u//24 * 13 + Y//24 * 23 + (u//24 * (Y//24)) // 3) % 4
    return Image.fromarray(a[variant, Y % 24, u % 24])


def sky():
    slope = 8*np.cos((X-115)/164) + 7*np.sin((X+Y)/240)
    height = np.interp(Y + slope, [-65, 0, 53, 95, 130, 160, 205], [0, .72, 1.4, 2.9, 4.1, 5.4, 6])
    warmth = 1.05 * np.exp(-((X - 115) / 315)**2 - ((Y - 140) / 46)**2)
    moon_dist = np.hypot(X - 563, Y - 59)
    halo = 1.22 * np.exp(-((moon_dist / 35)**1.4)) + .24 * np.exp(-moon_dist / 53)
    im = dither([0,8,44,9,2,31,25,39], height + warmth, .54*DITHER + .46*GRAIN)
    moonlight = dither([8,44,9,45,10], .20 + halo*2.5)
    scatter = np.clip(halo * .7 - .12, 0, .73)
    im.paste(moonlight, mask=Image.fromarray(np.uint8((scatter > DITHER)*255)))
    moon = moon_dist <= 27
    maria = (
        .8 * np.exp(-(((X-557)/12)**2+((Y-65)/10)**2)) +
        .6 * np.exp(-(((X-569)/8)**2+((Y-53)/11)**2)) +
        .7 * np.exp(-(((X-547)/9)**2+((Y-49)/6)**2)))
    moon_shade = 2.98 - 2.3*maria - np.maximum((X-570)*.05, 0) + (GRAIN-.5)*.3
    im.paste(dither([42,5,6,7], moon_shade), mask=Image.fromarray(np.uint8(moon*255)))
    line(im, [(540,48),(543,43),(548,39),(555,34),(563,33),(570,34)], 7)
    save(im, "sky")


def stars():
    im = blank()
    stars_rng = Random(270)
    for _ in range(198):
        x, y = stars_rng.randrange(-200,840), stars_rng.randrange(-60,122)
        if stars_rng.randrange(140) < max(0,y) or hypot(x-563,y-59) < 35:
            continue
        pen = ImageDraw.Draw(im)
        b = stars_rng.choice([42,43,6,7])
        pen.point(XY((x,y)), fill=rgb(b))
        if b == 7 and stars_rng.random() < .12:
            line(im, [(x-1,y),(x+1,y)], 42)
            line(im, [(x,y-2),(x,y+2)], 43)
            pen.point(XY((x,y)), fill=rgb(7))
    save(im, "stars")


def clouds():
    im = blank()
    # Thin leading edges and low-lit undersides, broken with a stippled fringe.
    banks = [
        [(-245,77),(-138,71),(-101,62),(-44,64),(-2,78),(17,82),(58,84),
         (12,90),(-53,87),(-91,82),(-169,85),(-220,89)],
        [(-102,116),(-11,106),(44,107),(86,98),(149,102),(173,109),(196,111),
         (235,113),(189,119),(121,121),(56,117),(-9,121),(-82,120)],
        [(35,129),(83,125),(129,125),(180,128),(235,125),(291,128),(336,136),
         (391,138),(310,143),(246,138),(204,135),(119,138),(63,136)],
        [(355,90),(408,85),(459,89),(495,85),(532,85),(565,90),(602,86),(648,92),
         (695,91),(735,96),(679,102),(634,99),(565,100),(525,95),(469,98),(418,94)],
        [(553,124),(600,113),(651,117),(672,111),(709,107),(784,111),(861,117),
         (824,123),(753,121),(714,125),(671,121),(631,127),(586,130)],
        [(235,53),(269,47),(303,48),(334,42),(367,47),(418,50),(453,55),(402,57),
         (381,54),(321,57),(281,54)],
    ]
    for i, points in enumerate(banks):
        region = mask(curve(points + [points[0]]))
        inside = np.asarray(region) != 0
        z = np.clip((Y - min(y for x,y in points)) /
                    (max(y for x,y in points) - min(y for x,y in points)), 0, 1)
        grain = .22*np.sin(X/12+Y/4) + .16*np.sin(X/31-Y/2)
        shades = [8,44,3,2,31] if i in (0,3,5) else [44,3,2,31,46]
        visible = (DITHER < (.34 + .7 * np.sin(np.pi * z))) & inside
        paint(im, Image.fromarray(np.uint8(visible*255)), dither(shades, z*4 + grain))
    save(im, "clouds")


def mountains():
    im = blank()
    # Irregular escarpments with separate sides and snow following the gullies.
    distant = [(-225,155),(-150,137),(-104,139),(-65,122),(-35,131),(11,110),(42,119),
               (74,106),(101,110),(131,91),(161,109),(178,116),(206,109),(239,131),
               (275,136),(305,146),(349,123),(376,137),(422,129),(466,118),(500,127),
               (525,117),(569,142),(593,139),(631,124),(655,136),(706,119),(757,137),
               (790,130),(860,155)]
    color = dither([3,41,4,42,31], 2.4 + .6*np.sin(X/95) - .028*(Y-115) +
                   .30*np.sin(X/17 + Y/9))
    paint(im, mask(distant + [(860,240),(-225,240)]), color)
    foreground = [
        (-222,176),(-188,157),(-155,140),(-137,143),(-108,116),(-89,131),(-80,127),
        (-51,145),(-32,140),(-5,122),(9,118),(31,92),(45,100),(59,118),(74,119),
        (86,111),(103,126),(114,126),(138,145),(173,143),(205,157),(215,151),(251,156),
        (275,144),(290,150),(330,168),(358,155),(375,156),(410,141),(438,156),
        (459,146),(481,157),(530,168),(562,148),(600,161),(625,145),(646,152),(657,141),
        (670,143),(702,107),(716,118),(724,118),(745,137),(770,132),(796,148),(862,161)]
    material = dither([8,3,41,4], 2.25 - (Y-103)*.014 + .26*np.sin(X/37) +
                      .65*np.sin(X/24+Y/8)*np.sin(Y/29))
    paint(im, mask(foreground + [(865,245),(-225,245)]), material)
    faces = [
        ([(31,92),(45,100),(62,122),(83,135),(107,151),(91,147),(67,130),(53,125),(45,112)], 3),
        ([(31,92),(9,118),(-5,122),(-17,133),(4,127),(-17,150),(12,136),(18,115)], 42),
        ([(31,92),(23,104),(26,110),(20,119),(34,112),(44,117),(41,105),(45,100)], 43),
        ([(86,111),(76,123),(87,120),(96,127),(103,126)], 42),
        ([(-108,116),(-128,135),(-117,131),(-112,133),(-108,127),(-89,131)], 5),
        ([(702,107),(699,119),(682,137),(697,129),(705,139),(704,122),(722,126),(716,118)], 6),
        ([(702,107),(716,118),(724,118),(745,137),(759,158),(735,146),(726,133)], 41),
        ([(138,145),(163,144),(186,163),(169,157),(158,150),(135,156)], 41),
    ]
    for pts, i in faces:
        paint(im, mask(pts), dither([i, {3:41,42:4,43:5,6:43,5:42,41:4}[i]],
                                    .35 + .24*np.sin(X/5 + Y/4)))
    for pts in [[(25,105),(18,114),(16,123),(2,140),(-13,148)],
                [(11,126),(2,133),(-24,146),(-35,149)],
                [(40,111),(49,122),(49,130),(69,147)],
                [(695,121),(688,135),(671,153),(653,161)],
                [(-102,129),(-104,138),(-133,154),(-148,157)]]:
        line(im, pts, 42)
    save(im, "far")


def path_edges(path, widths):
    length = len(path)
    radius = np.interp(np.arange(length), np.linspace(0, length-1, len(widths)), widths)
    upper, lower = [], []
    for i, (x, y) in enumerate(path):
        a, b = path[max(0, i-1)], path[min(length-1, i+1)]
        vx, vy = b[0]-a[0], b[1]-a[1]
        size = max(.01, hypot(vx, vy))
        dx, dy = vy/size * radius[i], -vx/size * radius[i]
        upper.append((x+dx, y+dy))
        lower.append((x-dx, y-dy))
    return upper, lower


def strips(path, widths):
    hi, lo = path_edges(path, widths)
    return hi + lo[::-1]


def film(canvas, x, y, r, tint, power):
    distance = np.hypot(X-x, (Y-y)*1.2) / r
    alpha = np.uint8(np.maximum(1 - distance, 0)**2 * power)
    glow = Image.new("RGBA", SIZE, rgb(tint))
    glow.putalpha(Image.fromarray(alpha))
    canvas.alpha_composite(glow)


def land():
    im = blank()
    rolling = [
        [(-222,179),(-107,152),(-18,147),(71,166),(152,157),(227,152),(286,175),
         (367,172),(438,147),(495,153),(575,145),(655,151),(746,169),(862,148)],
        [(-222,194),(-119,179),(-38,158),(39,168),(111,181),(163,173),(230,188),
         (268,194),(302,184),(352,179),(397,161),(452,158),(499,154),(557,149),
         (615,158),(687,187),(755,198),(862,181)],
        [(-222,265),(-132,203),(-68,196),(-3,210),(51,211),(99,222),(149,231),
         (199,236),(267,213),(327,207),(379,211),(454,199),(522,190),(583,181),
         (634,183),(710,203),(767,230),(862,234)]]
    materials = [
        dither([44,3,41,4], 2.6 - (Y-143)*.026 + .23*np.sin(X/16+Y/5)),
        dither([8,12,32,3,41], 2.95 - (Y-148)*.019 + .40*np.sin(X/72+Y/11)),
        dither([12,32,13,33,14], 2.65 - (Y-186)*.006 + .55*np.sin(X/66+Y/25)
               + .36*np.sin(X/29-Y/17))]
    for pts, material in zip(rolling, materials):
        paint(im, mask(ridge(pts)), material)

    # Foreshortened fields with ploughed rows following the contour.
    fields = [
        ([(-184,209),(-123,189),(-65,186),(-12,202),(60,213),(20,224),(-76,219),(-138,232)], [12,32,13], 33),
        ([(36,216),(96,214),(133,218),(162,231),(123,249),(48,248),(-24,243)], [32,13,33], 34),
        ([(287,208),(332,186),(378,187),(404,198),(366,216),(312,226)], [32,13,28], 47),
        ([(278,238),(316,221),(377,213),(396,224),(370,245),(321,252),(280,259)], [13,28,47], 29),
        ([(631,190),(664,188),(702,204),(760,214),(773,230),(731,236),(682,220),(627,215)], [32,13,33], 34),
        ([(581,228),(617,212),(656,223),(700,242),(684,257),(645,251),(590,245)], [13,33,14], 34),
        ([(685,304),(743,284),(799,283),(850,293),(864,324),(818,342),(742,337)], [12,32,13], 33),
        ([(-198,301),(-140,287),(-83,294),(-41,309),(-76,325),(-150,343),(-206,349)], [12,32,13], 33),
    ]
    for points, shades, furrow in fields:
        region = mask(curve(points + [points[0]]))
        rows = (Y - X*.13 + 5*np.sin(X/42) + 2*np.cos(X/17))
        rows %= (2.5 + np.maximum(Y-170, 0)*.028)
        color = np.where(rows < .65, furrow, np.array(shades)[
            np.clip((1.2 + .6*np.sin(X/31-Y/18) + GRAIN).astype(int), 0, 2)])
        paint(im, region, Image.fromarray(RAMP[color]))

    # Stamp individual grit clusters into grassy ground, keeping the horizon quiet.
    pen = ImageDraw.Draw(im)
    for _ in range(10100):
        x, y = RNG.randrange(-200,840), RNG.randrange(167,425)
        old = im.getpixel(XY((x,y)))
        if not old[3] or old[:3] not in {PAL[n] for n in (12,32,13,33,14)}:
            continue
        a = RNG.choice([12,32,33,34,14,36,37])
        if y < 225 and a in (34,36,37):
            continue
        length = RNG.choices([0,1,2,4], [4,5,3,1])[0]
        u, v = XY((x,y))
        pen.line((u,v,u+length,v), fill=rgb(a))
        if length >= 2:
            pen.point((u+1,v-1), fill=rgb(33 if a != 33 else 34))

    river = curve([(305,152),(298,163),(310,174),(286,190),(250,210),(242,229),
                   (259,250),(238,270),(214,290),(217,310),(271,344),(245,381),
                   (162,430)])
    widths = [1,2,4,6,8,11,13,17,22,27,30,35,40]
    polygon(im, strips(river, [w+3 for w in widths]), 12)
    polygon(im, strips(river, [w+1 for w in widths]), 29)
    water_mask = mask(strips(river, widths))
    values = 2.15 + .5*np.sin(X/24 - Y/19) + .26*np.cos(X/9+Y/6) + .35*np.sin(Y*1.12+X*.1)
    paint(im, water_mask, dither([8,44,9,45,10], values))
    for _ in range(1040):
        x, y = RNG.randrange(145,324), RNG.randrange(157,425)
        length = RNG.randrange(1, max(2, (y-135)//12))
        if water_mask.getpixel(XY((x,y))) and water_mask.getpixel(XY((x+length,y))):
            line(im, [(x,y),(x+length,y)], RNG.choice((44,9,45,45,10,11,42)))
    return im, water_mask


ROAD = [(-220,399),(-135,367),(-43,333),(54,314),(146,303),(214,297),
        (285,290),(366,284),(447,280),(521,283),(595,279),(671,267),(750,268),(863,293)]
BRIDGE_FRONT = (182, 289, 282, 331)


def roads(im):
    track = curve(ROAD)
    widths = [29,26,23,18,15,14,14,14,14,14,14,14,16,19]
    towns = curve([(414,284),(452,269),(467,249),(468,227),(495,211),(526,203),(579,200)])
    dirt = terrain_texture("road", ((19,37),(20,38),(21,39),(30,29)))
    for path, w in ((towns,[11,10,8,7,7,6,5]), (track,widths)):
        polygon(im, strips(path,[v+3 for v in w]), 32)
        polygon(im, strips(path,[v+1 for v in w]), 28)
        paint(im, mask(strips(path,w)), dirt)
    # Two embedded wheel tracks, broken by the existing cart-rut and puddle motifs.
    for lane in (-1, 1):
        coords = [(x, y+lane*(6 + (max(298,y)-298)*.075)) for x,y in track]
        for j in range(0, len(coords)-17, 17):
            line(im, coords[j:j+RNG.randrange(7,18)], 38, 2)
            line(im, [(x,y+1) for x,y in coords[j:j+RNG.randrange(5,14)]], 39)
    for j, (x,y) in enumerate(track[9::12]):
        name = ("decal_road_pebbles","decal_ruts_h","decal_road_puddle","decal_hoofprints",
                "decal_road_crack")[j % 5]
        place(im, prop(name, 1., j%4, (), "tiles"), x, y+(j%3)*5+9)
    court = [(407,201),(442,184),(476,181),(506,184),(543,183),(576,185),(599,198),
             (575,213),(541,211),(503,218),(454,222),(420,216)]
    polygon(im, curve(court+[court[0]]), 28)
    paint(im, mask(curve(court+[court[0]])), terrain_texture("street", tuple(TWILIGHT)))


def bridge_rail(im, posts, front=False):
    cap, face, shade = (21, 38, 36) if front else (39, 37, 18)
    # Open gaps between the deck and rails expose the approaches and the river.
    line(im, [(x,y-8) for x,y in posts], shade, 3)
    line(im, [(x,y-9) for x,y in posts], face)
    line(im, [(x,y-10) for x,y in posts], cap)
    line(im, [(x,y-4) for x,y in posts], shade, 2)
    line(im, [(x,y-5) for x,y in posts], face)
    for x, y in posts:
        box(im, (x-1,y-11,x+2,y), 17)
        line(im, [(x-1,y-10),(x-1,y-1)], face)
        line(im, [(x,y-10),(x,y-1)], 38)
        line(im, [(x-2,y-11),(x+2,y-11)], cap)
        line(im, [(x,y-8),(x,y-8)], 18)
        box(im, (x-1,y,x+2,y+1), shade)


def bridge(im, water):
    # The road surface is the deck. The original dirt, ruts and grit carry
    # straight across, with timber curbs along its two unsupported edges.
    back_posts = [(183,286),(198,285),(213,283),(229,282),(246,280),(258,279)]
    near_posts = [(190,313),(205,312),(221,310),(237,309),(253,307),(270,306)]
    line(im, back_posts, 18, 2)
    line(im, [(x,y+1) for x,y in back_posts], 38)
    bridge_rail(im, back_posts)

    # Shade the water under the span and let the streaks emerge as it widens.
    curb = 313 - (X-190)*.09
    shadow = np.asarray(water) * (Y > curb) * np.maximum(1 - np.abs(Y-curb-4)/12, 0)
    shade = Image.fromarray(np.uint8(shadow * .79))
    shade_color = Image.new("RGBA", SIZE, rgb(8))
    paint(im, shade, shade_color)

    front = blank()
    # Cut the opening out of the stone face so the real river continues under it.
    opening = [(200,331),(201,323),(205,320),(213,317),(224,315),(238,314),
               (251,313),(260,315),(266,318),(269,331)]
    polygon(front, near_posts + [(279,318),(270,322),(257,320),(202,326),(186,324)], 28)
    polygon(front, [(190,315),(199,314),(199,323),(189,324),(186,322)], 47)
    polygon(front, [(269,307),(274,309),(279,318),(270,321),(265,315)], 47)
    for a, b in [
        ((189,318),(204,317)), ((186,322),(203,321)), ((265,312),(275,311)),
        ((267,316),(278,315)), ((271,319),(277,318)), ((194,315),(194,317)),
        ((197,319),(197,321)), ((190,322),(190,324)), ((271,313),(271,315)),
        ((274,316),(274,318)),
    ]:
        line(front, [a,b], 36)
    curve_edge = opening[1:-1]
    line(front, [(x,y-2) for x,y in curve_edge], 29, 3)
    for x, y in curve_edge:
        line(front, [(x,y-3),(x,y-1)], 47)
    polygon(front, [(234,309),(240,308),(240,311),(236,312)], 30)
    line(front, curve_edge, 17, 2)
    front.paste((0,0,0,0), (0,0), mask(opening))
    # The near curb and railing are drawn over the caravan as it crosses.
    line(front, [(x,y+1) for x,y in near_posts], 18, 2)
    line(front, near_posts, 38)
    bridge_rail(front, near_posts, front=True)
    x, y, right, bottom = BRIDGE_FRONT
    save(front.crop((*XY((x,y)), *XY((right,bottom)))), "bridge_front")


def features(im, water):
    lights, glow = blank(), blank()
    back = []
    for x0, x1, y0, count in [(-210,90,178,48), (93,280,186,38), (268,428,185,31),
                               (588,849,180,57)]:
        for _ in range(count):
            x = RNG.randrange(x0,x1)
            y = y0 + round(6*sin(x/49)) + RNG.randrange(-10,19)
            if water.getpixel(XY((max(-200,min(839,x)),y))):
                continue
            back.append((y,x,RNG.choice(("pine","pine","tree_large")),
                         RNG.uniform(.13,.32),RNG.randrange(3),tuple(LEAF_HAZE)))
    for x0, x1, y0, count in [(-215,-38,234,24),(-62,56,232,13),(82,151,226,8),
                               (151,216,251,13),(278,370,200,12),(318,392,250,12),
                               (538,597,236,9),(592,690,205,18),(691,844,235,25)]:
        for _ in range(count):
            x,y = RNG.randrange(x0,x1), y0+RNG.randrange(-19,19)
            if not water.getpixel(XY((max(-200,min(839,x)),y))):
                back.append((y,x,RNG.choice(("pine","tree_large","tree_large")),
                             RNG.uniform(.32,.66),RNG.randrange(3),tuple(TWILIGHT)))
    for y,x,name,size,variant,swaps in sorted(back):
        place(im, prop(name,size,variant,swaps), x,y)
    # Each cottage stays paired with its registered night asset and chimney outlet.
    buildings = [
        ("house_b", 429, 169, .59), ("house", 474, 161, .65),
        ("house_c", 531, 153, .58), ("house_b", 599, 165, .62),
        ("tavern", 462, 192, .77), ("inn", 520, 183, .84),
        ("house", 568, 176, .65), ("stable", 617, 193, .61),
        ("smithy", 566, 212, .86), ("house_c", 407, 199, .69),
        ("market_stall", 488, 213, .70),
    ]
    for name,x,y,size in sorted(buildings, key=lambda entry:entry[2]):
        building = prop(name,size,0,tuple(TWILIGHT))
        place(im, building, x,y)
        at = XY((x-building.width//2, y-building.height+1))
        lights.paste((0,0,0,0), at, building.getchannel("A").point(lambda a: 255 if a > 150 else 0))
        if (HD/"sprites"/(name+"_night.png")).is_file():
            night = prop(name+"_night",size)
            place(lights, night, x,y)
            # Small warm spill for each bank of windows plus broader ground bounce.
            alpha = night.getchannel("A")
            bounds = alpha.getbbox()
            if bounds:
                l,t,r,b = bounds
                film(glow, x+(l+r-night.width)*.5, y-night.height+(t+b)*.5,
                     24 if size > .7 else 16, 26, 80)
    for x,y in [(426,220),(505,220),(587,224),(464,252),(278,282),(648,255)]:
        lamp(im, lights, glow, x,y, .68 if y<240 else .85)
    for name,x,y,size in [("crates",505,213,.7),("barrel",591,200,.64),
                           ("boulder",350,252,.8),("boulder",730,242,1.05),
                           ("boulder",75,286,.72),("boulder",269,341,.75),
                           ("tent",324,337,1.24),("chest",310,342,.77),
                           ("log",347,345,1.)]:
        if name == "log":
            place(im, prop("decal_rotting_log",size,1,(),"tiles"), x,y)
        elif name == "boulder":
            place(im, prop(name,size,1,tuple(TWILIGHT)), x,y)
        else:
            place(im, prop(name,size,0,tuple(TWILIGHT)), x,y)
    return lights, glow


def lamp(base, lights, glow, x, y, size=1.):
    celery = prop("lamp_post",size)
    place(base, relight(celery, [(7,20),(27,19),(22,20),(26,18)]), x,y)
    fire = celery.crop((0,0,celery.width,max(1,round(celery.height*.48))))
    fire.putdata([p if p[3] and p[:3] in [PAL[n] for n in (7,22,26,27,21)] else (0,0,0,0)
                  for p in fire.getdata()])
    lights.alpha_composite(fire, XY((x-celery.width//2,y-celery.height+1)))
    film(glow, x, y-celery.height*.63, 24*size, 26, 141)
    film(glow, x, y+1, 21*size, 21, 55)


def foreground(base, water, lights, glow):
    im, crowns = blank(), blank()
    leafy = tuple(TWILIGHT + [(13,32),(32,12),(12,8),(14,13),(0,40)])
    grasses = ("tall_grass","tall_grass","tall_grass","tall_grass","flowers","berry_bush",
               "decal_toadstools","glowcap","decal_fallen_leaves")
    for _ in range(550):
        x, y = RNG.randrange(-200,840), RNG.randrange(248,424)
        if water.getpixel(XY((x,y))) or (285 < x < 375 and 305 < y < 346):
            continue
        if base.getpixel(XY((x,y)))[:3] not in [PAL[n] for n in (12,32,13,33,14,34)]:
            continue
        if y < 310 and RNG.random() < .52:
            continue
        name = RNG.choice(grasses)
        size = RNG.uniform(.55,1.12) if y < 352 else RNG.uniform(.9,1.73)
        place(im, prop(name,size,RNG.randrange(4),leafy,"tiles"),x,y)
    for x,y,scale,variant in [(-94,484,2.1,0),(-53,457,2.5,1),(632,429,2.52,0),
                              (701,408,2.43,2),(822,393,2.55,1)]:
        oak = prop("tree_large",scale,variant,leafy).copy()
        # Pick out bark in finer clusters inside the enlarged silhouette.
        pen = ImageDraw.Draw(oak)
        for _ in range(154):
            u = RNG.randrange(-16,17) + oak.width//2
            v = RNG.randrange(-round(oak.height*.43),-4) + oak.height-1
            p = oak.getpixel((u,v))
            if p[3] and p[:3] in (PAL[18],PAL[19],PAL[36],PAL[37]):
                pen.line(((u,v),(u+RNG.randrange(0,2),v+RNG.randrange(1,4))),
                         fill=rgb(RNG.choice((17,36,37,19,38))))
        place(crowns, oak, x,y)
    for x,y,size,var in [(-141,476,2.2,0),(670,442,2.5,1),(793,403,2.2,2),(-180,336,1.55,1)]:
        place(crowns, prop("pine",size,var,leafy),x,y)
    for x,y,s,var in [(-71,384,1.8,0),(29,365,1.48,2),(96,355,1.06,1),
                      (523,354,1.34,2),(602,379,1.6,0),(740,395,1.7,1)]:
        place(im, prop("boulder",s,var,leafy),x,y)
        place(im, prop("berry_bush",s,var,leafy,"tiles"),x-15,y+3)
        place(im, prop("flowers",s,var,(),"tiles"),x+17,y+2)
        place(im, prop("tall_grass",s,(var+1)%4,leafy,"tiles"),x+7,y+5)
    # The waystone is hand-pixelled, with an inset brass wayfinding mark.
    polygon(im, [(64,354),(69,345),(75,341),(88,343),(93,348),(93,366),(66,368)], 12)
    polygon(im, [(67,348),(70,335),(76,329),(89,329),(94,335),(95,356),(90,362),(68,360)], 0)
    polygon(im, [(69,347),(72,336),(77,331),(86,332),(89,337),(89,356),(72,358)], 41)
    polygon(im, [(76,333),(87,331),(92,336),(92,353),(88,358),(88,339)], 3)
    line(im, [(71,343),(74,335),(78,332),(84,332)], 5)
    line(im, [(75,347),(79,343),(82,345),(84,342)], 22)
    line(im, [(78,354),(80,351),(84,350)], 29)
    line(im, [(73,355),(76,356),(80,356)], 34)
    place(im, prop("tall_grass",1.4,2,leafy,"tiles"),70,366)
    place(im, prop("flowers",1.05,3,(),"tiles"),96,366)
    lamp(im, lights, glow, 552, 352, 1.68)
    save(crowns, "canopy")
    save(im, "near")


# Each motion row is a 12-cel strip with transparent gutters around foot-anchored HD cels.
# Rows use the same indices in title_screen.gd. Empty columns are outside the loop.
MOTION = [
    ("player_walk",18,24,8,8,2,1.5), ("ox_wagon_walk",33,24,6,6,2,1.52),
    ("pedlar_walk",18,24,8,8,1,1.18), ("pack_mule_walk",21,18,6,6,1,1.22),
    ("hand_cart_walk",21,15,4,4,2,1.15), ("bird_crow",12,12,12,4,0,1.),
    ("bird_gull",12,12,12,4,0,1.), ("bird_sparrow",9,9,12,4,0,1.),
    ("leaf_fall",6,6,4,4,2,1.), ("smoke_puff",12,12,6,6,0,1.),
    ("butterfly",6,6,4,4,1,1.), ("water_glint",12,6,6,6,0,1.),
    ("campfire",21,18,4,1,0,1.12), ("hired_trader_walk",18,24,8,8,2,1.08),
]


def motion():
    atlas = Image.new("RGBA",(12*56,len(MOTION)*40))
    for row,(name,w,h,frames,columns,first_row,scale) in enumerate(MOTION):
        src = source("sprites",name)
        for frame in range(frames):
            u, v = frame%columns*w,(first_row+frame//columns)*h
            if name == "campfire":
                u, v = 0, 0
            cel = src.crop((u,v,u+w,v+h))
            if name == "campfire" and frame:
                # The stone ring is locked. Bend the upper flame independently.
                fire_mask = cel.crop((4,0,16,8))
                cel.paste((0,0,0,0),(4,0,16,8))
                if frame in (2,3):
                    fire_mask = fire_mask.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                cel.alpha_composite(fire_mask,(4 + (-1 if frame==2 else 1),int(frame==3)))
            elif name.endswith("_walk"):
                cel = relight(cel, [(7,22), (22,30), (26,39), (25,37), (39,20)])
            cel = cel.resize((round(w*scale),round(h*scale)),Image.Resampling.NEAREST)
            atlas.alpha_composite(cel,(56*frame+28-cel.width//2,40*(row+1)-cel.height-2))
    save(atlas, "caravan")


def build():
    RNG.seed(191)
    sky()
    stars()
    clouds()
    mountains()
    mid, water = land()
    roads(mid)
    lights, glow = features(mid, water)
    foreground(mid, water, lights, glow)
    bridge(mid, water)
    save(mid, "mid")
    save(lights, "lights")
    save(glow, "glow")
    motion()
    build_wordmarks()


if __name__ == "__main__":
    build()
