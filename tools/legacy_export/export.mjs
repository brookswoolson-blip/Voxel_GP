// Turns the data written into the original game's source code into separate files for Godot.
//   NODE_PATH=$(npm root -g) node tools/legacy_export/export.mjs
import { join } from 'node:path';
import { ROOT, openGame } from './game_page.mjs';
import { save } from './files.mjs';
import { exportTracks } from './tracks.mjs';
import { exportCars } from './cars.mjs';
import { exportSounds } from './sounds.mjs';
import { exportReference } from './reference.mjs';

const project = join(ROOT, 'godot');
const data = join(project, 'data');
const assets = join(project, 'assets');
const { browser, run } = await openGame();
await exportTracks(run, data);
await exportCars(run, data, assets);
const splash = await run("document.getElementById('splimg').src.split(',')[1]");
save(join(assets, 'images', 'splash.jpg'), Buffer.from(splash, 'base64'));
await exportReference(run, join(project, 'tests', 'reference'));
await exportSounds(run, data, assets);
await browser.close();
