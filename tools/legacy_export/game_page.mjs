// Opens the original browser game and gives access to the variables inside its script block.
import { readFileSync, mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';

export const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const { chromium } = createRequire(import.meta.url)('playwright');

// The game keeps everything in one block, so an eval placed at its end can reach all of it. The
// start-up call is cut out: nothing is built or drawn while exporting.
export async function openGame() {
  const html = readFileSync(join(ROOT, 'Voxel Grand Prix.html'), 'utf8');
  const start = html.lastIndexOf('(async()=>{let id=');
  const end = html.lastIndexOf('}\n</script>');
  const page = html.slice(0, start) + 'window.inGame=s=>eval(s);\n' + html.slice(end);
  const file = join(mkdtempSync(join(tmpdir(), 'vgp-')), 'game.html');
  writeFileSync(file, page);
  const browser = await chromium.launch();
  const tab = await browser.newPage();
  tab.on('pageerror', (error) => console.error('page error:', error.message));
  await tab.goto('file://' + file, { waitUntil: 'domcontentloaded' });
  await tab.waitForFunction(() => window.inGame);
  const run = (code) => tab.evaluate((source) => window.inGame(source), code);
  return { browser, run };
}
