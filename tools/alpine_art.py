"""Generate original alpine relief and crag sheets. Run with Python, numpy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/hd/woodland"
rng = np.random.default_rng(72365)


def palette(s):
    return np.array([list(bytes.fromhex(c)) for c in s.split()], dtype=np.uint8)


def noise(x, y, size):
    # Periodic value noise. Integer lattice sizes make the terrain wrap at both edges.
    grid = rng.standard_normal((size, size))
    u, v = x * size, y * size
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    a, b = u-i, v-j
    a, b = a*a*(3-2*a), b*b*(3-2*b)
    top = grid[j % size, i % size]*(1-a) + grid[j % size, (i+1) % size]*a
    bot = grid[(j+1) % size, i % size]*(1-a) + grid[(j+1) % size, (i+1) % size]*a
    return top*(1-b) + bot*b


def terrain():
    n = 384
    y, x = np.mgrid[:n, :n] / n
    u = x + noise(x,y,7)*.013
    v = y + noise(x,y,6)*.009
    height = sum((1-abs(noise(u,v,k)))*26/k for k in (5,11,24,54,110))
    slope = height - np.roll(height, (1,2), (0,1))
    # Striated shale ribs connect the larger y-sorted silhouettes.
    ridge = abs(noise(u,v,8) + noise(u,v,17)*.27)
    ribs = np.exp(-ridge*2.4) * np.clip(noise(x,y,6)+.55,0,1)
    value = slope*.95 + height*.2 + noise(x,y,10)*.48 + rng.normal(0,.12,x.shape)
    value += (ribs-np.roll(ribs, (3,4), (0,1))) * 3.2
    stone = palette("303745 394250 404b56 48545c 535e62 616b6e 777f7d 95958a")
    col = stone[np.clip(np.floor(value+2.7).astype(int),0,7)]
    moss = (noise(x,y,16)+noise(x,y,58)*.35 > 1.04) & (slope > -.3)
    col[moss] = palette("424f48 515e4c 656e51 828159")[np.clip(value[moss].astype(int),0,3)]
    img = Image.fromarray(col)
    pen = ImageDraw.Draw(img)
    for _ in range(370):
        i,j = rng.integers(4,n-4,2)
        for k in range(rng.integers(1,5)):
            a,b = i+rng.integers(-3,4),j+rng.integers(-3,4)
            w = rng.integers(1,4)
            pen.line((a,b+1,a+w,b+1), "#333e46")
            pen.line((a,b,a+w-1,b), "#79807e")
    img.save(OUT/"alpine_bed.png")
    img.crop((0,0,96,24)).save(OUT/"mountain.png")


# Groups of summits: horizontal offset, depth, height and horizontal radius.
groups = [
    [(-17,1,26,32),(9,-3,34,37),(27,6,18,24)],
    [(-8,1,36,43),(19,0,28,31)],
    [(-24,0,18,26),(-3,-5,29,35),(17,2,30,36)],
    [(-11,0,42,39),(4,6,25,32),(28,0,17,21)],
    [(-22,1,36,33),(5,0,58,48),(27,6,30,26)],
    [(-7,0,53,47),(16,-4,49,36),(-27,6,24,29)],
    [(-18,0,48,35),(-3,-4,41,36),(17,0,46,38)],
    [(-13,-3,63,42),(9,4,40,39),(30,0,25,24)],
    [(-20,-1,48,33),(4,0,79,49),(24,5,42,31)],
    [(-13,0,75,44),(14,0,60,40),(28,5,29,25)],
    [(-22,0,47,32),(-6,-3,65,42),(13,1,70,38)],
    [(-9,0,82,45),(7,3,51,40),(24,5,37,30)]
]


def peak(index, peaks):
    # Orthographic projection of eroded, faceted cones. Paint far slopes first.
    w,h = 120,108
    z,x = np.mgrid[-54:55,:w]
    x = x - w//2
    u,v = x/w,z/w
    dx = noise(u,v,8)*1.9 + noise(u,v,23)*.76
    dz = noise(u,v,9)*1.6 + noise(u,v,29)*.65
    relief = np.zeros(x.shape)
    for cx,cz,high,radius in peaks:
        a,b = (x-cx+dx),(z-cz+dz)*1.22
        theta = np.arctan2(b,a)
        facets = np.abs(np.sin(theta*4.5 + index))*.25 + np.abs(np.sin(theta*9+cx))*.14
        slope = np.hypot(a,b)*(1+facets)
        if index in (2, 5, 10):
            slope = np.maximum(slope-5, 0)*1.14 + dx*.8
        if index in (4, 9):
            slope = np.maximum(slope-2, 0) + np.sin(b*.4)*1.2
        relief = np.maximum(relief, high*(1-slope/radius))
    relief += (noise(u,v,17)*1.2 + noise(u,v,45)*.65) * np.clip(relief*.28,0,1)
    relief *= np.clip((55-abs(x))/7,0,1)
    relief = np.maximum(0,relief)
    dy,dx = np.gradient(relief)
    light = (dx*.86+dy*.24+.52)/np.sqrt(1+dx*dx+dy*dy)
    shadow = np.zeros_like(light)
    for k in range(1,26):
        shadow = np.maximum(shadow,np.roll(relief,k,axis=1)-relief-k*1.35)
    light -= np.clip(shadow*.19,0,.55)
    # Break up long cliff faces with bands of harder, lighter rock.
    layers = (relief + x*.18 + noise(u,v,9)*1.2) % 10
    light += np.where(layers < 1.8, .11, np.where(layers>8.5,-.09,0))
    level = light*3.8+3.55+relief*.016+noise(u,v,45)*.32
    rock = palette("232839 2b3041 343c50 404b60 515e71 687586 858c94 a2a19c c1b8a4 e0cda9")
    snow = palette("465975 526a8a 63819f 7896b3 90b1cb b4d0df d1e5ed ecf5f1 fff8e5 fff9eb")
    cap = relief + 4*noise(u,v,13) + 2*noise(u,v,43) + 3*dy > 32 + (index%3)*3
    shade = np.clip(level.astype(int),0,9)
    color = rock[shade]
    color[cap] = snow[shade[cap]]
    out = np.zeros((h,w,4),dtype=np.uint8)
    # Contact shadow sits beneath the talus rather than the prop origin.
    sy,sx = np.mgrid[:h,:w]
    falloff = ((sx-62)/58)**2 + ((sy-88)/15)**2
    out[:,:,:3] = (23,29,42)
    out[:,:,3] = (np.clip(1-falloff,0,1)*150).astype(np.uint8)
    for r in range(len(z)):
        base = 85+round((r-54)*.41)
        for i in np.where(relief[r]>2.2)[0]:
            top = max(1,base-round(relief[r,i]))
            bottom = min(base+1,top+max(2,int(abs(dy[r,i]))+3))
            out[top:bottom,i,:3] = color[r,i]
            out[top:bottom,i,3] = 255
    # Broken rock ledges, mossy scree and a few dwarf firs at the foot.
    img = Image.fromarray(out)
    pen = ImageDraw.Draw(img)
    for _ in range(78):
        a = int(rng.integers(8,112))
        b = int(96-abs(a-60)*.19+rng.normal(0,2.3))
        size = int(rng.integers(1,5))
        pen.polygon([(a-size,b),(a-1,b-size),(a+size,b-2),(a+size,b+1),(a-size,b+1)],"#404957")
        pen.line((a-size,b-1,a-1,b-size,a+1,b-size),rng.choice(["#76818a","#697460","#566457","#90938a"]))
    for _ in range(10 if index<8 else 4):
        a = int(rng.integers(11,109))
        b = int(96-abs(a-60)*.18+rng.normal(0,2))
        size = int(rng.integers(5,15))
        pen.line((a,b-size,a,b),"#242e39")
        for j in range(2,size-1,2):
            reach = 1+j//5
            pen.line((a-reach,b-size+j+1,a,b-size+j,a+reach,b-size+j+1),"#20333c",2)
            pen.line((a-reach,b-size+j,a,b-size+j-1),"#526c55")
    return img


if __name__ == "__main__":
    terrain()
    sheet = Image.new("RGBA",(120*len(groups),108))
    for i, group in enumerate(groups):
        sheet.paste(peak(i,group),(120*i,0))
    sheet.save(OUT/"crag.png")
