"""Reads SimCity 4 building models (.SC4Model): the simple solid and its four pictures.

A model file is a DBPF archive. For every zoom and rotation it holds an S3D mesh, a plain solid
of the building, and FSH pictures of the finished building as the game's camera sees it. This
module only reads files; it never writes to them.
"""

import struct
from dataclasses import dataclass

import numpy as np

MESH_TYPE = 0x5AD0E817
PICTURE_TYPE = 0x7AB50E44
NEAREST_ZOOM = 0x30400
ROTATION_STEP = 0x10
# The night pictures have the numbers of the day pictures plus this.
NIGHT_STEP = 0x8000
# A red light in a night picture is at least this bright, and this much redder than anything else.
LIGHT_BRIGHTNESS = 180
LIGHT_REDNESS = 120
# By day its tube is only this much redder than anything else.
TUBE_REDNESS = 30


@dataclass
class View:
    """One rotation: triangles in metres and where each corner is in which picture."""

    corners: np.ndarray  # (triangles, 3, 3): right, up, towards the camera
    pixels: np.ndarray  # (triangles, 3, 2)
    pictures: list  # one (height, width, 5) array per triangle: colour, opacity, light


def unpack(data: bytes) -> bytes:
    """Undo the QFS compression of an archive entry."""
    size = int.from_bytes(data[2:5], "big")
    at = 8 if data[0] & 1 else 5
    out = bytearray()
    while at < len(data):
        head = data[at]
        if head < 0x80:
            second = data[at + 1]
            at += 2
            plain, length = head & 3, ((head & 0x1C) >> 2) + 3
            back = ((head & 0x60) << 3) + second + 1
        elif head < 0xC0:
            second, third = data[at + 1 : at + 3]
            at += 3
            plain, length = second >> 6, (head & 0x3F) + 4
            back = ((second & 0x3F) << 8) + third + 1
        elif head < 0xE0:
            second, third, fourth = data[at + 1 : at + 4]
            at += 4
            plain, length = head & 3, ((head & 0x0C) << 6) + fourth + 5
            back = ((head & 0x10) << 12) + (second << 8) + third + 1
        else:
            last = head >= 0xFC
            plain = head & 3 if last else ((head & 0x1F) << 2) + 4
            out += data[at + 1 : at + 1 + plain]
            at += 1 + plain
            if last:
                break
            continue
        out += data[at : at + plain]
        at += plain
        start = len(out) - back
        for step in range(length):
            out.append(out[start + step])
    return bytes(out[:size])


def read_archive(path: str) -> dict:
    """Every entry of an archive by its type, group and instance numbers."""
    with open(path, "rb") as file:
        data = file.read()
    count, index, _ = struct.unpack_from("<III", data, 36)
    entries = {}
    for number in range(count):
        kind, group, instance, start, length = struct.unpack_from("<IIIII", data, index + 20 * number)
        entry = data[start : start + length]
        if len(entry) > 9 and entry[4] & 0xFE == 0x10 and entry[5] == 0xFB:
            entry = unpack(entry[4:])
        entries[kind, group, instance] = entry
    return entries


class _Reader:
    """Walks through the packed numbers of a mesh."""

    def __init__(self, data: bytes, at: int):
        self.data, self.at = data, at

    def take(self, layout: str):
        values = struct.unpack_from("<" + layout, self.data, self.at)
        self.at += struct.calcsize("<" + layout)
        return values if len(values) > 1 else values[0]


def read_mesh(data: bytes) -> list:
    """The parts of an S3D mesh as (corners with texture places, corner numbers, picture)."""
    read = _Reader(data, 12)
    read.take("I")
    minor = read.take("HH")[1]
    read.take("II")
    corners, numbers, pictures = [], [], []
    for _ in range(read.take("I")):
        _, count = read.take("HH")
        if minor >= 5:
            read.take("I")
            stride = 20
        else:
            stride = read.take("H")
        corners.append(
            np.array([struct.unpack_from("<5f", data, read.at + i * stride) for i in range(count)])
        )
        read.at += count * stride
    read.take("II")
    for _ in range(read.take("I")):
        count = read.take("HHH")[2]
        numbers.append(np.array(struct.unpack_from(f"<{count}H", data, read.at)))
        read.at += 2 * count
    read.take("II")
    for _ in range(read.take("I")):
        count = read.take("H")
        read.at += 12 * count
    read.take("II")
    for _ in range(read.take("I")):
        for _ in range(read.take("IBBBBHIBB")[-1]):
            pictures.append(read.take("I"))
            read.at += 8 if minor >= 5 else 6
            read.at += 1 + data[read.at]
    return list(zip(corners, numbers, pictures))


def read_picture(data: bytes) -> np.ndarray:
    """An FSH picture (DXT1 or DXT3) as red, green, blue and opacity from 0 to 255."""
    start = struct.unpack_from("<I", data, 20)[0]
    code = data[start] & 0x7F
    width, height = struct.unpack_from("<HH", data, start + 4)
    across, down = (width + 3) // 4, (height + 3) // 4
    count = across * down
    if code not in (0x60, 0x61):
        raise ValueError(f"picture format {code:#x} is not supported")
    size = 16 if code == 0x61 else 8
    blocks = np.frombuffer(data, np.uint8, count * size, start + 16).reshape(count, size)
    opacity = np.full((count, 16), 255)
    if code == 0x61:
        nibbles = blocks[:, :8]
        opacity = np.stack([nibbles & 15, nibbles >> 4], 2).reshape(count, 16) * 17
        blocks = blocks[:, 8:]
    first, second = (blocks[:, i].astype(int) | blocks[:, i + 1].astype(int) << 8 for i in (0, 2))

    def widen(colour):
        parts = (colour >> 11) * 255 / 31, (colour >> 5 & 63) * 255 / 63, (colour & 31) * 255 / 31
        return np.stack(parts, 1)

    low, high = widen(first), widen(second)
    four = ((first > second) | (code == 0x61))[:, None]
    middle = np.where(four, (2 * low + high) / 3, (low + high) / 2)
    palette = np.stack([low, high, middle, np.where(four, (low + 2 * high) / 3, 0)], 1)
    bits = blocks[:, 4:8].astype(np.int64) @ (256 ** np.arange(4))
    choice = bits[:, None] >> 2 * np.arange(16) & 3
    if code == 0x60:
        opacity = np.where(~four & (choice == 3), 0, opacity)
    texels = np.dstack([palette[np.arange(count)[:, None], choice], opacity])
    texels = texels.reshape(down, across, 4, 4, 4).transpose(0, 2, 1, 3, 4)
    return texels.reshape(down * 4, across * 4, 4)[:height, :width]


def redness(picture: np.ndarray) -> np.ndarray:
    """How much redder than green or blue each pixel is."""
    return picture[:, :, 0] - picture[:, :, 1:3].max(2)


def find_lights(day: np.ndarray, night: np.ndarray) -> np.ndarray:
    """Where there is a red light: it glows by night, and its red tube shows by day as well.

    A wall that coloured light falls on is not red by day, so it is not taken for a light.
    """
    glows = (night[:, :, 0] > LIGHT_BRIGHTNESS) & (redness(night) > LIGHT_REDNESS)
    padded = np.pad(glows & (redness(day) > TUBE_REDNESS), 1)
    # The pixels right beside a tube are a mixture of it and the wall.
    height, width = glows.shape
    near = [padded[y : y + height, x : x + width] for y in range(3) for x in range(3)]
    return np.logical_or.reduce(near)


def read_day_picture(entries: dict, group: int, name: int) -> np.ndarray:
    """A day picture with a fifth layer: 1 where the building has a light that is off by day."""
    picture = read_picture(entries[PICTURE_TYPE, group, name])
    lights = np.zeros(picture.shape[:2])
    night = entries.get((PICTURE_TYPE, group, name + NIGHT_STEP))
    if night is not None:
        lights = find_lights(picture, read_picture(night))
    return np.dstack([picture, lights])


def read_views(path: str) -> list[View]:
    """The four rotations at the nearest zoom, by day: south, west, north and east sides."""
    entries = read_archive(path)
    group = next(key[1] for key in entries if key[0] == MESH_TYPE)
    views = []
    for rotation in range(4):
        instance = NEAREST_ZOOM + rotation * ROTATION_STEP
        corners, pixels, pictures = [], [], []
        for points, numbers, name in read_mesh(entries[MESH_TYPE, group, instance]):
            picture = read_day_picture(entries, group, name)
            size = (picture.shape[1], picture.shape[0])
            triangles = points[numbers[: len(numbers) // 3 * 3]].reshape(-1, 3, 5)
            corners.append(triangles[:, :, :3])
            pixels.append(triangles[:, :, 3:] * size)
            pictures += [picture] * len(triangles)
        views.append(View(np.concatenate(corners), np.concatenate(pixels), pictures))
    return views
