// Cars: one JSON specification and one paint list per model, one MagicaVoxel file per body and wheel.
import { save, saveJson, toVox } from './files.mjs';

export const slug = (name) => name.toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/_$/, '');

// Shape object -> file name, taken from the first car that uses it.
const BODY_FILES = { fiero_v8: 'fiero' };

const READ_CARS = `JSON.stringify([...new Set(CAR_DEFS.map(d=>d.name))].map(name=>{
  const defs=CAR_DEFS.filter(d=>d.name===name),d=defs[0],m=d.m,s=PHYS_SPEC[name],g=GEARBOX[name],k=DASH.get(m);
  return{name,car_class:classOf(d),pace:paceOf(d),max_mph:d.vmax,skill:d.skill,
   paints:defs.map(p=>({name:p.cn,colour:p.col,line_bias:p.bias})),
   shape:{length:m.L,half_width:m.half,height:m.H,axles:m.axles,wheel_radius:m.wr,wheel_sides:m.tw,contact_radius:m.r,engine_at:ENGU.get(m)||0},
   physics:{curb_kg:s[0],power_hp:s[1],torque_lbft:s[2],top_mph:s[3],tank_litres:s[4],front_weight:s[5],
     driven_wheels:s[6],lateral_g:s[7],abs:!!s[8],launch_factor:s[9],drag_area:s[10],limited:!!s[11]},
   gearbox:{ratios:g.g,final_drive:g.fd,tyre_radius:g.rw,redline:g.red,power_peak_rpm:g.np,torque_peak_rpm:g.nt,
     shift_time:g.st,electric:!!g.ev,battery_kwh:g.kwh||24},
   engine:{sound:ENGCAR[name][0],idle_rpm:ENGCAR[name][1]},
   cockpit:{eye:k.eye,bonnet:k.hood,dash:k.dash,dash_top:k.top,pillar:k.pil,binnacle:k.bin,gauges:k.g,face:k.face,
     needle:k.ndl,spokes:k.wh,rim:k.rim,hub:k.hub,trim:k.trim||[70,70,74],thin_rim:!!k.thin,
     wide_tunnel:!!k.tunnel,round_vents:k.vents==='round',one_colour:!!k.mono,start_button:!!k.start}}}))`;

// Voxel size in metres: the original's detail level for cars seen close up.
const VOXEL = 0.0425;

const readBody = (name) => `(()=>{const m=CAR_DEFS.find(d=>d.name===${JSON.stringify(name)}).m,vs=${VOXEL},
  L=Math.ceil(m.L/vs),W=Math.ceil(2*m.half/vs),H=Math.ceil(m.H/vs),out=[];
  for(let i=0;i<L;i++)for(let j=0;j<W;j++)for(let k=0;k<H;k++){
    const u=(i+.5-L/2)*vs,s=(j+.5-W/2)*vs,a=Math.abs(s),z=(k+.5)*vs;
    if(m.axles.some(x=>Math.hypot(u-x,z-m.wr)<m.wr+.07&&a>m.tw[0]-.06))continue;
    const v=m.fn(u,s,a,z,i,k);if(v)out.push([i,j,k,MID[v]])}
  return JSON.stringify({size:[L,W,H],voxels:out})})()`;

// One wheel, lying in the x-z plane, its outer face towards +y.
const readWheel = (name) => `(()=>{const m=CAR_DEFS.find(d=>d.name===${JSON.stringify(name)}).m,vs=${VOXEL},
  R=Math.ceil(2*m.wr/vs),T=Math.max(2,Math.round((m.tw[1]-m.tw[0])/vs)),out=[];
  for(let i=0;i<R;i++)for(let j=0;j<T;j++)for(let k=0;k<R;k++){
    const u=(i+.5-R/2)*vs,z=(k+.5-R/2)*vs,r=Math.hypot(u,z);if(r>m.wr)continue;let v='tyre';
    if((T-j)*vs<=.085&&r<m.wr*.64)v=r<.05?'hub':((Math.atan2(z,u)/(2*Math.PI)*5)%1+1)%1<.32?'rim':'rimd';
    out.push([i,j,k,MID[v]])}
  return JSON.stringify({size:[R,T,R],voxels:out})})()`;

export async function exportCars(run, data, assets) {
  const cars = JSON.parse(await run(READ_CARS));
  const [names, colours] = JSON.parse(await run('JSON.stringify([MATS,PAL])'));
  const palette = names.slice(1).map((n) => colours[n] || { body: [200, 200, 200], trim: [144, 144, 144] }[n] || [110, 110, 110]);
  const done = new Set();
  for (const car of cars) {
    const id = slug(car.name);
    const body = BODY_FILES[id] || id;
    saveJson(`${data}/cars/${id}.json`, { id, model: body, ...car });
    if (done.has(body)) continue;
    done.add(body);
    for (const [suffix, code] of [['', readBody(car.name)], ['_wheel', readWheel(car.name)]]) {
      const shape = JSON.parse(await run(code));
      save(`${assets}/cars/${body}${suffix}.vox`, toVox(shape.size, shape.voxels, palette));
    }
  }
  saveJson(`${data}/car_materials.json`, { voxel_size: VOXEL, names: names.slice(1) });
}
