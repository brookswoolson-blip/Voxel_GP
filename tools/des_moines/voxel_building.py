"""Turns a SimCity 4 building into one in the game's style: one-metre blocks in a few flat colours.

The solid becomes a map of heights, one column per square metre. Every block face takes the mean
colour of the pictures there. The sun painted into the pictures is taken out again, since Godot
lights the building itself, and the colours are reduced to a small palette.
"""

import numpy as np

from sc4_model import View

SAMPLES = 4
DEPTH_SLACK = 2.5
# The game's camera: pixels per metre to the right and down the picture.
CAMERA = np.array([[6.46, 0.0, -2.67], [1.89, -4.94, 4.56]])
TOWARDS_CAMERA = np.cross(CAMERA[1], CAMERA[0])
TOWARDS_CAMERA /= np.linalg.norm(TOWARDS_CAMERA) * np.sign(TOWARDS_CAMERA[1])
SIDES = ("south", "east", "north", "west", "roof")
# Which way each side faces: x to the east, z to the south, with the front to the south.
FACINGS = np.array([[0, 0, 1], [1, 0, 0], [0, 0, -1], [-1, 0, 0], [0, 1, 0]])


def turn(points: np.ndarray, quarters: int) -> np.ndarray:
    """Points of the model as they are in one of the four rotations."""
    x, y, z = np.moveaxis(points, -1, 0)
    for _ in range(quarters % 4):
        x, z = -z, x
    return np.stack([x, y, z], -1)


class Photograph:
    """One rotation painted as a single picture that can be looked up by place."""

    def __init__(self, view: View):
        places = view.corners @ CAMERA.T
        depths = view.corners @ TOWARDS_CAMERA
        self.low = np.floor(places.min((0, 1))).astype(int) - 2
        size = np.ceil(places.max((0, 1))).astype(int) + 3 - self.low
        self.colours = np.zeros((size[1], size[0], 3))
        self.depths = np.full((size[1], size[0]), -np.inf)
        self.lights = np.zeros((size[1], size[0]), bool)
        for number, picture in enumerate(view.pictures):
            self._paint(places[number], depths[number], view.pixels[number], picture)

    def _paint(self, places, depths, pixels, picture) -> None:
        """Paint one triangle where nothing nearer has been painted."""
        a, b, c = places
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-6:
            return
        low, high = np.floor(places.min(0)).astype(int), np.ceil(places.max(0)).astype(int) + 1
        x, y = np.meshgrid(np.arange(low[0], high[0]) + 0.5, np.arange(low[1], high[1]) + 0.5)
        second = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
        third = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
        first = 1 - second - third
        inside = (first > -1e-3) & (second > -1e-3) & (third > -1e-3)
        depth = first * depths[0] + second * depths[1] + third * depths[2]
        shift = pixels[0] - places[0]
        column = np.clip(np.floor(x + shift[0]).astype(int), 0, picture.shape[1] - 1)
        row = np.clip(np.floor(y + shift[1]).astype(int), 0, picture.shape[0] - 1)
        texels = picture[row, column]
        window = np.s_[low[1] - self.low[1] : high[1] - self.low[1], low[0] - self.low[0] : high[0] - self.low[0]]
        shown = inside & (texels[:, :, 3] > 127) & (depth > self.depths[window])
        self.colours[window][shown] = texels[shown][:, :3]
        self.depths[window][shown] = depth[shown]
        self.lights[window][shown] = texels[shown][:, 4] > 0

    def look_up(self, points: np.ndarray) -> tuple:
        """The colours at points, whether each is in sight and whether it is a light for the night."""
        places = np.floor(points @ CAMERA.T).astype(int) - self.low
        size = np.array(self.depths.shape[::-1])
        known = ((places >= 0) & (places < size)).all(-1)
        places = np.clip(places, 0, size - 1)
        depths = self.depths[places[..., 1], places[..., 0]]
        seen = known & (np.abs(depths - points @ TOWARDS_CAMERA) < DEPTH_SLACK)
        at = places[..., 1], places[..., 0]
        return self.colours[at], seen, seen & self.lights[at]


class VoxelBuilding:
    """A building as a height for each square metre and a colour for each visible block face."""

    def __init__(self, views: list, stretch=(1.0, 1.0, 1.0)):
        self.stretch = np.array(stretch)
        self._measure(views[0].corners * self.stretch)
        self.photographs = [Photograph(view) for view in views]
        self.faces = {side: self._faces_of(number) for number, side in enumerate(SIDES)}
        self.colours = {
            side: self._colours_of(number, self.faces[side]) for number, side in enumerate(SIDES)
        }

    def _measure(self, corners: np.ndarray) -> None:
        """The top of the solid in the middle of every square metre."""
        low, high = corners.min((0, 1)), corners.max((0, 1))
        self.across, self.deep = np.ceil((high - low)[[0, 2]] - 0.3).astype(int)
        self.origin = (low + high)[[0, 2]] / 2 - np.array([self.across, self.deep]) / 2
        x, z = np.meshgrid(
            self.origin[0] + np.arange(self.across) + 0.5, self.origin[1] + np.arange(self.deep) + 0.5
        )
        tops = np.zeros((self.deep, self.across))
        for a, b, c in corners:
            area = (b[2] - c[2]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[2] - c[2])
            if abs(area) < 1e-6:
                continue
            first = ((b[2] - c[2]) * (x - c[0]) + (c[0] - b[0]) * (z - c[2])) / area
            second = ((c[2] - a[2]) * (x - c[0]) + (a[0] - c[0]) * (z - c[2])) / area
            third = 1 - first - second
            inside = (first > -1e-6) & (second > -1e-6) & (third > -1e-6)
            tops = np.where(inside, np.maximum(tops, first * a[1] + second * b[1] + third * c[1]), tops)
        self.heights = np.round(tops).astype(int)

    def _faces_of(self, side: int) -> np.ndarray:
        """The blocks (column, level, row) that show a face to one side."""
        rows, columns = np.nonzero(self.heights)
        tops = self.heights[rows, columns]
        if side == 4:
            return np.stack([columns, tops - 1, rows], 1)
        padded = np.pad(self.heights, 1)
        step = FACINGS[side]
        beside = padded[rows + 1 + step[2], columns + 1 + step[0]]
        found = [
            (column, level, row)
            for column, row, low, high in zip(columns, rows, beside, tops)
            for level in range(low, high)
        ]
        return np.array(found, int).reshape(-1, 3)

    def _colours_of(self, side: int, faces: np.ndarray) -> np.ndarray:
        """The mean colour on each face; faces out of sight or with a light on them take that of a
        similar one."""
        spread = (np.arange(SAMPLES) + 0.5) / SAMPLES
        first, second = (grid.ravel() for grid in np.meshgrid(spread, spread))
        still = np.ones_like(first)
        corner = {
            0: (first, second, still), 1: (still, second, first), 2: (first, second, 0 * still),
            3: (0 * still, second, first), 4: (first, still, second),
        }[side]
        points = faces[:, None, :] + np.stack(corner, 1)[None]
        points = (points + [self.origin[0], 0, self.origin[1]]) / self.stretch
        total, weight = np.zeros((len(faces), 3)), np.zeros(len(faces))
        for rotation in range(4) if side == 4 else [side]:
            colours, seen, lights = self.photographs[rotation].look_up(turn(points, rotation))
            seen &= ~lights.any(1)[:, None]
            total += (colours * seen[..., None]).sum(1)
            weight += seen.sum(1)
        good = weight >= SAMPLES
        means = np.zeros((len(faces), 3))
        means[good] = total[good] / weight[good, None]
        return self._fill_unseen(faces, means, good)

    @staticmethod
    def _fill_unseen(faces, means, good) -> np.ndarray:
        """Give faces nothing is known about the colour of the nearest known one."""
        if good.all() or not good.any():
            return means
        known, lost = faces[good], np.nonzero(~good)[0]
        for number in lost:
            away = np.abs(known - faces[number]) @ np.array([1, 3, 1])
            means[number] = means[good][np.argmin(away)]
        return means
