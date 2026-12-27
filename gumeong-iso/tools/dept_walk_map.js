const fs=require('fs');const D='shop3d/models/';
function load(p){const b=fs.readFileSync(p),n=b.readUInt32LE(12),j=JSON.parse(b.slice(20,20+n)),o=20+n+8;
 const acc=i=>{const a=j.accessors[i],v=j.bufferViews[a.bufferView],T={5126:Float32Array,5125:Uint32Array,5123:Uint16Array,5121:Uint8Array}[a.componentType],c={SCALAR:1,VEC3:3}[a.type],st=o+(v.byteOffset||0)+(a.byteOffset||0),sz=T.BYTES_PER_ELEMENT;
  if(v.byteStride&&v.byteStride!==sz*c){const r=new T(a.count*c);for(let k=0;k<a.count;k++)new Uint8Array(r.buffer).set(b.subarray(st+k*v.byteStride,st+k*v.byteStride+sz*c),k*sz*c);return r}
  return new T(new Uint8Array(b.subarray(st,st+a.count*c*sz)).buffer)};
 const M=(q=[0,0,0,1],t=[0,0,0],s=[1,1,1])=>{const[x,y,z,w]=q;return[[(1-2*(y*y+z*z))*s[0],2*(x*y-z*w)*s[1],2*(x*z+y*w)*s[2],t[0]],[2*(x*y+z*w)*s[0],(1-2*(x*x+z*z))*s[1],2*(y*z-x*w)*s[2],t[1]],[2*(x*z-y*w)*s[0],2*(y*z+x*w)*s[1],(1-2*(x*x+y*y))*s[2],t[2]]]};
 const mul=(A,B)=>A.map(r=>[0,1,2,3].map(c=>r[0]*B[0][c]+r[1]*B[1][c]+r[2]*B[2][c]+(c==3?r[3]:0)));
 const tris=[];let staff=null;const go=(i,P)=>{const n=j.nodes[i];const m=mul(P,n.matrix?[0,1,2].map(r=>[0,1,2,3].map(c=>n.matrix[c*4+r])):M(n.rotation,n.translation,n.scale));if(n.name==='Staff')staff=m;
  if(n.mesh!=null)for(const p of j.meshes[n.mesh].primitives){const v=acc(p.attributes.POSITION),x=p.indices!=null?acc(p.indices):Array.from({length:v.length/3},(_,k)=>k);const w=[];for(let k=0;k<v.length;k+=3)w.push(m.map(r=>r[0]*v[k]+r[1]*v[k+1]+r[2]*v[k+2]+r[3]));for(let k=0;k<x.length;k+=3)tris.push([w[x[k]],w[x[k+1]],w[x[k+2]]])}
  for(const c of n.children||[])go(c,m)};for(const r of j.scenes[j.scene||0].nodes)go(r,[[1,0,0,0],[0,1,0,0],[0,0,1,0]]);return{tris,staff}}
// 층마다 길 지도: 칸(0.2)마다 가장 가까운 물건까지 거리(0.1 단위). node tools/dept_walk_map.js → tools/dept_walk.json
const C=21.6/7,S=.2,W=Math.round(13*C/S)+1,H=Math.round(18*C/S)+1,X0=-6.5*C,Z0=-9*C;
const src=fs.readFileSync('tools/dept_show.gd','utf8');
const a0=src.indexOf('const FLOORS :='),block=src.slice(a0,src.indexOf('\n]',a0)),every=[...block.matchAll(/\["(\w+)","([^"]+)","\w+","\w+",(true|false)\]/g)],floors=[];
for(let F=0;F<5;F++){const list=every.slice(F*10,F*10+10);
const occ=new Uint8Array(W*H),mark=(x,z)=>{const i=Math.round((x-X0)/S),j=Math.round((z-Z0)/S);if(i>=0&&i<W&&j>=0&&j<H)occ[j*W+i]=1};
const add=(tris,f)=>{for(const[p,q,r]of tris){if(Math.max(p[1],q[1],r[1])<.2||Math.min(p[1],q[1],r[1])>1.8)continue;const e=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1],a[2]-b[2]),n=Math.ceil(Math.max(e(p,q),e(q,r),e(r,p))/.12);
 for(let i=0;i<=n;i++)for(let k=0;k<=n-i;k++){const c=[0,1,2].map(d=>p[d]+(q[d]-p[d])*i/n+(r[d]-p[d])*k/n);if(c[1]>=.2&&c[1]<=1.8)mark(...f(c[0],c[2]))}}};
const ROWS=[1.5,4.5,7.5,13.5,16.5],shops=[];
list.forEach((m,n)=>{const side=n<5?1:-1,z=(ROWS[n%5]-9)*C,x=-5*C*side,{tris,staff}=load(D+'shops/'+m[1]+'.glb');add(tris,(a,b)=>[x+a*side,z+b]);
 const st=[x+staff[0][3]*side,z+staff[2][3]],d=[staff[0][0]*side,staff[2][0]];for(let a=0;a<40;a++)for(const r of[.3,.7])mark(st[0]+r*Math.cos(a/40*6.283),st[1]+r*Math.sin(a/40*6.283));
 shops.push({name:m[2],lux:m[3]==='true',side,x0:side>0?-6.5*C:2.5*C,x1:side>0?-2.5*C:6.5*C,z0:z-1.5*C,z1:z+1.5*C,staff:st,pay:[st[0]+d[0]*3.2,st[1]+d[1]*3.2],look:[-d[0],-d[1]]})});
const prop=(id,x,z,deg)=>{const t=deg*Math.PI/180;add(load(D+'shops/'+id+'.glb').tris,(a,b)=>[x+a*Math.cos(t)+b*Math.sin(t),z-a*Math.sin(t)+b*Math.cos(t)])};
prop('dept_fountain',0,-4.5*C,0);prop('dept_bench',0,-7.4*C,180);prop('dept_bench',0,-1.6*C,0);prop('dept_bench',-1.1*C,6*C,90);prop('dept_bench',1.1*C,6*C,-90);
for(const row of[3,6,9,12,15])for(const s of[0,1]){const nx={3:1,6:2,12:3,15:4}[row];if(nx&&shops[s*5+nx].lux)continue;for(let k=-6;k<=6;k+=.1)mark((s?4.5:-4.5)*C+k,(row-9)*C)}
for(let i=0;i<W;i++)occ[i]=occ[(H-1)*W+i]=1;for(let j=0;j<H;j++)occ[j*W]=occ[j*W+W-1]=1;
const dist=Buffer.alloc(W*H,99),R=20;for(let j=0;j<H;j++)for(let i=0;i<W;i++){let b=1e9;for(let v=-R;v<=R;v++)for(let u=-R;u<=R;u++){const a=i+u,c=j+v;if(a>=0&&a<W&&c>=0&&c<H&&occ[c*W+a])b=Math.min(b,u*u+v*v)}dist[j*W+i]=Math.min(99,Math.round(Math.sqrt(b)*S*10))}
floors.push({w:W,h:H,step:S,x0:X0,z0:Z0,shops,dist:dist.toString('base64')})}
fs.writeFileSync('tools/dept_walk.json',JSON.stringify({floors}));
console.log(W,H,every.length,floors.length);
