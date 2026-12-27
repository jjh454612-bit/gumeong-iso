'use strict';
// node sfx_1226/make_sfx.js — synthesis needs only Node. Old WAVs are read for comparison only.
const fs=require('node:fs'), path=require('node:path'), S=44100, T=2*Math.PI;
const file=n=>path.join(__dirname,n), db=x=>20*Math.log10(x);
function measure(name) {
 const b=fs.readFileSync(name), sr=b.readUInt32LE(24), ch=b.readUInt16LE(22);
 const count=(b.length-44)/(2*ch), N=sr===S?4096:2048;
 const re=new Float64Array(N), im=re.slice(), w=re.map((_,i)=>Math.sin(Math.PI*i/N));
 let peak=0,sum=0,p=0,h=0,f=0,mid=0,seams=[];
 for(let c=0;c<ch;c++){
  const get=i=>b.readInt16LE(44+2*(i*ch+c));
  seams.push(Math.abs(get(0)-get(count-1)));
  for(let i=0;i<count;i++){
   let x=get(i)/32768; peak=Math.max(peak,Math.abs(x));sum+=x*x;
  }
  // Half-overlap sine windows, power complementary even at file edges.
  for(let a=-N/2;a<count;a+=N/2){
   im.fill(0);
   for(let i=0,j=0;i<N;i++){
    re[j]=i+a<0||i+a>=count?0:get(i+a)*w[i];
    let k=N>>1;while(k&&(j&k)){j^=k;k>>=1} j^=k;
   }
   for(let m=1;m<N;m*=2){
    let co=Math.cos(Math.PI/m),si=Math.sin(Math.PI/m);
    for(let i=0;i<N;i+=2*m){
     let u=1,v=0;
     for(let j=i;j<i+m;j++){
      let k=j+m,x=u*re[k]-v*im[k],y=v*re[k]+u*im[k];
      re[k]=re[j]-x;im[k]=im[j]-y;re[j]+=x;im[j]+=y;
      [u,v]=[u*co-v*si,v*co+u*si];
     }
    }
   }
   for(let i=0;i<=N/2;i++){
    let hz=i*sr/N,e=(re[i]**2+im[i]**2)*(i===0||i===N/2?.5:1);
    p+=e;f+=hz*e;if(hz>3000)h+=e;if(hz>=300&&hz<=900)mid+=e;
   }
  }
 }
 return [count/sr,db(peak).toFixed(2),db(Math.sqrt(sum/(count*ch))).toFixed(2),Math.round(f/p),(100*h/p).toPrecision(3),(100*mid/p).toFixed(1),seams.join('/')];
}
const old=n=>file('../audio/'+n+'.wav');

let seed=1226;
const random=()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296);
const noise=()=>random()*2-1, sin=x=>Math.sin(T*x), exp=Math.exp;
const smooth=x=>x<=0?0:x>=1?1:x*x*(3-2*x);
const buf=d=>new Float64Array(Math.round(d*S)), hz=n=>440*2**((n-69)/12);
function filter(fc,q=.707,band=false){
 const a=Math.sin(T*fc/S)/(2*q), r=1/(1+a), c=Math.cos(T*fc/S);
 const k=band?a*r:(1-c)*r/2, b=2*c*r,d=(1-a)*r;
 let x1=0,x2=0,y1=0,y2=0;
 return x=>{
  let y=k*(band?x-x2:x+2*x1+x2)+b*y1-d*y2;
  x2=x1;x1=x;y2=y1;y1=y;return y;
 };
}
function event(b,start,len,fn){
 const a=Math.round(start*S);
 for(let i=0;i<len*S&&i+a<b.length;i++)b[i+a]+=fn(i/S);
}
function ring(b,t,f,g,tau,modes,attack=.006,bend=0){
 for(const [ratio,vol,life] of modes){
  const decay=tau*life;
  event(b,t,decay*8,x=>g*vol*smooth(x/attack)*exp(-x/decay)*
    sin(f*ratio*(x+bend*.027*(1-exp(-x/.027)))));
 }
}
function rustle(b,t,fc,g,tau,attack=.005,q=1){
 const bp=filter(fc,q,true);
 event(b,t,8*tau,x=>g*bp(noise())*smooth(x/attack)*exp(-x/tau));
}
const wood=[[1,1,1],[1.61,.51,.72],[2.73,.28,.48],[3.86,.13,.35]];
const metal=[[1,1,1],[1.007,.37,.83],[1.52,.29,.58],[2.33,.22,.4],[3.1,.13,.26]];
const bar=[[1,1,1],[2.004,.22,.54],[3.98,.26,.32],[5.5,.07,.18]];
function mar(b,t,n,g=1,tau=.139){
 ring(b,t,hz(n),g,tau,bar,.007,.009);
 ring(b,t,hz(n)/2,.22*g,.036,wood);
 rustle(b,t,680,.65*g,.016);
}
function strum(b,t,notes,g){
 notes.forEach((n,i)=>{
  let a=t+.019*i;
  ring(b,a,hz(n)*(1+.002*noise()),g,.24,[[1,1,1],[2,.56,.65],[3.004,.3,.5],[4.01,.19,.43],[5,.12,.31]],.005,.016);
  rustle(b,a,1050,g,.028);
 });
}
const rows=['name,version,seconds,peak_dBFS,rms_dBFS,power_centroid_Hz,above_3000_percent,band_300_900_percent,seam_LSB'];
function save(name,b,target=-24,cut=2100){
 const loop=name==='rain', channels=loop?b:[b],nc=channels.length,N=channels[0].length;
 let sum=0,peak=0;
 for(const x of channels){
  let dry=x.slice(),lp=filter(cut*2.1,.6);   // 한 번만 부드럽게 깎는다 (두 번 깎으니 답답했다)
  function sample(i){
   let v=dry[i];
   for(const [delay,g] of [[521,.092],[863,-.061],[1333,.049],[2011,.038],[3029,-.021]]){
    if(i>=delay||loop)v+=g*dry[(i-delay+N)%N];
   }
   return lp(v);
  }
  if(loop)for(let i=N-4096;i<N;i++)sample(i);
  for(let i=0;i<N;i++){
   x[i]=sample(i)*(loop?1:smooth(i/(.003*S))*smooth((N-1-i)/Math.min(N*.21,S*(name==='up_charge'?.009:name.endsWith('_pass')?.012:.058))));
  }
  if(name.endsWith('_pass')){
   // Match distance curve in 100 ms windows after filtering and reflections.
   const step=S/10;
   for(let iter=0;iter<6;iter++){
    const gain=[];
    for(let j=0;j<=50;j++){
     let e=0,a=Math.max(0,(j-.5)*step),z=Math.min(N,(j+.5)*step);
     for(let k=a;k<z;k++)e+=x[k]*x[k];
     const r=(j-25)/25;
     const target=(1-r*r*.92)/Math.sqrt(1+13*r*r);
     gain.push(target/Math.sqrt(e/(z-a)+1e-12));
    }
    for(let i=0;i<N;i++){
     let j=Math.floor(i/step);
     x[i]*=gain[j]+(gain[j+1]-gain[j])*smooth(i/step-j);
    }
   }
  }
  for(let i=0;i<N;i++){
   sum+=x[i]*x[i];peak=Math.max(peak,Math.abs(x[i]));
  }
 }
 const gain=Math.min(.695/peak,10**(target/20)*Math.sqrt(N*nc/sum));
 if(loop){
  // Rotate both channels together, never fade the ambience to silence.
  let best=Infinity,at=0;
  for(let i=1;i<N;i++){
   const score=Math.max(...channels.map(x=>Math.abs(x[i]-x[i-1])+.023*Math.abs(x[i])));
   if(score<best){best=score;at=i}
  }
  for(const x of channels){const y=x.slice();x.set(y.subarray(at));x.set(y.subarray(0,at),N-at)}
 }
 const out=Buffer.alloc(44+2*N*nc);
 out.write('RIFF');out.writeUInt32LE(out.length-8,4);out.write('WAVEfmt ',8);
 out.writeUInt32LE(16,16);out.writeUInt16LE(1,20);out.writeUInt16LE(nc,22);
 out.writeUInt32LE(S,24);out.writeUInt32LE(S*2*nc,28);out.writeUInt16LE(nc*2,32);
 out.writeUInt16LE(16,34);out.write('data',36);out.writeUInt32LE(out.length-44,40);
 channels.forEach((x,c)=>x.forEach((v,i)=>out.writeInt16LE(Math.round(v*gain*32767),44+2*(i*nc+c))));
 const dst=file(name+'.wav');fs.writeFileSync(dst,out);
 if(fs.existsSync(old(name)))rows.push([name,'old',...measure(old(name))].join(','));
 rows.push([name,'new',...measure(dst)].join(','));
}
{
 let b=buf(.068);
 ring(b,0,418,1,.018,wood,.004,.29);rustle(b,0,790,1.6,.011);
 ring(b,.018,305,.34,.012,wood);
 save('click',b,-27,1450);
 b=buf(.5);
 rustle(b,0,560,1.4,.073,.009);
 [0,.029,.055,.077,.096,.112,.149].forEach((t,i)=>{
  ring(b,t,260+random()*230,i===6?.91:.55,.019,wood,.004,.13);
  rustle(b,t,1030,1.4,.015);
 });
 ring(b,.171,1175,.6,.105,metal,.012);
 ring(b,.166,349,.25,.064,wood);
 save('register',b,-25.5,1750);
 b=buf(.3);
 for(const [t,f] of [[0,1240],[.104,1480]]){
  ring(b,t,f,.78,.058,metal,.005);
  ring(b,t,f*.48,.68,.03,wood,.005,.09);
  ring(b,t+.043,f*1.02,.24,.026,metal);
 }
 save('coin',b,-24.5);
 b=buf(.8);
 for(const [t,g] of [[0,1],[.164,.56],[.366,.22]]){
  ring(b,t,1318+noise()*4,g,.17,metal,.01);
  ring(b,t,880,.45*g,.126,metal,.009);
 }
 save('bell',b,-25.5,1600);
 b=buf(.25);
 ring(b,0,119,1,.047,[[1,1,1],[1.56,.58,.9],[2.89,.49,.67],[4.23,.28,.4]],.007,.36);
 rustle(b,0,410,1.25,.05);rustle(b,.039,770,.81,.055);
 ring(b,.06,163,.32,.03,wood);
 save('box',b,-24,1250);
 b=buf(.12);
 ring(b,0,566,1,.036,[[1,1,1],[2,.33,.63],[3,.15,.37]],.006,-.65);
 ring(b,0,264,.42,.028,wood,.005,-.37);
 save('pop',b,-27,1600);
 for(const low of [false,true]){
  b=buf(.6);
  [65,72,77].forEach((n,i)=>ring(b,i*(low?.064:.087),hz(n+12-(low?2:0)),[.82,.71,1][i],low?.082:.125,
   [[1,1,1],[2.01,.34,.48],[2.74,.15,.3],[1.004,.32,.81]],.009));
  save(low?'platform':'gem',b,-24,1550);
 }
 b=buf(.9);[65,69,72].forEach((n,i)=>mar(b,.147*i,n,1,.16));
 save('unlock',b);
}
for(const big of [false,true]){
 const b=buf(big?2.2:1.6);
 const tune=big?[[0,60],[.125,65],[.25,69],[.5,72],[.69,74],[.77,72],[1,67],[1.125,70],[1.37,69],[1.5,77]]:
 [[0,69],[.18,72],[.45,74],[.54,72],[.81,67],[.98,69]];
 for(const [t,n] of tune)mar(b,t,n,.84,t===tune.at(-1)[0]?.22:.128);
 strum(b,0,[65,60,69,72],.29);
 strum(b,big?.5:.45,[67,62,65,70],.24);
 if(big)strum(b,1,[67,60,64,70],.28);
 strum(b,big?1.5:.98,[65,60,69,72],.34);
 save(big?'up_max':'jingle',b,-24,2150);
}


{
 let b=buf(1.15);
 [53,60,57,65,62,69,65,72,69,74,72,77,76,79,81].forEach((n,i)=>{
  let u=i/14,t=1.109*(1.61*u-.61*u*u);
  ring(b,t,hz(n+7),(.44+u*.41)*(1+.19*sin(3*u)),.092,metal,.009);
  mar(b,t,n-12,.32,.083);
 });
 save('up_charge',b,-24,1900);
 b=buf(1);
 ring(b,0,101,1.65,.084,wood,.006,.94);
 rustle(b,0,588,3.5,.055,.009);
 [53,65,69,72,77].forEach((n,i)=>mar(b,.054+i*.023,n,.7,.205));
 save('up_hit',b,-21.5);
 b=buf(.8);
 ring(b,0,784,.87,.093,metal,.006,-.22);
 [0,.222,.385,.495,.57,.625,.668,.704].forEach((t,i)=>{
  ring(b,t,485-31*i,1.1-.124*i,.046-.004*i,wood,.005,.24);
  rustle(b,t,680,.83-.09*i,.022);
 });
 save('up_fail',b,-24);
}
// Four-stroke firing order. Individual cylinder pressure varies, plus
// intake rumble, exhaust resonances, tire noise and a short shift cut.
function vehicle(kind,action){
 const pass=action==='pass',arr=action==='in',sport=kind==='sport',car=kind==='car';
 const d=pass?5:sport?3:arr?4.5:3.1,b=buf(d);
 const tire=filter(car?680:460,.86,true), road=filter(263,.8,true);
 const pipe=filter(sport?395:338,1.65,true), rasp=filter(610,1.32,true),wind=filter(118);
 const order=sport?[1,.61,1.12,.87,.69,1,.78,1.16]:car?[1,.91,.98,.92]:[1,.82,.94,1.1,.81,.93];
 let ph=0,cycle=0,jitter=0,load=1;
 for(let i=0;i<b.length;i++){
  const t=i/S,u=i/(b.length-1),x=2*u-1;
  const speed=pass?1:arr?1-smooth((u-.19)/.61):smooth(u/.76);
  const near=pass?1:arr?.06+.94*smooth(u/.7):1-.98*smooth((u-.19)/.81);
  const shift=smooth((u-.41)/.07);
  let firing=pass?(sport?155:car?78:66)*(1-.065*Math.tanh(9*x)+.019*sin(.52*t)):
   arr?(sport?53+90*speed+49*exp(-(((u-.6)/.085)**2)):35+46*speed):
   sport?54+142*smooth(u/.43)-72*shift+98*smooth((u-.48)/.48):34+48*smooth(u/.43)-24*shift+32*smooth((u-.48)/.48);
  ph+=firing*(1+.006*sin(7*t)+jitter)/S;
  if(ph>=1){ph--;cycle=(cycle+1)%order.length;jitter=.017*noise();load=order[cycle]*(1+.095*noise())}
  const z=(cycle+ph)/order.length;
  const pulse=load*(exp(-((ph-.21)**2)/.012)-.193);
  let motor=.52*sin(ph)+.27*sin(ph*2+.06)+.17*sin(z*2)+.16*sin(3*ph)+
   pulse*.42+pipe(pulse+noise()*.053)*(sport?1.14:1.34)+rasp(pulse+noise()*.077)*.49;
  if(!car){
   // Short cylinder bursts exciting the manifold around 390 and 570 Hz.
   const age=ph/firing;
   motor+=load*(sport?.88:1.18)*smooth(age/.0008)*exp(-age/.0042)*
     (sin(384*age)+.47*sin(568*age))*smooth((1-ph)/.16);
  }
  motor*=1+.13*sin(z)+.085*sin(3*z);
  const surface=tire(noise())*(car?3.9:.51)+road(noise())*(car?4:1.22)+wind(noise())*2.2;
  const throttle=pass?1:arr?.68+.32*speed: (.56+.6*smooth(u/.17))*(1-.45*exp(-(((u-.45)/.039)**2)));
  b[i]=near*(motor*throttle*(car?.32:1)+surface*speed)*(pass?1:smooth(t/.021)*smooth((d-t)/.23));
 }
 if(arr){
  if(sport)for(const [t,g] of [[2.13,1.04],[2.29,.8]]){
   ring(b,t,94,g,.058,[[1,1,1],[2,.74,.63],[4,.52,.69],[6,.35,.44]],.006,.58);
   rustle(b,t,395,4*g,.049,.006);
  }else{
   rustle(b,3.39,765,1.42,.19,.077);
   ring(b,3.68,136,.54,.082,wood,.013,.19);
  }
 }
 // 휴대폰에서 안 들리는 아주 낮은 소리를 덜어 배기음이 들리게
 if(!car){const sub=filter(190),low=filter(120);for(let i=0;i<b.length;i++){const v=b[i];b[i]=v-.72*sub(v)-.12*low(v)}}
 save(kind+'_'+action,b,pass?-26:-24,car?1800:sport?1060:927);
}
for(const kind of ['sport','truck'])for(const action of ['in','out'])vehicle(kind,action);
for(const kind of ['car','heavy','sport'])vehicle(kind,'pass');

// Scatter damped impacts over a circular buffer. Shared roof, independent eaves.
{
 const L=buf(12),R=buf(12),N=L.length;
 for(let j=0;j<15100;j++){
  const drip=j<84,roof=j<2680;
  const start=Math.floor(random()*N),pan=noise()*.92;
  const f=drip?430+random()*650:roof?184+random()*478:540+random()*1380;
  const tau=drip?.031+random()*.036:roof?.015+random()*.032:.008+.015*random();
  const g=(drip?.39:roof?.135:.079)*(.28+random()**2)*(1+.13*sin(3*start/N)+.1*sin(7*start/N));
  const lp=filter(f,roof?1.7:.89,true),delay=Math.round(18*pan);
  for(let i=0;i<tau*7*S;i++){
   let t=i/S,k=(start+i)%N;
   const v=g*smooth(t/.0045)*exp(-t/tau)*(lp(noise())*4+
    (drip?.84*sin(f*(t+.002*exp(-t/.009)))+.3*sin(1.57*f*t):0));
   L[k]+=v*Math.sqrt(1-pan);R[(k+N+delay)%N]+=v*Math.sqrt(1+pan);
  }
 }
 save('rain',[L,R],-30,2220);
}
fs.writeFileSync(file('measurements.csv'),rows.join('\n')+'\n');
console.log(rows.join('\n'));



