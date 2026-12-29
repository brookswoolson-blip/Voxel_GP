"""Colours and shapes for the game: a small palette, a texture of one-metre texels and few quads."""

import json
import struct

import numpy as np
from PIL import Image

from voxel_building import FACINGS, SIDES, VoxelBuilding

PALETTE_SIZE = 24
ATLAS_WIDTH = 256
GUTTER = 2
FOUNDATION = 4.0
# The pictures are dim and a little lavender; the game's own buildings are bright and warm.
WARMTH = np.array([1.04, 1.0, 0.94])
BRIGHTNESS = 1.24
SATURATION = 1.22
CONTRAST = 1.1


def brighten(colours: np.ndarray) -> np.ndarray:
    """Colours as bright and clear as the rest of the game's."""
    colours = colours * WARMTH
    grey = colours.mean(1, keepdims=True)
    colours = (grey + (colours - grey) * SATURATION) * BRIGHTNESS
    middle = colours.mean()
    return np.clip(middle + (colours - middle) * CONTRAST, 8, 250)


def reduce(colours: np.ndarray, count: int = PALETTE_SIZE) -> np.ndarray:
    """The same colours with at most count different ones (k-means from a fixed start)."""
    kinds, amounts = np.unique((colours // 4).astype(int), axis=0, return_counts=True)
    kinds = kinds * 4 + 2.0
    centres = [kinds[amounts.argmax()]]
    apart = ((kinds - centres[0]) ** 2).sum(1)
    while len(centres) < min(count, len(kinds)):
        centres.append(kinds[(apart * np.sqrt(amounts)).argmax()])
        apart = np.minimum(apart, ((kinds - centres[-1]) ** 2).sum(1))
    centres = np.array(centres)
    for _ in range(25):
        nearest = ((kinds[:, None] - centres) ** 2).sum(2).argmin(1)
        for number in range(len(centres)):
            own = nearest == number
            if own.any():
                centres[number] = np.average(kinds[own], axis=0, weights=amounts[own])
    return centres[((colours[:, None] - centres) ** 2).sum(2).argmin(1)]


def rectangles(sheet: np.ndarray) -> list[tuple]:
    """Cover the filled cells of a sheet with rectangles: (row, column, height, width)."""
    left = sheet.copy()
    found = []
    for row, column in zip(*np.nonzero(sheet)):
        if not left[row, column]:
            continue
        width = height = 1
        while column + width < left.shape[1] and left[row, column + width]:
            width += 1
        while row + height < left.shape[0] and left[row + height, column : column + width].all():
            height += 1
        left[row : row + height, column : column + width] = False
        found.append((int(row), int(column), height, width))
    return found


class BlockArt:
    """A building's quads and its texture."""

    def __init__(self, building: VoxelBuilding):
        self.building = building
        self.quads = []  # (side, plane, row, column, height, width, texels)
        together = np.concatenate([building.colours[side] for side in SIDES])
        painted = np.split(
            reduce(brighten(together)),
            np.cumsum([len(building.colours[side]) for side in SIDES])[:-1],
        )
        for number, side in enumerate(SIDES):
            self._cut_side(number, building.faces[side], painted[number])
        self._pack()

    def _cut_side(self, side: int, faces: np.ndarray, colours: np.ndarray) -> None:
        """Join the faces of one side, plane by plane."""
        depth_axis = int(np.abs(FACINGS[side]).argmax())
        row_axis, column_axis = {0: (1, 2), 1: (2, 0), 2: (1, 0)}[depth_axis]
        for plane in np.unique(faces[:, depth_axis]):
            own = faces[:, depth_axis] == plane
            rows, columns = faces[own][:, row_axis], faces[own][:, column_axis]
            filled = np.zeros((rows.max() + 1, columns.max() + 1), bool)
            texels = np.zeros((*filled.shape, 3))
            filled[rows, columns] = True
            texels[rows, columns] = colours[own]
            for row, column, height, width in rectangles(filled):
                part = texels[row : row + height, column : column + width]
                self.quads.append((side, int(plane), row, column, height, width, part))

    def _pack(self) -> None:
        """Find each quad a place in the texture, tallest first, in rows."""
        self.places = [None] * len(self.quads)
        x = y = tallest = 0
        for number in sorted(range(len(self.quads)), key=lambda n: -self.quads[n][4]):
            height, width = (size + 2 * GUTTER for size in self.quads[number][4:6])
            if x + width > ATLAS_WIDTH:
                x, y, tallest = 0, y + tallest, 0
            self.places[number] = (x + GUTTER, y + GUTTER)
            x, tallest = x + width, max(tallest, height)
        self.atlas = np.zeros((-(-(y + tallest) // 4) * 4, ATLAS_WIDTH, 3), np.uint8)
        for (left, top), quad in zip(self.places, self.quads):
            height, width = quad[4:6]
            bordered = np.pad(quad[6], ((GUTTER,) * 2, (GUTTER,) * 2, (0, 0)), "edge")
            self.atlas[
                top - GUTTER : top + height + GUTTER, left - GUTTER : left + width + GUTTER
            ] = bordered.round()

    def arrays(self) -> tuple:
        """Corners, normals, texture places and corner numbers of all quads."""
        corners, normals, places, numbers = [], [], [], []
        for (left, top), quad in zip(self.places, self.quads):
            side, plane, row, column, height, width, _ = quad
            low, high = row, row + height
            self._add_quad(corners, normals, numbers, side, plane, (low, high), (column, column + width))
            places += [
                (left, top), (left + width, top), (left + width, top + height), (left, top + height)
            ]
            if side < 4 and row == 0:
                # The walls go on below the ground, in the colours of the lowest blocks.
                self._add_quad(
                    corners, normals, numbers, side, plane, (-FOUNDATION, 0), (column, column + width)
                )
                places += [(left, top + 0.5), (left + width, top + 0.5)] * 2
                places[-2:] = places[-2:][::-1]
        size = np.array([self.atlas.shape[1], self.atlas.shape[0]])
        middle = np.array([self.building.across / 2, 0, self.building.deep / 2])
        return (
            np.array(corners, np.float32) - middle.astype(np.float32),
            np.array(normals, np.float32),
            (np.array(places) / size).astype(np.float32),
            np.array(numbers, np.uint16 if len(corners) < 65536 else np.uint32),
        )

    @staticmethod
    def _add_quad(corners, normals, numbers, side, plane, rows, columns) -> None:
        """Add one rectangle, its corners in the order the texture places are given."""
        facing = FACINGS[side]
        depth_axis = int(np.abs(facing).argmax())
        row_axis, column_axis = {0: (1, 2), 1: (2, 0), 2: (1, 0)}[depth_axis]
        first, quad = len(corners), []
        for row, column in ((0, 0), (0, 1), (1, 1), (1, 0)):
            corner = [0.0, 0.0, 0.0]
            corner[depth_axis] = plane + (1 if facing.sum() > 0 else 0)
            corner[row_axis], corner[column_axis] = rows[row], columns[column]
            quad.append(corner)
        corners += quad
        normals += [facing] * 4
        a, b, c = np.array(quad[:3])
        order = (0, 1, 2, 0, 2, 3) if np.cross(b - a, c - a) @ facing > 0 else (0, 2, 1, 0, 3, 2)
        numbers += [first + corner for corner in order]

    def save(self, path: str) -> None:
        """Write path.png and path.glb, which uses it."""
        indexed = Image.fromarray(self.atlas).quantize(PALETTE_SIZE + 1, dither=Image.Dither.NONE)
        indexed.save(path + ".png", optimize=True)
        write_glb(path, self.arrays())


def write_glb(path: str, arrays: tuple) -> None:
    """A binary glTF file with one mesh. Its texture is the picture of the same name."""
    corners, normals, places, numbers = arrays
    short = numbers.dtype == np.uint16
    kinds = [("VEC3", 5126), ("VEC3", 5126), ("VEC2", 5126), ("SCALAR", 5123 if short else 5125)]
    blob, views, accessors = b"", [], []
    for number, (values, (shape, kind)) in enumerate(zip(arrays, kinds)):
        data = values.tobytes()
        target = 34963 if number == 3 else 34962
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), "target": target})
        accessors.append({"bufferView": number, "componentType": kind, "count": len(values), "type": shape})
        blob += data + b"\0" * (-len(data) % 4)
    accessors[0] |= {"min": corners.min(0).tolist(), "max": corners.max(0).tolist()}
    name = path.rsplit("/", 1)[-1]
    attributes = {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}
    surface = {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 0.9}
    scene = {
        "asset": {"version": "2.0"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": name}],
        "meshes": [{"name": name, "primitives": [{"attributes": attributes, "indices": 3, "material": 0}]}],
        "materials": [{"name": name, "pbrMetallicRoughness": surface}],
        "textures": [{"source": 0, "sampler": 0}],
        "samplers": [{"magFilter": 9728, "minFilter": 9986}],
        "images": [{"uri": name + ".png"}],
        "buffers": [{"byteLength": len(blob)}],
        "bufferViews": views,
        "accessors": accessors,
    }
    text = json.dumps(scene, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path + ".glb", "wb") as file:
        file.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        file.write(struct.pack("<I4s", len(text), b"JSON") + text)
        file.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)
