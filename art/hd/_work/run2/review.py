"""Build the before-and-after sheet and the terrain and motion review exports."""
from math import ceil

from PIL import Image, ImageDraw, ImageFont

from draw import HD, WORK, NEAREST

LEGACY = HD.parent
WALKS = {
    'player': (18, 24, 8, 'street'),
    'villager_a': (18, 24, 8, 'town_floor'),
    'villager_b': (18, 24, 8, 'town_floor'),
    'villager_c': (18, 24, 8, 'town_floor'),
    'pedlar': (18, 24, 8, 'road'),
    'hired_trader': (18, 24, 8, 'road'),
    'ghoul': (18, 24, 8, 'grass'),
    'wolf': (21, 15, 6, 'forest_floor'),
    'night_hound': (21, 15, 6, 'forest_floor'),
    'bog_lurker': (24, 21, 6, 'swamp'),
    'sand_scorpion': (18, 15, 6, 'desert_sand'),
}
EXTRAS = {'smuggler': (18, 24, 1, 'forest_floor'), 'torch_held': (9, 18, 3, 'forest_floor')}
INK, PAPER, MUTED = '#e6dbc2', '#262532', '#bbaa83'


def asset(base, name):
    path = base / 'sprites' / (name + '.png')
    if path.exists():
        with Image.open(path) as im:
            return im.convert('RGBA')


def font(size, name):
    for path in (f'C:/Windows/Fonts/{name}.ttf', f'{name}.ttf'):
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            pass
    return ImageFont.load_default(size=size)


def terrain(w, h, ground):
    tile_path = LEGACY / 'tiles' / (ground + '.png')
    with Image.open(tile_path) as source:
        tile = source.convert('RGBA').crop((0, 0, 16, 16)).resize((24, 24), NEAREST)
    canvas = Image.new('RGBA', (w, h))
    for y in range(0, h, 24):
        for x in range(0, w, 24):
            canvas.paste(tile, (x, y))
    return canvas


def scaled(im, factor):
    return im.resize((ceil(im.width * factor), ceil(im.height * factor)), NEAREST)


def motion_review(name, spec):
    w, h, columns, ground = spec
    walking = name in WALKS
    rows = 4 if walking else 1
    art = asset(HD, name + ('_walk' if walking else ''))
    preview = Image.new('RGBA', (columns * (w + 6), rows * (h + 8)), PAPER)
    for row in range(rows):
        flipbook = []
        for phase in range(columns):
            canvas = terrain(w + 6, h + 8, ground)
            frame = art.crop((phase * w, row * h, (phase + 1) * w, (row + 1) * h))
            canvas.alpha_composite(frame, (3, 5))
            x, y = phase * canvas.width, row * canvas.height
            preview.paste(canvas, (x, y))
            flipbook.append(scaled(canvas, 4).convert('RGB'))
        if columns > 1:
            flipbook[0].save(WORK / f'{name}_{row}.gif', save_all=True,
                             append_images=flipbook[1:], duration=100, loop=0, disposal=2)
    scaled(preview, 4).save(WORK / f'{name}_4x.png')
    return preview


def comparison():
    names = [*WALKS, *EXTRAS]
    pairs = []
    for name in names:
        pairs.append((name, asset(LEGACY, name), asset(HD, name)))
        if name in WALKS:
            pairs.append((name + '_walk', asset(LEGACY, name + '_walk'), asset(HD, name + '_walk')))
    width = 1248
    title = font(32, 'georgia')
    labels = font(17, 'consola')
    small = font(14, 'consola')
    blocks = []
    for name, old, hd in pairs:
        new_view = scaled(hd, 3)
        old_view = scaled(old, 4.5) if old else None
        height = max(new_view.height, old_view.height if old_view else 0)
        block = Image.new('RGBA', (width - 56, height + 68), '#333945')
        d = ImageDraw.Draw(block)
        d.text((16, 10), name, font=labels, fill=INK)
        for x, caption, sprite in ((16, 'Original / 4.5x', old_view), (610, 'HD / 3x', new_view)):
            d.text((x, 35), caption, font=small, fill=MUTED)
            tile = None
            if sprite:
                tile = Image.new('RGBA', sprite.size, '#998967')
                tile.alpha_composite(sprite)
                block.paste(tile, (x, 54))
            else:
                d.text((x, 59), 'No original sprite', font=small, fill=INK)
        blocks.append(block)
    sheet = Image.new('RGBA', (width, sum(b.height + 12 for b in blocks) + 99), PAPER)
    d = ImageDraw.Draw(sheet)
    d.text((28, 19), "Merchant's Mile / People and creatures", font=title, fill=INK)
    d.text((30, 62), 'Directional sheets read down, left, right, up.', font=small, fill=MUTED)
    y = 87
    for block in blocks:
        sheet.paste(block, (28, y))
        y += block.height + 12
    sheet.save(HD / 'contact_sheet_run2.png')


def overview(reviews, names, filename, scale):
    canvases = [scaled(reviews[name], scale) for name in names]
    proof = Image.new('RGBA', (max(im.width for im in canvases) + 18,
                              sum(im.height + 29 for im in canvases)), PAPER)
    d = ImageDraw.Draw(proof)
    y = 0
    for name, im in zip(names, canvases):
        d.text((8, y + 3), name, fill=INK, font=font(13, 'consola'))
        proof.paste(im, (8, y + 22))
        y += im.height + 29
    proof.save(WORK / filename)


def main():
    reviews = {name: motion_review(name, spec) for name, spec in (WALKS | EXTRAS).items()}
    overview(reviews, list(WALKS)[:4], 'review_people_a.png', 2)
    overview(reviews, [*list(WALKS)[4:7], *EXTRAS], 'review_people_b.png', 2)
    overview(reviews, list(WALKS)[7:], 'review_creatures.png', 2)
    overview(reviews, list(reviews), 'review_native.png', 1)
    comparison()


if __name__ == '__main__':
    main()
