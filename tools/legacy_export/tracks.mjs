// Track layouts, one JSON file each, plus the street circuits' surroundings and the themes.
import { saveJson } from './files.mjs';

// The heights the original worked out in code, described as data.
const GROUND = {
  dsm: { type: 'river_valley', west: [-0.016, 0.01], east: [0.012, 0.01] },
  i29: { type: 'flat', height: 0 },
  sp: { type: 'flat', height: 1.5 },
  mph: { type: 'waves', x: [0.004, 1.2], y: [0.003, 1.3] },
  lime: { type: 'ramp', height: 18, x_from: -20, x_to: -340, y_from: 60, y_to: -180 },
  brainerd: { type: 'waves', x: [0.003, 1.5], y: [0.0025, 1.5] },
};

const READ_TRACKS = `JSON.stringify(TRACKS.map(t=>({...t,region:REGIONS[TMETA[t.id][0]],
  country:TMETA[t.id][1],rainy_days:RAIN_DAYS[t.id],ground:undefined,scenery:undefined})))`;

const FAR = 3000;

function layout(track) {
  if (track.seq) {
    const segments = track.seq.map((g) => (g[0] === 'S'
      ? { type: 'straight', length: g[1], name: g[2], end_height: g[3], bank: g[4] || 0 }
      : { type: 'arc', degrees: g[1], radius: g[2], name: g[3], end_height: g[4], bank: g[5] || 0 }));
    return { layout: 'segments', length: track.len, segments };
  }
  if (track.pts) {
    const { x, y, z } = track.pts;
    const sections = track.names.map(([from, to, name]) => ({ from, to, name }));
    const points = x.map((value, i) => [value, y[i], z[i]]);
    return { layout: 'points', start_index: track.start, sections, points };
  }
  const corners = track.poly.map(([x, y, radius, name, exit_name]) => ({ x, y, radius, name, exit_name }));
  return { layout: 'polygon', scale: track.scale || 1, corners };
}

function describe(track, heights) {
  const ground = track.id === 'ratl' ? { type: 'points', points: heights } : GROUND[track.id];
  const stands = (track.stands || []).map((s) => ({
    side: s.side, slope: s.slope || 0.55,
    ...(s.from === undefined ? { start: s.a, end: s.b } : { from_share: s.from, to_share: s.to }),
  }));
  return {
    id: track.id, name: track.name, place: track.place, country: track.country,
    region: track.region, info: track.info, note: track.note, theme: track.theme,
    half_width: track.half || 6, street: !!track.street, oval: !!track.oval,
    board_unit: track.boards || '', rainy_days: track.rainy_days,
    ...(track.pit ? { pit: { side: track.pit.side, start: track.pit.a, end: track.pit.b } } : {}),
    stands, ...(ground ? { ground } : {}), ...layout(track),
  };
}

const READ_THEMES = `JSON.stringify(Object.fromEntries(Object.entries(THEMES).map(([k,t])=>{
  const at=f=>t.trees(f);let cut=null;for(let f=-3;f<=3;f+=.05)if(cut===null&&at(f)!==at(-3))cut=f;
  return [k,{hills:t.hills,grass:t.grass,tree:t.tree,tree_height:t.treeH||[0,0],crops:!!t.crops,
    oaks:!!t.oak,city_blocks:!!t.blocks,outside:t.out||t.grass,
    forest_above:cut===null?99:Math.round((cut-.05)*10)/10,dense:at(3),sparse:at(-3)}]})))`;

export async function exportTracks(run, data) {
  const heights = JSON.parse(await run('JSON.stringify(RATL_H)'));
  const tracks = JSON.parse(await run(READ_TRACKS));
  for (const track of tracks) saveJson(`${data}/tracks/${track.id}.json`, describe(track, heights));
  saveJson(`${data}/themes.json`, JSON.parse(await run(READ_THEMES)));
  const towers = JSON.parse(await run('JSON.stringify(DSM_TOWERS)')).map((t) => ({
    name: t[0], x: t[1], y: t[2], width: t[3], depth: t[4], height: t[5], wall: t[6], window: t[7], top: t[8],
  }));
  const [streetsX, streetsY] = JSON.parse(await run('JSON.stringify([DSM_X,DSM_Y])'));
  saveJson(`${data}/scenery/dsm.json`, {
    kind: 'downtown', streets_x: streetsX, streets_y: streetsY, towers,
    // Painted in order; far reaches past the edge of the map. [from x, from y, to x, to y]
    areas: [
      { cover: 'meadow', area: [-FAR, -FAR, FAR, FAR] },
      { cover: 'pavement', area: [-1600, -470, -70, 1150] },
      { cover: 'streets' },
      { cover: 'tarmac', area: [-FAR, 955, FAR, 1010] },
      { cover: 'water', area: [-70, -FAR, 55, FAR], drop: 5 },
    ],
    lanes: [{ cover: 'tarmac', width: 14, from: [-480, 620], to: [-1117, 960] }],
    houses: true,
    walls: [[150, 86, 64], [176, 150, 120], [196, 188, 170], [128, 120, 112], [160, 110, 84],
      [206, 196, 178], [112, 96, 84]],
  });
  saveJson(`${data}/scenery/sp.json`, {
    kind: 'beachfront', streets_x: [-560, -420, -280, -140, 0, 130, 265, 400],
    streets_y: [-1000, -880, -740, -600, -460, -320, -180, -40, 100, 240, 380, 520, 660, 800, 990, 1100],
    towers: [],
    areas: [
      { cover: 'meadow', area: [-FAR, -FAR, FAR, FAR] },
      { cover: 'streets' },
      { cover: 'sand', area: [432, -FAR, 555, FAR], drop: 0.5 },
      { cover: 'surf', area: [555, -FAR, 575, FAR], drop: 1.3 },
      { cover: 'water', area: [575, -FAR, FAR, FAR], drop: 2.7 },
      { cover: 'water', area: [-FAR, -FAR, -690, FAR], drop: 2.5 },
    ],
    palms: { x: 440, from: -1000, to: 1100, every: 24 },
    beach_stands: { x: [411, 430], from: -60, to: 470, every: 60, length: 28 },
    walls: [[238, 236, 226], [230, 214, 190], [214, 226, 226], [236, 206, 190], [206, 214, 226],
      [246, 240, 214]],
  });
  saveJson(`${data}/scenery/i29.json`, {
    kind: 'paddock',
    areas: [
      { cover: 'meadow', area: [-760, -FAR, -700, FAR] },
      { cover: 'tarmac', area: [-753, -FAR, -737, FAR] },
      { cover: 'tarmac', area: [-723, -FAR, -707, FAR] },
      { cover: 'tarmac', area: [-460, -280, 260, -60] },
      { cover: 'tarmac', area: [-400, -320, 120, -300] },
    ],
    lanes: [{ cover: 'ballast', width: 10, from: [-1280, -1660], to: [2000, 800] }],
  });
}
