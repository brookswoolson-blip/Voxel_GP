"""Makes the Des Moines buildings: python3 tools/des_moines/convert.py <copy of the Plugins folder>

Each .SC4Model is only read. The results, a mesh (.glb) and its texture (.png) for every building
in buildings.json, go to godot/assets/buildings/. Work on a copy of the Plugins folder.
"""

import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

from block_art import BlockArt
from sc4_model import read_views
from voxel_building import VoxelBuilding

HERE = Path(__file__).parent
OUTPUT = HERE.parents[1] / "godot" / "assets" / "buildings"


def load(entry: dict, folder: Path) -> VoxelBuilding:
    """The building of one entry of buildings.json."""
    model = next((folder / entry["model"]).glob("*.SC4Model"))
    return VoxelBuilding(read_views(str(model)), entry.get("stretch", (1, 1, 1)))


def convert(entry: dict, folder: Path) -> str:
    """Convert one building and say how big it became."""
    building = load(entry, folder)
    art = BlockArt(building)
    art.save(str(OUTPUT / entry["id"]))
    size = f"{building.across} x {building.deep} x {building.heights.max()} m"
    return f"{entry['id']}: {size}, {len(art.quads)} quads, {art.atlas.shape[1]} x {art.atlas.shape[0]} texels"


def main() -> None:
    """Convert every building."""
    folder = Path(sys.argv[1])
    entries = json.loads((HERE / "buildings.json").read_text())["buildings"]
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor() as pool:
        for line in pool.map(convert, entries, [folder] * len(entries)):
            print(line)


if __name__ == "__main__":
    main()
