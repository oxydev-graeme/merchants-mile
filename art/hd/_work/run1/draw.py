import argparse

import ground
import objects
from tiles import HD, WORK, strip


def build(revised):
    target = HD / "tiles" if revised else WORK / "first"
    target.mkdir(exist_ok=True)
    for name, painter in (ground.DRAW | objects.DRAW).items():
        strip(painter(variant, revised) for variant in range(4)).save(target / f"{name}.png")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Draw the 27 run 1 terrain strips at native HD size.")
    parser.add_argument("--draft", action="store_true", help="Write the first pass to the scratch folder.")
    build(not parser.parse_args().draft)
