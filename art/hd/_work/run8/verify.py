"""Validate the complete run 8 sprite contract."""
from pathlib import Path

from PIL import Image

from draw import ART, GOODS, HD, PALETTE, WORK

EXPECTED = set("""
grain fish smoked_fish ale wool cloth timber stone iron_ore tools salt spices
wine pelts torch medicine pickaxe axe berries herbs glowcap gems brandy silk
tobacco steel_pickaxe steel_axe sword steel_sword letter parcel
""".split())
CONTRABAND = {"brandy", "silk", "tobacco"}
OUTPUTS = ((ART / "icons", 16), (ART / "items", 32), (HD / "pickups", 18))


def check_asset(path: Path, size: int) -> list[str]:
    issues = []
    try:
        with Image.open(path) as image:
            if image.format != "PNG" or image.mode != "RGBA":
                return [f"expected RGBA PNG, got {image.mode} {image.format}"]
            if image.size != (size, size):
                return [f"expected {size}x{size}, got {image.size}"]
            if image.n_frames != 1:
                issues.append(f"expected one frame, got {image.n_frames}")
            alpha = image.getchannel("A")
            counts = alpha.histogram()
            if not counts[0] or not counts[255]:
                issues.append("both transparent background and opaque art are required")
            allowed = {tuple(colour) for colour in PALETTE}
            found_shadow = False
            for y in range(size):
                for x in range(size):
                    r, g, b, a = image.getpixel((x,y))
                    if not a:
                        continue
                    if (r,g,b) not in allowed:
                        issues.append(f"off-palette pixel at {(x,y)}")
                    if a == 255:
                        continue
                    if size == 18 and bytes((r,g,b)) == PALETTE[0] and 60 <= a <= 90 and y >= 14:
                        found_shadow = True
                    else:
                        issues.append(f"invalid alpha {a} at {(x,y)}")
            if size == 18 and not found_shadow:
                issues.append("expected an Ink contact shadow")
            if size == 32 and alpha.getbbox() is not None:
                left,top,right,bottom = alpha.getbbox()
                if min(left,top,size-right,size-bottom) < 1:
                    issues.append("expected a clear one-pixel Pack margin")
    except (OSError, ValueError) as exc:
        issues.append(str(exc))
    return issues


def check_sheet():
    with Image.open(HD / "contact_sheet_run8.png") as sheet:
        if sheet.format != "PNG" or sheet.n_frames != 1 or sheet.size != (1224,1834):
            return ["unexpected comparison sheet format or geometry"]
        # Check that rebuilds still have every available comparison input.
        for kind in ("icons","items"):
            old = {p.stem for p in (WORK / "legacy" / kind).glob("*.png")}
            if old != EXPECTED - CONTRABAND:
                return [f"legacy {kind} comparison set differs from the brief"]
    return []


def main():
    errors = []
    if len(PALETTE) != 48 or len(set(PALETTE)) != 48:
        errors.append("HD palette must contain exactly 48 distinct swatches")
    if len(GOODS) != 31 or set(GOODS) != EXPECTED:
        errors.append("drawing manifest differs from the 31-goods contract")
    for folder,size in OUTPUTS:
        actual = {path.stem for path in folder.glob("*.png")}
        if actual != EXPECTED:
            errors.append(f"{folder.relative_to(ART)} has missing {EXPECTED-actual} and unexpected {actual-EXPECTED}")
        for good in sorted(EXPECTED):
            filename = folder / f"{good}.png"
            errors.extend(f"{filename.relative_to(ART)}: {issue}" for issue in check_asset(filename,size))
    errors.extend(check_sheet())
    if errors:
        raise SystemExit("\n".join(errors))
    print("PASS: 31 trade icons, 31 Pack items, and 31 HD pickups. Checked RGBA, exact dimensions, single frames, palette, transparency, shadow and comparison inputs.")


if __name__ == "__main__":
    main()
