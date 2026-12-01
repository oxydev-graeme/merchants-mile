import re
from PIL import Image

from catalogue import HD, SIZES

INK = (0x26, 0x25, 0x32)


def palette():
    spec = (HD / "PALETTE.md").read_text(encoding="utf-8")
    documented = [bytes.fromhex(code) for code in re.findall(r"`#([A-Fa-f0-9]{6})`", spec)]
    with Image.open(HD / "palette.png") as swatches:
        colors = [bytes(pixel) for pixel in swatches.convert("RGB").getdata()]
    if len(set(colors)) != 48 or documented != colors:
        raise ValueError("Expected 48 distinct swatches in documented order")
    return set(colors)


def verify(path, size, allowed):
    problems = []
    with Image.open(path) as sprite:
        if sprite.format != "PNG" or sprite.mode != "RGBA":
            return ["expected an RGBA PNG"]
        if sprite.size != size or any(edge % 3 for edge in sprite.size):
            return [f"expected one static {size[0]}x{size[1]} frame, got {sprite.size}"]
        if getattr(sprite, "n_frames", 1) != 1:
            problems.append("expected one PNG frame")
        width, height = size
        pixels = list(sprite.getdata())
        if not any(alpha == 0 for _, _, _, alpha in pixels):
            problems.append("missing transparent background")
        solid = [i for i, pixel in enumerate(pixels) if pixel[3] == 255]
        if not solid or max(i // width for i in solid) != height - 1:
            problems.append("no opaque ground contact on bottom row")
        if any(bytes(pixel[:3]) not in allowed for pixel in (pixels[i] for i in solid)):
            problems.append("opaque color outside shared palette")
        shadow = [(i,pixel) for i,pixel in enumerate(pixels) if 0 < pixel[3] < 255]
        if not shadow:
            problems.append("missing contact shadow")
        if any(pixel[:3] != INK or not 60 <= pixel[3] <= 90 for _,pixel in shadow):
            problems.append("shadow must be Ink at alpha 60-90")
        if any(i // width < height - max(5, height // 5) for i,_ in shadow):
            problems.append("semitransparent pixel outside the ground contact area")
    return problems


def main():
    allowed = palette()
    passed = 0
    for key, size in SIZES.items():
        path = HD / "sprites" / f"{key}.png"
        try:
            problems = verify(path, size, allowed)
        except OSError as error:
            problems = [str(error)]
        if problems:
            print(f"FAIL  {key}: {', '.join(problems)}")
            continue
        print(f"PASS  {key:16} {size[0]:2}x{size[1]:<2}   static")
        passed += 1
    print(f"{passed}/{len(SIZES)} town sprites passed")
    return passed != len(SIZES)


if __name__ == "__main__":
    raise SystemExit(main())
