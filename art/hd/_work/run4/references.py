from common import ART, WORK, SIZES
from PIL import Image, ImageDraw

canvas = Image.new("RGB", (1140, 1020), "#465747")
draw = ImageDraw.Draw(canvas)
x, y, row = 10, 10, 0
for name in SIZES:
    source = Image.open(ART / "sprites" / (name + ".png")).convert("RGBA")
    image = source.resize((source.width * 3, source.height * 3), Image.Resampling.NEAREST)
    width = max(image.width + 15, 145)
    if x + width > canvas.width:
        x, y, row = 10, y + row + 12, 0
    draw.text((x, y), name, fill="white")
    canvas.paste(image, (x, y + 17), image)
    x += width
    row = max(row, image.height + 17)
canvas.crop((0, 0, canvas.width, y+row+10)).save(WORK / "references.png")

