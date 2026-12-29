// Sounds: crash effects and loops as WAV, the eleven tunes as Ogg Vorbis (needs ffmpeg).
import { execFileSync } from 'node:child_process';
import { mkdirSync, rmSync } from 'node:fs';
import { save, saveJson, toWav } from './files.mjs';
import { slug } from './cars.mjs';

const RATE = 44100;
const snake = (name) => name.replace(/[A-Z]/g, (letter) => '_' + letter.toLowerCase());

async function exportEffects(run, assets) {
  const counts = JSON.parse(await run('JSON.stringify(SFXN)'));
  for (const [kind, count] of Object.entries(counts)) {
    for (let take = 1; take <= count; take++) {
      const samples = await run(`Array.from(synthSfx('${kind}',${take},${RATE}))`);
      save(`${assets}/audio/effects/${snake(kind)}_${take}.wav`, toWav([samples], RATE));
    }
  }
}

// One loop holds 60 periods of a quarter of the firing frequency, so the uneven idle ("lope"),
// which always runs at a whole fraction of it, closes on itself too.
const PERIOD = 784;
const PERIODS = 60;
const engineLoop = (key) => `(()=>{const e=ENGT['${key}'],H=48,n=${PERIOD * PERIODS},out=new Float32Array(n);
  const amp=r=>{const k=ENG_RAT.findIndex(x=>Math.abs(x-r)<1e-6);if(k>=0)return e.prof[k];if(r>8)return e.prof[13]*(8/r)**2;
    for(let k=1;k<ENG_RAT.length;k++)if(r<ENG_RAT[k]){const u=(r-ENG_RAT[k-1])/(ENG_RAT[k]-ENG_RAT[k-1]);
      return(e.prof[k-1]+(e.prof[k]-e.prof[k-1])*u)*.6}return 0};
  const a=[];let ss=0;for(let h=1;h<=H;h++){a[h]=amp(h/4);ss+=a[h]*a[h]}const g=.5/Math.sqrt(ss/2);
  const wave=new Float32Array(${PERIOD});for(let i=0;i<${PERIOD};i++)for(let h=1;h<=H;h++)wave[i]+=a[h]*g*Math.cos(2*Math.PI*h*i/${PERIOD});
  const cycles=${PERIODS}/(e.perRev/2),d=e.lope*.6;let pk=0;
  for(let i=0;i<n;i++){out[i]=wave[i%${PERIOD}]*(1-d/2-d/2*Math.sin(2*Math.PI*cycles*i/n));pk=Math.max(pk,Math.abs(out[i]))}
  return[pk,Array.from(out,v=>v*.95/pk)]})()`;

async function exportEngines(run, data, assets) {
  const types = JSON.parse(await run('JSON.stringify(ENGT)'));
  const sounds = {};
  for (const [key, type] of Object.entries(types)) {
    const [peak, samples] = await run(engineLoop(key));
    save(`${assets}/audio/engines/${key}.wav`, toWav([samples], RATE));
    sounds[key] = {
      fires_per_rev: type.perRev, brightness: type.bright, noise: type.noise,
      electric: !!type.ev, level: Math.round((peak / 0.95) * 1000) / 1000,
    };
  }
  saveJson(`${data}/engine_sounds.json`, { loop_hz: RATE / PERIOD, sounds });
}

// Seeded noise, cross-faded into its own start so that it loops without a click.
function noise(seconds, seed) {
  let state = seed;
  const next = () => {
    state = (Math.imul(state, 1664525) + 1013904223) >>> 0;
    return state / 2147483648 - 1;
  };
  return Float32Array.from({ length: Math.round(seconds * RATE) }, next);
}

function bandPass(input, hz, q) {
  const w = (2 * Math.PI * hz) / RATE;
  const alpha = Math.sin(w) / (2 * q);
  const out = new Float32Array(input.length);
  let [x1, x2, y1, y2] = [0, 0, 0, 0];
  for (let pass = 0; pass < 2; pass++) { // the second pass starts from the end's state: a seamless loop
    for (let i = 0; i < input.length; i++) {
      const y = (alpha * (input[i] - x2) + 2 * Math.cos(w) * y1 - (1 - alpha) * y2) / (1 + alpha);
      [x2, x1, y2, y1] = [x1, input[i], y1, y];
      out[i] = y;
    }
  }
  return out;
}

function exportLoops(assets) {
  const hiss = noise(2, 7);
  const save01 = (name, samples) => {
    const peak = samples.reduce((top, v) => Math.max(top, Math.abs(v)), 0);
    save(`${assets}/audio/loops/${name}.wav`, toWav([samples.map((v) => (v * 0.9) / peak)], RATE));
  };
  save01('noise', hiss);
  const low = bandPass(hiss, 450, 0.5);
  save01('rain', bandPass(hiss, 3200, 0.45).map((v, i) => v + low[i] * 0.5));
  const grit = bandPass(hiss, 900, 3);
  const phase = (hz, i) => 2 * Math.PI * hz * (i / RATE);
  save01('tyre_squeal', hiss.map((_, i) => {
    const tone = phase(820, i) + 3 * Math.sin(phase(3.5, i)); // whole cycles in two seconds
    return (2 / Math.PI) * Math.asin(Math.sin(tone)) * 0.35 + grit[i] * 0.5;
  }));
}

const renderTune = (index) => `(async()=>{const T=TUNES[${index}],len=nSteps(T)*stepLen(T)+1.5;
  mc=new OfflineAudioContext(2,Math.ceil(len*${RATE}),${RATE});MUS.pulse=null;musicInit();STEP=stepLen(T);TN=T;lastLead=0;
  MUS.gain=mc.createGain();MUS.gain.connect(mc.destination);musicFx();
  for(let k=0;k<nSteps(T);k++){FADE=songFade(T,k);playStep(k,.02+k*STEP)}
  const b=await mc.startRendering(),chans=[b.getChannelData(0),b.getChannelData(1)];
  let pk=0;for(const c of chans)for(const v of c)pk=Math.max(pk,Math.abs(v));
  const out=new Int16Array(b.length*2);for(let i=0;i<b.length;i++)for(let c=0;c<2;c++)out[i*2+c]=chans[c][i]/pk*.9*32767;
  const u=new Uint8Array(out.buffer);let s='';for(let i=0;i<u.length;i+=32768)s+=String.fromCharCode(...u.subarray(i,i+32768));
  return btoa(s)})()`;

async function exportMusic(run, data, assets) {
  const names = JSON.parse(await run('JSON.stringify(TUNES.map(t=>t.name))'));
  mkdirSync(`${assets}/audio/music`, { recursive: true });
  for (const [index, name] of names.entries()) {
    const raw = `/tmp/${slug(name)}.raw`;
    save(raw, Buffer.from(await run(renderTune(index)), 'base64'));
    const target = `${assets}/audio/music/${slug(name)}.ogg`;
    execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-f', 's16le', '-ar', `${RATE}`, '-ac', '2', '-i', raw,
      '-c:a', 'libvorbis', '-q:a', '4', '-metadata', `title=${name}`, target]);
    rmSync(raw);
  }
  saveJson(`${data}/music.json`, { tunes: names.map((name) => ({ name, file: `${slug(name)}.ogg` })) });
}

export async function exportSounds(run, data, assets) {
  await exportEffects(run, assets);
  await exportEngines(run, data, assets);
  exportLoops(assets);
  await exportMusic(run, data, assets);
}
