"""Validate only the 24 runtime files owned by HD run 2."""
from pathlib import Path

from PIL import Image

HD = Path(__file__).resolve().parents[2]
PEOPLE = ('player', 'villager_a', 'villager_b', 'villager_c', 'pedlar',
          'hired_trader', 'ghoul')
WALKS = {name: (18, 24, 8) for name in PEOPLE}
WALKS.update(wolf=(21, 15, 6), night_hound=(21, 15, 6),
             bog_lurker=(24, 21, 6), sand_scorpion=(18, 15, 6))
INK = (38, 37, 50)


def load(name, size, allowed):
    path = HD / 'sprites' / (name + '.png')
    with Image.open(path) as source:
        assert source.format == 'PNG', f'{name}: must be PNG'
        assert source.size == size, f'{name}: expected {size}, found {source.size}'
        assert source.mode == 'RGBA', f'{name}: expected RGBA, found {source.mode}'
        assert all(dimension % 3 == 0 for dimension in source.size), name
        sprite = source.copy()
    for pixel in set(sprite.getdata()):
        rgb, alpha = pixel[:3], pixel[3]
        if alpha == 255:
            assert rgb in allowed, f'{name}: non-palette color {rgb}'
        elif alpha:
            assert rgb == INK and 60 <= alpha <= 90, f'{name}: invalid shadow {pixel}'
    print(f'PASS  {name:<22} {size[0]:>3} x {size[1]:<3}')
    return sprite


def check_frame(name, im, ground=True):
    alphas = set(im.getchannel('A').getdata())
    assert {0, 255} <= alphas, f'{name}: frame must contain art and clear background'
    if not ground:
        assert alphas == {0, 255}, f'{name}: translucent torch pixels'
        assert any(im.getpixel((x, im.height - 1))[3] == 255 for x in range(im.width)), (
            f'{name}: missing bottom-anchored torch handle'
        )
        return
    shadows = [(x, y) for y in range(im.height) for x in range(im.width)
               if 0 < im.getpixel((x, y))[3] < 255]
    assert shadows, f'{name}: missing contact shadow'
    assert all(y >= im.height - 3 for _, y in shadows), f'{name}: shadow above contact plane'
    assert any(y == im.height - 1 for _, y in shadows), f'{name}: shadow above anchor'
    assert any(im.getpixel((x, y))[3] == 255
               for y in range(im.height - 2, im.height) for x in range(im.width)), (
        f'{name}: ground pose is floating above the contact shadow'
    )


def main():
    with Image.open(HD / 'palette.png') as source:
        assert source.size == (48, 1), 'Expected the 48-color HD palette'
        allowed = set(source.convert('RGB').getdata())
    assert len(allowed) == 48 and INK in allowed
    for name, (width, height, columns) in WALKS.items():
        still = load(name, (width, height), allowed)
        sheet = load(name + '_walk', (width * columns, height * 4), allowed)
        assert sheet.width // still.width == columns and sheet.height // still.height == 4
        assert still.tobytes() == sheet.crop((0, 0, width, height)).tobytes(), (
            f'{name}: standing pose must match down column 0'
        )
        for row in range(4):
            frames = []
            for column in range(columns):
                x, y = column * width, row * height
                frame = sheet.crop((x, y, x + width, y + height))
                check_frame(f'{name} row {row} column {column}', frame)
                frames.append(frame.tobytes())
            assert len(set(frames)) == columns, f'{name}: duplicated cels in row {row}'
        assert len({sheet.crop((0, row * height, width, (row + 1) * height)).tobytes()
                    for row in range(4)}) == 4, f'{name}: duplicated directions'
    check_frame('smuggler', load('smuggler', (18, 24), allowed))
    torch = load('torch_held', (27, 18), allowed)
    flames, handles = set(), set()
    for i in range(3):
        frame = torch.crop((i * 9, 0, (i + 1) * 9, 18))
        check_frame(f'torch_held column {i}', frame, ground=False)
        flames.add(frame.crop((0, 0, 9, 9)).tobytes())
        handles.add(frame.crop((0, 9, 9, 18)).tobytes())
    assert len(flames) == 3 and len(handles) == 1, 'Torch flame and grip continuity'
    print('Verified 24 game PNGs, 4 directional rows per walk, and 3 torch cels.')


if __name__ == '__main__':
    main()
