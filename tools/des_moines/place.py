"""Finds where the Des Moines buildings stand: python3 tools/des_moines/place.py <plugins> <osm>...

The .osm files are OpenStreetMap extracts that cover downtown, for example from
https://api.openstreetmap.org/api/0.6/map?bbox=-93.640,41.580,-93.625,41.5965 and
https://api.openstreetmap.org/api/0.6/map?bbox=-93.625,41.580,-93.610,41.5965.
It writes godot/data/scenery/dsm_places.json: the latitude and longitude of every building and of
the street corners, by which the game finds the place on its own straightened streets.
"""

import json
import sys
from pathlib import Path

import numpy as np

from convert import HERE, load
from open_street_map import STREET_ANGLE, Town, to_degrees, turned

OUTPUT = HERE.parents[1] / "godot" / "data" / "scenery" / "dsm_places.json"
CREDIT = "Positions © OpenStreetMap contributors, Open Database License (openstreetmap.org/copyright)"
TURNS = {"south": 0, "east": 1, "north": 2, "west": 3}


def fill_row(corners: list) -> np.ndarray:
    """A street's corners, with those that don't exist in town in line with the others."""
    known = [number for number, corner in enumerate(corners) if corner is not None]
    places = np.array([corners[number] for number in known])
    step = (places[-1] - places[0]) / (known[-1] - known[0])
    row = []
    for number in range(len(corners)):
        near = min(max(number, known[0]), known[-1])
        base = [np.interp(near, known, places[:, axis]) for axis in (0, 1)]
        row.append(base + step * (number - near))
    return np.array(row)


def street_grid(town: Town, streets: dict) -> dict:
    """The street corners in degrees with their places in the circuit's layout."""
    columns, rows = streets["columns"], streets["rows"]
    named = [row for row in rows if row["street"]]
    lines = [
        fill_row([town.crossing(column["street"], row["street"]) for column in columns])
        for row in named
    ]
    while len(lines) < len(rows):
        lines.insert(0, 2 * lines[0] - lines[1])
    return {
        "x": [column["x"] for column in columns],
        "y": [row["y"] for row in rows],
        "corners": [[to_degrees(corner) for corner in line] for line in lines],
    }


def tower_offset(entry: dict, folder: Path) -> np.ndarray:
    """How far the tower stands from the middle of the whole model: (right, away from the front)."""
    if entry.get("centre") != "tower":
        return np.zeros(2)
    heights = load(entry, folder).heights
    rows, columns = np.nonzero(heights > heights.max() * 0.6)
    middle = np.array([columns.min() + columns.max() + 1, rows.min() + rows.max() + 1]) / 2
    return (middle - np.array(heights.shape[::-1]) / 2) * [1, -1]


def landmark(town: Town, entry: dict, folder: Path) -> dict:
    """One building as the game reads it: where the middle of its model goes."""
    north_of_high = entry["id"] in ("principal_corporate_4", "american_republic", "carbon_550")
    angle = 0.0 if north_of_high else STREET_ANGLE
    turns = TURNS[entry["front"]]
    offset = turned(tower_offset(entry, folder), -turns * np.pi / 2 - angle)
    latitude, longitude = to_degrees(town.centre(entry, angle) - offset)
    return {
        "name": entry["name"], "model": entry["id"],
        "latitude": latitude, "longitude": longitude, "quarter_turns": turns,
    }


def main() -> None:
    """Write the places file and print the places of the towers without a model."""
    folder, town = Path(sys.argv[1]), Town(sys.argv[2:])
    entries = json.loads((HERE / "buildings.json").read_text())["buildings"]
    streets = json.loads((HERE / "streets.json").read_text())
    places = {
        "credit": CREDIT,
        "street_grid": street_grid(town, streets),
        "landmarks": [landmark(town, entry, folder) for entry in entries],
    }
    OUTPUT.write_text(json.dumps(places, indent=1, ensure_ascii=False) + "\n")
    for tower in streets["landmarks"]:
        print(tower["name"], *to_degrees(town.centre(tower, STREET_ANGLE)))


if __name__ == "__main__":
    main()
