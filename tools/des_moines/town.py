"""Takes the town round the Des Moines circuit from OpenStreetMap:
python3 tools/des_moines/town.py <osm>...

It writes godot/data/scenery/dsm_town.json: streets, river, parks and the outlines of plain
buildings in the circuit layout's own metres (x east, y north of MIDDLE). Buildings that stand on
the circuit, where a named building stands, or that can't be seen from anywhere on the circuit are
left out, so the game never loads them. Run land.py first: hills hide buildings too.
"""

import json
import math
import re
import sys
from pathlib import Path

import numpy as np

from open_street_map import MIDDLE, Town, inside, simplified

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "godot" / "data"
CREDIT = "© OpenStreetMap contributors, Open Database License (openstreetmap.org/copyright)"
RIVER = [82479658, 962795109, 37338106, 82479652, 82479645]
# Lanes are about this wide, and streets without a known number of lanes have this many.
LANE = 3.6
LANES = {
    "motorway": 3, "motorway_link": 2, "primary": 4, "primary_link": 2, "secondary": 4,
    "secondary_link": 2, "tertiary": 3, "tertiary_link": 2, "residential": 2.5, "unclassified": 2.5,
}
PARKS = {"park", "garden", "pitch"}
GRASS = {"grass", "meadow", "cemetery", "recreation_ground"}
STOREY = 3.6
HEIGHTS = {"terrace": 9.5, "house": 7, "residential": 10, "garage": 4, "parking": 14, "hotel": 14}
USUAL_HEIGHT = 8
LEAST_AREA = 60
# Room kept from the middle of the circuit's road to the back of its walls and a little more. Walls
# of buildings that are nearer are moved back by up to PUSH; other buildings stand on the circuit.
ROAD, PUSH = 8.8, 5
# How the search for what can be seen works: metres per square, eye height, directions and reach.
CELL, EYE, DIRECTIONS, REACH = 3, 4.5, 1440, 1100
WEST, SOUTH, SIZE = -640, -640, 2170


def rounded(points: np.ndarray) -> list:
    """Points as they are written: to a tenth of a metre."""
    return np.round(points, 1).tolist()


def is_near(points: np.ndarray) -> bool:
    """Whether anything of an outline is on the circuit's map."""
    low, high = points.min(0), points.max(0)
    return bool((high > [WEST, SOUTH]).all() and (low < [WEST + SIZE, SOUTH + SIZE]).all())


def streets(town: Town) -> list:
    """Every street a car could use, with its width."""
    found = []
    for nodes, tags in town.ways.values():
        kind = tags.get("highway")
        line = np.array([town.nodes[node] for node in nodes])
        if kind in LANES and not tags.get("tunnel") and is_near(line):
            lanes = float(tags.get("lanes", LANES[kind]))
            found.append({"width": round(lanes * LANE, 1), "line": rounded(simplified(line, 0.4))})
    return found


def bridges(town: Town, own: set) -> list:
    """The bridges over the river that the circuit doesn't use."""
    river = town.outline({"ways": RIVER})
    pieces = {}
    for nodes, tags in town.ways.values():
        kind, line = tags.get("highway"), town.places(nodes)
        if tags.get("bridge") != "yes" or kind not in LANES or not is_near(line):
            continue
        if inside(river, line).any() or inside(river, (line[0] + line[-1]) / 2):
            name = re.sub("^(East|West) ", "", tags.get("name", str(nodes)))
            pieces.setdefault((name, tags.get("oneway")), []).append((line[0], line[-1], tags))
    found = []
    for (name, _), parts in pieces.items():
        if name not in own:
            ends = np.array([end for part in parts for end in part[:2]])
            line = ends[[ends[:, 0].argmin(), ends[:, 0].argmax()]]
            lanes = float(parts[0][2].get("lanes", LANES[parts[0][2]["highway"]]))
            found.append({"width": round(lanes * LANE + 3, 1), "line": rounded(line)})
    return found


def parks(town: Town) -> list:
    """The outlines of parks and lawns."""
    found = []
    for nodes, tags in town.ways.values():
        is_green = tags.get("leisure") in PARKS or tags.get("landuse") in GRASS
        if is_green and nodes[0] == nodes[-1]:
            outline = simplified(town.places(nodes), 1.0)
            if is_near(outline) and area_of(outline) > 300:
                found.append(rounded(outline[:-1]))
    return found


def area_of(outline: np.ndarray) -> float:
    """The area an outline encloses."""
    x, y = outline.T
    return abs(np.dot(x, np.roll(y, 1)) - np.dot(y, np.roll(x, 1))) / 2


def height_of(tags: dict) -> float:
    """How high a building is, from its height, its storeys or its kind."""
    known = re.match(r"[\d.]+", tags.get("height", ""))
    height = float(known[0]) if known else 0.0
    storeys = float(re.match(r"[\d.]+", tags.get("building:levels", "0"))[0]) * STOREY
    return max(height, storeys) or HEIGHTS.get(tags["building"], USUAL_HEIGHT)


def named_outlines(town: Town) -> list:
    """The ground of the buildings that have a model or a shape of their own."""
    models = json.loads((Path(__file__).parent / "buildings.json").read_text())
    return [town.outline(entry) for entry in models["buildings"] + models["towers"]]


def distance_to_road(points: np.ndarray, corners: np.ndarray) -> float:
    """The least distance between an outline and the circuit's middle line."""
    edge = np.concatenate([
        np.linspace(points[n - 1], points[n], 1 + int(np.hypot(*(points[n] - points[n - 1]))))
        for n in range(len(points))
    ])
    least = math.inf
    for start, end in zip(corners, np.roll(corners, -1, 0)):
        along = end - start
        share = np.clip((edge - start) @ along / (along @ along), 0, 1)
        least = min(least, np.hypot(*(edge - start - share[:, None] * along).T).min())
    return least


def kept_off(outline: np.ndarray, corners: np.ndarray) -> np.ndarray:
    """An outline whose corners too near to the circuit are moved away from it."""
    outline = outline.copy()
    for start, end in zip(corners, np.roll(corners, -1, 0)):
        along = (end - start) / np.hypot(*(end - start))
        share = (outline - start) @ along
        across = np.array([-along[1], along[0]])
        side = (outline - start) @ across
        beside = (share > -ROAD) & (share < np.hypot(*(end - start)) + ROAD)
        middle = np.sign((outline.mean(0) - start) @ across)
        lack = np.where(beside, ROAD + 0.1 - side * middle, 0)
        moved = (lack > 0) & (lack < PUSH)
        outline[moved] += (lack[moved] * middle)[:, None] * across
    return outline


def buildings(town: Town, corners: np.ndarray) -> list:
    """Plain buildings with room to stand beside the circuit and the named buildings."""
    named = named_outlines(town)
    ways = [(nodes, tags) for nodes, tags in town.ways.values() if "building" in tags]
    ways += [(town.ways[members[0]][0], tags) for members, tags in town.relations.values()
             if "building" in tags and members[0] in town.ways]
    found = []
    for nodes, tags in ways:
        outline = simplified(town.places(nodes), 1.0)[:-1]
        if len(outline) < 3 or not is_near(outline) or area_of(outline) < LEAST_AREA:
            continue
        if tags["building"] == "roof" or tags.get("layer", "0") > "0":
            continue
        middle = (outline.min(0) + outline.max(0)) / 2
        if any(inside(ground, middle) or inside(outline, ground.mean(0)) for ground in named):
            continue
        outline = kept_off(outline, corners)
        if distance_to_road(outline, corners) < ROAD:
            print("on the circuit, left out:", tags.get("name", rounded(middle)))
            continue
        found.append({"height": round(height_of(tags), 1), "outline": rounded(outline)})
    return found


class Skyline:
    """Land and buildings as a raster, to find what can be seen from the circuit."""

    def __init__(self, land: dict):
        side = SIZE // CELL
        self.north, self.east = np.mgrid[0:side, 0:side] * CELL
        self.places = np.stack([self.east + WEST, self.north + SOUTH], -1)
        grid = np.array(land["heights"]).reshape(-1, land["columns"])
        self.ground = grid[self.north // land["step"], self.east // land["step"]]
        self.top = self.ground.copy()
        self.owner = np.full(self.top.shape, -1)

    def add(self, number: int, outline: np.ndarray, height: float) -> None:
        """Put a building into the raster."""
        low = np.maximum((outline.min(0) - [WEST, SOUTH]) // CELL, 0).astype(int)
        high = ((outline.max(0) - [WEST, SOUTH]) // CELL + 2).astype(int)
        part = np.s_[low[1] : high[1], low[0] : high[0]]
        covered = inside(outline, self.places[part])
        self.top[part][covered] = self.ground[part][covered].mean() + height if covered.any() else 0
        self.owner[part][covered] = number

    def seen_from(self, place: np.ndarray) -> set:
        """The buildings with a part that nothing nearer hides."""
        turn = np.arange(DIRECTIONS) * 2 * math.pi / DIRECTIONS
        away = np.arange(CELL, REACH, CELL * 0.7)
        x = ((place[0] - WEST + np.outer(away, np.cos(turn))) / CELL).astype(int)
        y = ((place[1] - SOUTH + np.outer(away, np.sin(turn))) / CELL).astype(int)
        limit = self.top.shape[0] - 1
        known = (x >= 0) & (y >= 0) & (x <= limit) & (y <= limit)
        x, y = x.clip(0, limit), y.clip(0, limit)
        here = self.ground[int(place[1] - SOUTH) // CELL, int(place[0] - WEST) // CELL] + EYE
        slope = np.where(known, (self.top[y, x] - here) / away[:, None], -math.inf)
        before = np.maximum.accumulate(slope, 0)
        is_new = np.ones_like(slope, bool)
        is_new[1:] = slope[1:] > before[:-1]
        return set(np.unique(self.owner[y, x][is_new & known]))


def visible(plain: list, named: list, corners: np.ndarray) -> set:
    """The numbers of the plain buildings that can be seen from the circuit."""
    skyline = Skyline(json.loads((DATA / "terrain" / "dsm.json").read_text()))
    for outline in named:
        skyline.add(-2, outline, 25)
    for number, building in enumerate(plain):
        skyline.add(number, np.array(building["outline"]), building["height"])
    seen = set()
    for start, end in zip(corners, np.roll(corners, -1, 0)):
        for share in np.arange(0, 1, 20 / np.hypot(*(end - start))):
            seen |= skyline.seen_from(start + (end - start) * share)
    return seen


def main() -> None:
    """Write the town file."""
    town = Town(sys.argv[1:])
    track = json.loads((DATA / "tracks" / "dsm.json").read_text())
    corners = np.array([[corner["x"], corner["y"]] for corner in track["corners"]])
    plain = buildings(town, corners)
    seen = visible(plain, named_outlines(town), corners)
    print("%d of %d plain buildings can be seen" % (len(seen - {-1, -2}), len(plain)))
    data = {
        "credit": CREDIT,
        "origin": {"latitude": MIDDLE[0], "longitude": MIDDLE[1]},
        "river": rounded(simplified(town.outline({"ways": RIVER}), 1.0)),
        "bridges": bridges(town, {bridge["name"] for bridge in track["bridges"]}),
        "parks": parks(town),
        "streets": streets(town),
        "buildings": [building for number, building in enumerate(plain) if number in seen],
    }
    text = json.dumps(data, separators=(",", ":"), ensure_ascii=False)
    (DATA / "scenery" / "dsm_town.json").write_text(text.replace("},{", "},\n{") + "\n")


if __name__ == "__main__":
    main()
