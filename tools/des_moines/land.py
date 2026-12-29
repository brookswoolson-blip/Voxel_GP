"""Takes the land of downtown Des Moines from a SimCity 4 region:
python3 tools/des_moines/land.py <copy of the region folder> <survey.tif> <osm>...

The Des Moines region was made from real heights, so its hills are as high as in life: matched to
the official survey, its heights need no scaling, only 15.4 m taken off. It differs in one place:
its river is a trench up to 40 m deep with lowered banks. The survey repairs those. The survey is
https://elevation.nationalmap.gov/arcgis/rest/services/3DEPElevation/ImageServer/exportImage
?bbox=-93.6385,41.5775,-93.6025,41.6035&bboxSR=4326&imageSR=4326&size=1500,1445&format=tiff
&pixelType=F32&interpolation=RSP_BilinearInterpolation&f=image
It writes godot/data/terrain/dsm.json: heights in metres above the sea on a grid of 16 m squares.
"""

import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from open_street_map import METRES, MIDDLE, Town, inside
from sc4_model import read_archive
from town import RIVER

OUTPUT = Path(__file__).resolve().parents[2] / "godot" / "data" / "terrain" / "dsm.json"
CREDIT = "SimCity 4 region of Des Moines; river and its banks from the USGS 3D Elevation Program"
REGION_TYPE, LAND_TYPE = 0xCA027EDB, 0xA9DD6FF4
TILE = 64  # squares along the side of one region tile
# Found by matching the region to the survey downtown: how large its squares really are, where the
# corner of region square (0, 0) lies (metres east, north) and how much too high it stands.
SQUARE = 16 * 1.0086
CORNER = (-17058.0, 12057.7)
TOO_HIGH = 15.38
# The grid that is written: south-west corner, nodes and spacing in the layout's metres.
WEST, SOUTH, NODES, STEP = -640, -640, 137, 16
RIVERBED = 255  # region heights below this were dug for the river
BANKS = 350  # the region's banks are lowered up to this far from its riverbed


def read_region(folder: Path) -> np.ndarray:
    """The heights of all cities of a region, row by row from the north-west."""
    region = np.full((24 * TILE + 1, 24 * TILE + 1), np.nan)
    for city in sorted(folder.glob("*.sc4")):
        # Of the entries of a type, the longest is the city's land.
        archive = sorted(read_archive(str(city)).items(), key=lambda entry: len(entry[1]))
        entries = {key[0]: data for key, data in archive}
        x, y, width, depth = (n * TILE for n in struct.unpack_from("<4I", entries[REGION_TYPE], 4))
        heights = np.frombuffer(entries[LAND_TYPE][2:], "<f4").reshape(depth + 1, width + 1)
        region[y : y + depth + 1, x : x + width + 1] = heights
    return region


def blend(grid: np.ndarray, row: np.ndarray, column: np.ndarray) -> np.ndarray:
    """Values between the nodes of a grid."""
    top, left = np.floor(row).astype(int), np.floor(column).astype(int)
    down, right = row - top, column - left
    upper = grid[top, left] * (1 - right) + grid[top, left + 1] * right
    lower = grid[top + 1, left] * (1 - right) + grid[top + 1, left + 1] * right
    return upper * (1 - down) + lower * down


def soften(grid: np.ndarray, times: int) -> np.ndarray:
    """A grid with every value blended with its neighbours."""
    for _ in range(times):
        padded = np.pad(grid, 1, mode="edge")
        rows = (padded[:-2] + 2 * padded[1:-1] + padded[2:]) / 4
        grid = (rows[:, :-2] + 2 * rows[:, 1:-1] + rows[:, 2:]) / 4
    return grid


def read_survey(path: str, east: np.ndarray, north: np.ndarray) -> np.ndarray:
    """The survey's heights at places in metres."""
    picture = Image.open(path)
    across, down = picture.tag_v2[33550][:2]
    left, top = picture.tag_v2[33922][3:5]
    row = (top - (north / METRES[0] + MIDDLE[0])) / down - 0.5
    column = (east / METRES[1] + MIDDLE[1] - left) / across - 0.5
    return blend(soften(np.array(picture, float), 8), row, column)


def main() -> None:
    """Write the heights and say how far they are from the survey."""
    region = read_region(Path(sys.argv[1]))
    east, north = np.meshgrid(WEST + np.arange(NODES) * STEP, SOUTH + np.arange(NODES) * STEP)
    row, column = (CORNER[1] - north) / SQUARE, (east - CORNER[0]) / SQUARE
    own = blend(region, row, column)
    survey = read_survey(sys.argv[2], east, north)
    bed_rows, bed_columns = np.nonzero(region < RIVERBED)
    bed = np.stack([CORNER[0] + bed_columns * SQUARE, CORNER[1] - bed_rows * SQUARE], 1)
    places = np.stack([east, north], -1)
    near = np.array([[np.hypot(*(bed - place).T).min() < BANKS for place in line] for line in places])
    land = np.where(near, np.maximum(own - TOO_HIGH, survey), own - TOO_HIGH)
    river = inside(Town(sys.argv[3:]).outline({"ways": RIVER}), places)
    land = np.where(river, survey, soften(land, 1))
    print("used from the survey: %.0f%%" % (100 * np.mean(land == survey)))
    print("typically %.1f m from the survey" % np.median(np.abs(land - survey)))
    data = {
        "credit": CREDIT, "west": WEST, "south": SOUTH, "step": STEP, "columns": NODES,
        "heights": [round(float(height), 2) for height in land.ravel()],
    }
    OUTPUT.write_text(json.dumps(data, separators=(",", ":"), ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
