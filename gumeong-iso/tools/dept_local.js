// 매장마다 막힌 자리(0.1칸)와 직원·계산 자리를 따로 뽑는다. node tools/dept_local.js → tools/dept_local.json → tools/dept_spots.gd
const fs=require('fs');
const src=fs.readFileSync('tools/dept_walk_map.js','utf8');
const load=new Function('fs','D',src.slice(src.indexOf('function load'),src.indexOf('// 층마다'))+';return load')(fs,'');
const C=21.6/7,S=.1,D='shop3d/models/shops/';
const sizes={bookstore:[13,9],kidscafe:[13,6],cinema:[13,18]},out={};
const props=['dept_fountain','dept_bench'];
const lux=new Set([...fs.readFileSync('tools/dept_show.gd','utf8').matchAll(/\["(\w+)","[^"]+","\w+","\w+",true\]/g)].map(m=>m[1]));
const ids=fs.readdirSync(D).filter(f=>f.endsWith('.glb')&&!f.startsWith('dept_')&&!f.startsWith('cinema_')).map(f=>f.slice(0,-4)).concat('cinema',props);
for(const id of ids){
 const[w,h]=sizes[id]||(props.includes(id)?[4,4]:[4,3]),W=Math.round(w*C/S)+1,H=Math.round(h*C/S)+1,bits=Buffer.alloc(Math.ceil(W*H/8));
 const mark=(x,z)=>{const i=Math.round((x+w*C/2)/S),j=Math.round((z+h*C/2)/S);if(i>=0&&i<W&&j>=0&&j<H){const n=j*W+i;bits[n>>3]|=1<<(n&7)}};
 let staff=null;
 for(const[file,ox,oz]of id==='cinema'?[['cinema_lobby',0,0],['cinema_rooms',-10.8,-13.8]]:[[id,0,0]]){
  const g=load(D+file+'.glb');if(g.staff)staff=g.staff;
  for(const[p,q,r]of g.tris){if(Math.max(p[1],q[1],r[1])<.2||Math.min(p[1],q[1],r[1])>1.8)continue;const e=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1],a[2]-b[2]),n=Math.ceil(Math.max(e(p,q),e(q,r),e(r,p))/.09);
   for(let i=0;i<=n;i++)for(let k=0;k<=n-i;k++){const c=[0,1,2].map(d=>p[d]+(q[d]-p[d])*i/n+(r[d]-p[d])*k/n);if(c[1]>=.2&&c[1]<=1.8)mark(c[0]+ox,c[2]+oz)}}}
 const o={w:W,h:H,lux:lux.has(id)};
 if(staff&&!props.includes(id)){const st=[staff[0][3],staff[2][3]],d=[staff[0][0],staff[2][0]];for(let a=0;a<40;a++)for(const r of[.3,.7])mark(st[0]+r*Math.cos(a/40*6.283),st[1]+r*Math.sin(a/40*6.283));Object.assign(o,{staff:st,dir:d})}
 o.bits=bits.toString('base64');out[id]=o}
fs.writeFileSync('tools/dept_local.json',JSON.stringify(out));
console.log(ids.length,'직원 없음',ids.filter(i=>!out[i].staff).join(' '),'최고급',lux.size,fs.statSync('tools/dept_local.json').size);
