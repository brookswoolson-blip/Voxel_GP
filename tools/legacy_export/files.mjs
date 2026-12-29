// Writers for the file formats the export produces.
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';

export function save(path, content) {
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, content);
}

// JSON that stays readable and diffs well: short lists and objects are kept on one line.
export function toJson(value, indent = '') {
  const flat = JSON.stringify(value);
  if (value === null || typeof value !== 'object' || flat.length + indent.length <= 96) {
    return flat.replace(/([,:])(?=(?:[^"]*"[^"]*")*[^"]*$)/g, '$1 ');
  }
  const inner = indent + '  ';
  const isList = Array.isArray(value);
  const parts = isList
    ? value.map((item) => inner + toJson(item, inner))
    : Object.entries(value).map(([k, v]) => `${inner}${JSON.stringify(k)}: ${toJson(v, inner)}`);
  return `${isList ? '[' : '{'}\n${parts.join(',\n')}\n${indent}${isList ? ']' : '}'}`;
}

export function saveJson(path, value) {
  save(path, toJson(value) + '\n');
}

// 16-bit PCM WAV from one or two lists of samples in -1..1.
export function toWav(channels, rate) {
  const frames = channels[0].length;
  const data = Buffer.alloc(44 + frames * channels.length * 2);
  data.write('RIFF', 0);
  data.writeUInt32LE(data.length - 8, 4);
  data.write('WAVEfmt ', 8);
  data.writeUInt32LE(16, 16);
  data.writeUInt16LE(1, 20);
  data.writeUInt16LE(channels.length, 22);
  data.writeUInt32LE(rate, 24);
  data.writeUInt32LE(rate * channels.length * 2, 28);
  data.writeUInt16LE(channels.length * 2, 32);
  data.writeUInt16LE(16, 34);
  data.write('data', 36);
  data.writeUInt32LE(data.length - 44, 40);
  let at = 44;
  for (let i = 0; i < frames; i++) {
    for (const samples of channels) {
      data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, samples[i])) * 32767), at);
      at += 2;
    }
  }
  return data;
}

function chunk(id, content) {
  const head = Buffer.alloc(12);
  head.write(id, 0);
  head.writeUInt32LE(content.length, 4);
  return Buffer.concat([head, content]);
}

// A MagicaVoxel .vox file. Voxels are [x, y, z, palette index from 1]; colours are [r, g, b].
export function toVox(size, voxels, colours) {
  const dimensions = Buffer.alloc(12);
  size.forEach((value, i) => dimensions.writeUInt32LE(value, i * 4));
  const cells = Buffer.alloc(4 + voxels.length * 4);
  cells.writeUInt32LE(voxels.length, 0);
  voxels.forEach((voxel, i) => voxel.forEach((v, j) => cells.writeUInt8(v, 4 + i * 4 + j)));
  const palette = Buffer.alloc(1024);
  colours.forEach((colour, i) => [...colour, 255].forEach((v, j) => palette.writeUInt8(v, i * 4 + j)));
  const children = Buffer.concat([
    chunk('SIZE', dimensions), chunk('XYZI', cells), chunk('RGBA', palette),
  ]);
  const main = Buffer.alloc(12);
  main.write('MAIN', 0);
  main.writeUInt32LE(children.length, 8);
  const magic = Buffer.alloc(8);
  magic.write('VOX ', 0);
  magic.writeUInt32LE(150, 4);
  return Buffer.concat([magic, main, children]);
}
