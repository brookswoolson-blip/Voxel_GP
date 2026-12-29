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


@dataclass
class View:
    """One rotation: triangles in metres and where each corner is in which picture."""

    corners: np.ndarray  # (triangles, 3, 3): right, up, towards the camera
    pixels: np.ndarray  # (triangles, 3, 2)
    pictures: list  # one (height, width, 4) array per triangle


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


def read_views(path: str) -> list[View]:
    """The four rotations at the nearest zoom, by day: south, west, north and east sides."""
    entries = read_archive(path)
    group = next(key[1] for key in entries if key[0] == MESH_TYPE)
    views = []
    for rotation in range(4):
        instance = NEAREST_ZOOM + rotation * ROTATION_STEP
        corners, pixels, pictures = [], [], []
        for points, numbers, name in read_mesh(entries[MESH_TYPE, group, instance]):
            picture = read_picture(entries[PICTURE_TYPE, group, name])
            size = (picture.shape[1], picture.shape[0])
            triangles = points[numbers[: len(numbers) // 3 * 3]].reshape(-1, 3, 5)
            corners.append(triangles[:, :, :3])
            pixels.append(triangles[:, :, 3:] * size)
            pictures += [picture] * len(triangles)
        views.append(View(np.concatenate(corners), np.concatenate(pixels), pictures))
    return views
