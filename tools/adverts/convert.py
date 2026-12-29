"""Makes the trackside adverts: python3 tools/adverts/convert.py <copy of the Demo Derby project>

The pictures of Demo Derby's sponsors are only read. Each one in adverts.json becomes a small
picture in godot/assets/adverts/ in which every pixel stands for one voxel, in the few flat colours
of the original. Words too small to survive that are written again in voxel letters.
"""

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import small_letters

HERE = Path(__file__).parent
OUTPUT = HERE.parents[1] / "godot" / "assets" / "adverts"
# A colour counts as one of the picture's own if it covers this share of it.
LEAST_SHARE = 0.0008
# Colours nearer than this, in steps of 0 to 255, are the same one with some noise.
SAME_COLOUR = 26.0
# Neighbours on a shared sheet bleed this many pixels into each other.
BLEED = 6


def flat_colours(picture: np.ndarray) -> np.ndarray:
    """The colours a picture is painted in, the commonest first, without the blends at edges."""
    level = np.ones((picture.shape[0] - 2, picture.shape[1] - 2), bool)
    for down, across in ((0, 1), (2, 1), (1, 0), (1, 2)):
        rows = picture.shape[0] - 2
        columns = picture.shape[1] - 2
        beside = picture[down : down + rows, across : across + columns]
        level &= np.abs(beside - picture[1:-1, 1:-1]).max(axis=2) < 8
    found, counts = np.unique(picture[1:-1, 1:-1][level], axis=0, return_counts=True)
    colours, shares = [], []
    for place in np.argsort(-counts):
        apart = [np.linalg.norm(found[place] - known) for known in colours]
        if apart and min(apart) < SAME_COLOUR:
            shares[int(np.argmin(apart))] += counts[place]
        else:
            colours.append(found[place])
            shares.append(counts[place])
    order = np.argsort(-np.array(shares))
    least = LEAST_SHARE * level.size
    return np.array([colours[place] for place in order if shares[place] >= least])


def nearest(picture: np.ndarray, colours: np.ndarray) -> np.ndarray:
    """The number of the closest colour for every pixel."""
    apart = np.linalg.norm(picture[:, :, None, :] - colours[None, None, :, :], axis=3)
    return apart.argmin(axis=2)


def shrink(picture: np.ndarray, colours: np.ndarray, size: list[int]) -> np.ndarray:
    """Every voxel takes the colour that covers most of its square of the picture."""
    numbers = nearest(picture, colours)
    cover = []
    for number in range(len(colours)):
        mask = Image.fromarray((numbers == number).astype(np.float32))
        cover.append(np.asarray(mask.resize(size, Image.BOX)))
    return np.stack(cover).argmax(axis=0)


def write_small_print(voxels: np.ndarray, small: dict, scale: np.ndarray) -> None:
    """Replace words in one area by voxel letters in the same colour and place."""
    left, top, width, height = small["area"]
    corner = np.floor(np.array([left, top]) * scale).astype(int)
    end = np.ceil(np.array([left + width, top + height]) * scale).astype(int)
    area = voxels[corner[1] : end[1], corner[0] : end[0]]
    common = np.bincount(area.ravel())
    back = common.argmax()
    common[back] = 0
    ink = common.argmax()
    area[:] = back
    words = small_letters.write(small["words"])
    spare = np.array([area.shape[0] - words.shape[0], area.shape[1] - words.shape[1]])
    if spare.min() < 0:
        raise ValueError(f"{small['words']} is {-spare.min()} voxels too large")
    down, across = spare // 2
    area[down : down + words.shape[0], across : across + words.shape[1]][words] = ink


def convert(entry: dict, project: Path) -> Image.Image:
    """The voxel picture of one advert."""
    picture = Image.open(project / entry["source"]).convert("RGB")
    if "crop" in entry:
        left, top, width, height = entry["crop"]
        picture = picture.crop((left, top, left + width, top + height))
    pixels = np.asarray(picture).astype(np.float32)
    if "crop" in entry:
        middle = pixels[BLEED:-BLEED, BLEED:-BLEED]
        pixels = np.pad(middle, ((BLEED, BLEED), (BLEED, BLEED), (0, 0)), mode="edge")
    colours = flat_colours(pixels)
    voxels = shrink(pixels, colours, entry["voxels"])
    if "small_print" in entry:
        scale = np.array(entry["voxels"]) / np.array(picture.size)
        write_small_print(voxels, entry["small_print"], scale)
    return Image.fromarray(colours[voxels].round().astype(np.uint8))


def main() -> None:
    """Convert every advert."""
    project = Path(sys.argv[1])
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for entry in json.loads((HERE / "adverts.json").read_text("utf-8"))["adverts"]:
        convert(entry, project).save(OUTPUT / f"{entry['id']}.png", optimize=True)
        print(entry["id"], *entry["voxels"])


if __name__ == "__main__":
    main()
