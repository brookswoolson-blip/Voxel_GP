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
                    self.relations[number] = [int(m.get("ref")) for m in item.iter("member")]

    def outline(self, entry: dict) -> np.ndarray:
        """The corners of the ways or the relation that an entry names."""
        ways = entry.get("ways") or [self.relations[entry["relation"]][0]]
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
