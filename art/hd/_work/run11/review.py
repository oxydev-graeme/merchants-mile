"""Contact sheet beside existing art, plus palette, size and frame checks."""
from pathlib import Path
from PIL import Image

HD = Path(__file__).resolve().parents[2]
ART = HD.parent
NAMES = {"copper_finch": (18, 24), "copper_finch_walk": (144, 96), "stranded_cart": (42, 27)}
palette = {p[:3] for p in Image.open(HD / "palette.png").convert("RGBA").getdata()}


def check(path, size):
    im = Image.open(path).convert("RGBA")
    assert im.size == size, (path.name, im.size)
    stray = {p[:3] for p in im.getdata() if p[3]} - palette
    assert not stray, (path.name, stray)
    assert im.getbbox(), path.name
    return im


for name, size in NAMES.items():
    check(HD / "sprites" / f"{name}.png", size)
check(ART / "items" / "debt_ledger.png", (32, 32))
check(ART / "icons" / "debt_ledger.png", (16, 16))
walk = Image.open(HD / "sprites" / "copper_finch_walk.png")
for row in range(4):
    cels = {walk.crop((c*18, row*24, c*18+18, row*24+24)).tobytes() for c in range(8)}
    assert len(cels) >= 6, ("repeated walk cels", row, len(cels))

sheet = Image.new("RGBA", (1000, 940), "#80965B")


def put(path, x, y, scale):
    im = Image.open(path).convert("RGBA")
    im = im.resize((im.width*scale, im.height*scale), Image.Resampling.NEAREST)
    sheet.alpha_composite(im, (x, y))
    return x + im.width + 8


x = 8
for name in ("player", "copper_finch", "pedlar", "hired_trader", "villager_a", "villager_b", "smuggler"):
    x = put(HD / "sprites" / f"{name}.png", x, 8, 6)
put(HD / "sprites" / "copper_finch_walk.png", 8, 165, 5)
x = 8
for name in ("wreck", "stranded_cart", "hand_cart", "abandoned_camp"):
    x = put(HD / "sprites" / f"{name}.png", x, 660, 5)
x = 8
for name in ("letter", "debt_ledger", "parcel", "tea"):
    x = put(ART / "items" / f"{name}.png", x, 805, 4)
    x = put(ART / "icons" / f"{name}.png", x, 837, 4)
sheet.save(HD / "contact_sheet_run11.png")
print("Run 11 checks passed")
