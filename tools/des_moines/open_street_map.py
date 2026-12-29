"""Reads downtown Des Moines from OpenStreetMap files and works in metres round its middle."""

import math
import re
import xml.etree.ElementTree as ElementTree

import numpy as np

MIDDLE = (41.5865, -93.6255)
METRES = np.array([111133.0, 111320.0 * math.cos(math.radians(MIDDLE[0]))])
# Downtown's streets run this far from east and west, turning to the north.
STREET_ANGLE = math.radians(15.75)
FOOTWAYS = {"footway", "service", "cycleway", "steps", "path", "pedestrian"}


def to_metres(place) -> np.ndarray:
    """Metres (east, north) of a latitude and longitude."""
    return ((np.array(place) - MIDDLE) * METRES)[::-1]


def to_degrees(metres) -> list:
    """The latitude and longitude of a place in metres (east, north)."""
    return (np.array(metres)[::-1] / METRES + MIDDLE).round(6).tolist()


def turned(points, angle: float) -> np.ndarray:
    """Points as seen along axes turned to the left by an angle."""
    c, s = math.cos(angle), math.sin(angle)
    return np.asarray(points) @ np.array([[c, -s], [s, c]])


def inside(outline: np.ndarray, places: np.ndarray) -> np.ndarray:
    """Which places (any array of x, y pairs) lie inside an outline."""
    x, y = np.asarray(places)[..., 0], np.asarray(places)[..., 1]
    found = np.zeros(x.shape, bool)
    for (x1, y1), (x2, y2) in zip(outline, np.roll(outline, -1, 0)):
        if y1 != y2:
            found ^= ((y1 > y) != (y2 > y)) & (x < (x2 - x1) * (y - y1) / (y2 - y1) + x1)
    return found


def simplified(line: np.ndarray, error: float) -> np.ndarray:
    """A line without the points that lie within some metres of it anyway."""
    if len(line) < 3:
        return line
    along = line[-1] - line[0]
    away = np.asarray(line) - line[0]
    length = math.hypot(*along)
    if length < 0.01:
        apart = np.hypot(*away.T)
    else:
        apart = np.abs(away @ [-along[1], along[0]]) / length
    farthest = int(apart.argmax())
    if apart[farthest] <= error:
        return np.array([line[0], line[-1]])
    before, after = line[: farthest + 1], line[farthest:]
    return np.concatenate([simplified(before, error)[:-1], simplified(after, error)])


class Town:
    """The nodes, ways and relations of some .osm files."""

    def __init__(self, paths: list):
        self.nodes, self.ways, self.relations = {}, {}, {}
        for path in paths:
            for item in ElementTree.parse(path).getroot():
                number = int(item.get("id", 0))
                tags = {tag.get("k"): tag.get("v") for tag in item.iter("tag")}
                if item.tag == "node":
                    self.nodes[number] = to_metres((float(item.get("lat")), float(item.get("lon"))))
                elif item.tag == "way":
                    self.ways[number] = ([int(n.get("ref")) for n in item.iter("nd")], tags)
                elif item.tag == "relation":
                    members = [int(m.get("ref")) for m in item.iter("member")]
                    self.relations[number] = (members, tags)

    def places(self, nodes: list) -> np.ndarray:
        """Where the nodes of a way are."""
        return np.array([self.nodes[node] for node in nodes])

    def outline(self, entry: dict) -> np.ndarray:
        """The corners of the ways or the relation that an entry names."""
        ways = entry.get("ways") or [self.relations[entry["relation"]][0][0]]
        return np.array([self.nodes[node] for way in ways for node in self.ways[way][0]])

    def centre(self, entry: dict, angle: float) -> np.ndarray:
        """The middle of an entry's outline, measured along the streets."""
        corners = turned(self.outline(entry), angle)
        return turned((corners.min(0) + corners.max(0)) / 2, -angle)

    def street_nodes(self, name: str) -> set:
        """The nodes of all the ways of a street."""
        found = set()
        for nodes, tags in self.ways.values():
            if tags.get("name") == name and tags.get("highway", "footway") not in FOOTWAYS:
                found.update(nodes)
        return found

    def crossing(self, first: str, second: str):
        """Where two streets meet, or None."""
        both = self.street_nodes(first) & self.street_nodes(second)
        return np.mean([self.nodes[node] for node in both], 0) if both else None


def number_of(street: str) -> int:
    """The number of a numbered street."""
    return int(re.match(r"\d+", street)[0])
