// Reference results from the original game, which the Godot unit tests compare against.
import { saveJson } from './files.mjs';

const round = 'const R=(v,d=5)=>+v.toFixed(d);';

const TRACKS = `JSON.stringify(Object.fromEntries(TRACKS.map(T=>{${round}TRK=T;PHYS_NOW='arcade';buildTrack(T);
  const sc=new Float32Array(N);for(let i=0;i<N;i++){let t=0;for(let j=-35;j<=35;j++)t+=TC[(i+j+N)%N];sc[i]=t/71}
  const LL=T.street?2.8:4.2;LINE_A=LINE=new Float32Array(N);for(let i=0;i<N;i++)LINE[i]=clamp(380*sc[i]-240*sc[(i+45)%N],-LL,LL);
  LINE_T=minCurvLine(LL);const vl={};for(const m of['arcade','simcade','sim']){PHYS_NOW=m;buildVL();vl[m]=VL.slice()}
  PITS=new Int8Array(N);for(let i=0;i<N;i++)PITS[i]=inRange(i,T.pit)?T.pit.side:0;
  const at=[];for(let i=0;i<N;i+=Math.floor(N/24))at.push(i);const pick=(a,d)=>at.map(i=>R(a[i],d));
  return[T.id,{count:N,length:R(TLEN,2),at,x:pick(TX.map(v=>v-MAP/2),2),y:pick(TY.map(v=>v-MAP/2),2),height:pick(TH,3),heading:pick(TA,4),
   curvature:pick(TC,6),bank:pick(TB,5),arcade_line:pick(LINE_A,3),tyre_line:pick(LINE_T,2),
   speed_arcade:pick(vl.arcade,2),speed_simcade:pick(vl.simcade,2),speed_sim:pick(vl.sim,2),
   segments:SEGS.filter(s=>s.name).slice(0,6).map(s=>[s.a,s.b,s.name])}]})))`;

// Twelve seconds of driving on level ground: launch, a bend, hard braking.
const DRIVE = `JSON.stringify((()=>{${round}const keep=Math.random;Math.random=()=>.999;const out=[];
  for(const name of['Fiero V8','Miata','Niro','3000GT','Nevera'])for(const mode of['arcade','simcade','sim']){
    const d=CAR_DEFS.find(e=>e.name===name);PHYS_NOW=mode;WX.wet=0;TRK=TRACKS[0];
    const c=mkCar({...d,model:d.name,player:true});physSetup(c,d,1);c.gm=c.latg/.88;c.surf=0;const rows=[];
    for(let k=0;k<1440;k++){const t=k/120,inp={up:t<7?1:t<9?.4:0,down:t>=9?.8:0,steer:t>7&&t<9?.25:0,an:true};
      c.steer+=clamp(inp.steer-c.steer,-14/120,14/120);gearbox(c,inp.up,1/120);
      if(mode==='arcade')stepArcade(c,inp,1/120,1,0,0,0);else stepTyres(c,inp,1/120,1,0,0);
      if(k%60===59)rows.push([R(c.v),R(c.w),R(c.r),R(c.h),c.gear,R(c.rpm,1),R(c.fuel,4)])}
    out.push({car:name,mode,rows})}Math.random=keep;return out})())`;

export async function exportReference(run, folder) {
  saveJson(`${folder}/tracks.json`, JSON.parse(await run(TRACKS)));
  saveJson(`${folder}/driving.json`, JSON.parse(await run(DRIVE)));
}
