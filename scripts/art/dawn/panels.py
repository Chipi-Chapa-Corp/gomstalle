import argparse
import json
import random
import shutil
import subprocess
import string
from statistics import mean, median
from pathlib import Path


def export(source: Path, output: Path, montage: bool) -> None:
    command = ["magick", str(source)]
    if montage:
        command.extend(["-crop", "960x540+0+540", "+repage"])
    command.extend(["-gravity", "North", "-crop", "%[fx:w]x%[fx:round(w*9/16)]+0+0", "+repage",
                    "-resize", "1200x675!", "-gravity", "North", "-crop", "1152x528+0+16",
                    "+repage", "-resize", "960x440!", "-strip", "-quality", "96", str(output)])
    subprocess.run(command, check=True)


def build(args: argparse.Namespace) -> None:
    cache = args.output / "cache"
    cache.mkdir(parents=True, exist_ok=True)
    for index, source in enumerate(args.references, 1):
        export(source, cache / f"R{index}.jpg", index == 4)
    for view in range(1, 10):
        export(args.capture / f"{view:02d}.png", cache / f"V{view}.jpg", False)
    rng = random.Random(args.seed)
    panels = {}
    for row in range(3):
        for _ in range(2):
            name = ''.join(rng.choices(string.ascii_lowercase, k=6))
            destination = args.output / name
            destination.mkdir()
            keys = [f"R{index + 1}" for index in range(9)]
            keys.extend(f"V{row * 3 + 1 + index}" for index in range(3))
            rng.shuffle(keys)
            for label, key in zip(string.ascii_uppercase, keys):
                shutil.copyfile(cache / f"{key}.jpg", destination / f"{label}.jpg")
            panels[name] = dict(zip(string.ascii_uppercase, keys))
    (args.output / "key.json").write_text(json.dumps(panels, indent=2))
    print(*panels)


def score(args: argparse.Namespace) -> None:
    panels = json.loads((args.output / "key.json").read_text())
    votes = json.loads(args.ballots.read_text())
    if set(panels) != set(votes):
        raise ValueError("Expected one ballot per panel")
    ranks = {f"V{view}": [] for view in range(1, 10)}
    for panel, assignments in panels.items():
        order = "".join(votes[panel].split())
        if sorted(order) != sorted(assignments):
            raise ValueError(f"{panel} must contain each label once")
        rank = 1
        for label in order:
            sample = assignments[label]
            if sample.startswith("R"):
                rank += 1
            else:
                ranks[sample].append(rank)
    positions = [position for pair in ranks.values() for position in pair]
    print(json.dumps({
        "ranks": ranks,
        "mean": mean(positions),
        "median": median(positions),
        "last": positions.count(10),
        "comparisons_won": sum(10 - position for position in positions),
        "comparisons": 9 * len(positions),
    }, indent=2))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(required=True)
    pack = commands.add_parser("pack", description="Pass nine source images in order, fourth a 2 by 2 sheet.")
    pack.add_argument("seed", type=int)
    pack.add_argument("capture", type=Path)
    pack.add_argument("output", type=Path)
    pack.add_argument("references", type=Path, nargs=9)
    pack.set_defaults(run=build)
    tally = commands.add_parser("score", description="Ballots are a JSON map of panel names to best-first letter strings.")
    tally.add_argument("output", type=Path)
    tally.add_argument("ballots", type=Path)
    tally.set_defaults(run=score)
    options = parser.parse_args()
    options.run(options)
