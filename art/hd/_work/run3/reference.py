from PIL import Image, ImageDraw
from catalogue import ART, WORK, SIZES

sheet = Image.new("RGB", (1000, 1020), "#847958")
draw = ImageDraw.Draw(sheet)
for i, key in enumerate(SIZES):
    x, y = i % 4 * 250, i // 4 * 204
    draw.text((x+8, y+8), key, fill="white")
    path = ART / "sprites" / f"{key}.png"
    if path.exists():
        with Image.open(path) as src:
            print(key, src.size, src.getbbox())
            src = src.resize((src.width*4, src.height*4), Image.Resampling.NEAREST)
            sheet.paste(src, (x+(250-src.width)//2,y+194-src.height), src)
sheet.save(WORK / "reference.png")
