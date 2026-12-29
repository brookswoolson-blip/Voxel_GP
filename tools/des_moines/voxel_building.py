"""Turns a SimCity 4 building into one in the game's style: one-metre blocks in a few flat colours.

The solid becomes a map of heights, one column per square metre. Every block face takes the mean
colour of the pictures there. The sun painted into the pictures is taken out again, since Godot
lights the building itself, and the colours are reduced to a small palette.
"""

import numpy as np

from sc4_model import View

SAMPLES = 4
# Heights are taken this many times across a metre; it is odd, so that one is in the middle.
HEIGHT_SAMPLES = 5
# A slot is false if the solid covers at least this share of its square metre.
SLOT_COVER = 0.3
# The painted sun shines from the left. Walls turned this far to the right are painted in shade.
SHADE_TURN = 0.5
# Painted shadows are looked for this many metres from what throws them; narrow ones look like slots.
SHADOW_REACH = 8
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


def fill_slots(heights: np.ndarray, covered: np.ndarray) -> np.ndarray:
    """The heights without false slots one metre wide.

    The simple solids have chips and cracks which the pictures hide. Where the middle of a square
    metre falls in one, a whole column would be missing. Such a slot has something on both sides,
    and the solid covers a good part of it; a real opening is nearly empty.
    """
    around = np.pad(heights, 1)
    across = np.minimum(around[1:-1, :-2], around[1:-1, 2:])
    along = np.minimum(around[:-2, 1:-1], around[2:, 1:-1])
    slot = (heights == 0) & (covered >= SLOT_COVER)
    return np.where(slot, np.maximum(across, along), heights)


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
        self.shades = np.zeros((size[1], size[0]), bool)
        self.fronts = np.zeros((size[1], size[0]), bool)
        first, second, third = np.moveaxis(view.corners, 1, 0)
        normals = np.cross(second - first, third - first)
        normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-9)
        # The camera only sees surfaces that face it, whichever way round their corners are listed.
        normals *= np.where(normals @ TOWARDS_CAMERA < 0, -1, 1)[:, None]
        for number, picture in enumerate(view.pictures):
            self._paint(places[number], depths[number], view.pixels[number], picture, normals[number])

    def _paint(self, places, depths, pixels, picture, normal) -> None:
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
        self.shades[window][shown] = normal[0] > SHADE_TURN
        self.fronts[window][shown] = normal[2] > SHADE_TURN and normal[0] <= SHADE_TURN

    def look_up(self, points: np.ndarray) -> tuple:
        """The colours at points and whether each is in sight, on a light and on a shaded wall."""
        places = np.floor(points @ CAMERA.T).astype(int) - self.low
        size = np.array(self.depths.shape[::-1])
        known = ((places >= 0) & (places < size)).all(-1)
        places = np.clip(places, 0, size - 1)
        depths = self.depths[places[..., 1], places[..., 0]]
        seen = known & (np.abs(depths - points @ TOWARDS_CAMERA) < DEPTH_SLACK)
        at = places[..., 1], places[..., 0]
        return self.colours[at], seen, seen & self.lights[at], seen & self.shades[at]


class VoxelBuilding:
    """A building as a height for each square metre and a colour for each visible block face."""

    def __init__(self, views: list, stretch=(1.0, 1.0, 1.0)):
        self.stretch = np.array(stretch)
        self._measure(views[0].corners * self.stretch)
        self.photographs = [Photograph(view) for view in views]
        self._light_shades()
        self.faces = {side: self._faces_of(number) for number, side in enumerate(SIDES)}
        self.colours = {
            side: self._colours_of(number, self.faces[side]) for number, side in enumerate(SIDES)
        }

    def _light_shades(self) -> None:
        """Make the walls in painted shade as bright as they are in the sun.

        Each wall is in the sun in one picture and in the shade in another, so all the walls together
        show how much darker the shade is.
        """
        sunny = [photo.colours[photo.fronts & ~photo.lights] for photo in self.photographs]
        shaded = [photo.colours[photo.shades & ~photo.lights] for photo in self.photographs]
        gain = np.concatenate(sunny).mean(0) / np.concatenate(shaded).mean(0)
        for photo in self.photographs:
            photo.colours[photo.shades] = np.minimum(photo.colours[photo.shades] * gain, 255)

    def _measure(self, corners: np.ndarray) -> None:
        """The top of the solid in the middle of every square metre."""
        low, high = corners.min((0, 1)), corners.max((0, 1))
        self.across, self.deep = np.ceil((high - low)[[0, 2]] - 0.3).astype(int)
        self.origin = (low + high)[[0, 2]] / 2 - np.array([self.across, self.deep]) / 2
        x, z = np.meshgrid(
            self.origin[0] + (np.arange(self.across * HEIGHT_SAMPLES) + 0.5) / HEIGHT_SAMPLES,
            self.origin[1] + (np.arange(self.deep * HEIGHT_SAMPLES) + 0.5) / HEIGHT_SAMPLES,
        )
        tops = np.zeros(x.shape)
        for a, b, c in corners:
            area = (b[2] - c[2]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[2] - c[2])
            if abs(area) < 1e-6:
                continue
            first = ((b[2] - c[2]) * (x - c[0]) + (c[0] - b[0]) * (z - c[2])) / area
            second = ((c[2] - a[2]) * (x - c[0]) + (a[0] - c[0]) * (z - c[2])) / area
            third = 1 - first - second
            inside = (first > -1e-6) & (second > -1e-6) & (third > -1e-6)
            tops = np.where(inside, np.maximum(tops, first * a[1] + second * b[1] + third * c[1]), tops)
        middle = HEIGHT_SAMPLES // 2
        heights = np.round(tops[middle::HEIGHT_SAMPLES, middle::HEIGHT_SAMPLES]).astype(int)
        parts = (tops > 0).reshape(self.deep, HEIGHT_SAMPLES, self.across, HEIGHT_SAMPLES)
        self.heights = fill_slots(heights, parts.mean((1, 3)))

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
        turned = np.zeros(len(faces), bool)
        for rotation in range(4) if side == 4 else [side]:
            colours, seen, lights, shades = self.photographs[rotation].look_up(turn(points, rotation))
            seen &= ~lights.any(1)[:, None]
            total += (colours * seen[..., None]).sum(1)
            weight += seen.sum(1)
            turned |= shades.any(1)
        good = (weight >= SAMPLES) & ~self._ends(side, faces)
        good &= turned | ~self._shadowed(side, faces)
        means = np.zeros((len(faces), 3))
        means[good] = total[good] / weight[good, None]
        return self._fill_unseen(faces, means, good)

    @staticmethod
    def _goes_on(side: int, faces: np.ndarray) -> np.ndarray:
        """Whether the wall of each face goes on for two metres to the left."""
        step = turn(np.array([-1, 0, 0]), -side)
        known = set(map(tuple, faces.tolist()))
        near, far = ((faces + step * distance).tolist() for distance in (1, 2))
        return np.array([tuple(a) in known and tuple(b) in known for a, b in zip(near, far)], bool)

    def _ends(self, side: int, faces: np.ndarray) -> np.ndarray:
        """Which faces are the last on the right of a wall.

        The solid is up to a metre bigger than the building in the pictures, so these faces show the
        shaded wall round the corner.
        """
        if side == 4:
            return np.zeros(len(faces), bool)
        ahead = turn(np.array([1, 0, 0]), -side)
        known = set(map(tuple, faces.tolist()))
        last = [tuple(face) not in known for face in (faces + ahead).tolist()]
        return np.array(last, bool) & self._goes_on(side, faces)

    def _shadowed(self, side: int, faces: np.ndarray) -> np.ndarray:
        """Which faces lie in the painted shadow of a wall jutting out to their left."""
        found = np.zeros(len(faces), bool)
        if side == 4:
            return found
        towards_sun = turn(np.array([-1, 0, 1]), -side)
        around = np.pad(self.heights, SHADOW_REACH)
        for distance in range(1, SHADOW_REACH + 1):
            column, level, row = (faces + towards_sun * distance).T
            found |= around[row + SHADOW_REACH, column + SHADOW_REACH] > level + distance
        return found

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
