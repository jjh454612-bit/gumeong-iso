// 집마다 가구 배치(shop3d/home/homes.json)와 모델 모양으로 길 지도(tools/home_walk.json)를 만들고 검사한다: node tools/home_walk_map.js
// 검사: 가구끼리·가구와 벽 겹침, 모든 방에 동물이 들어갈 수 있는지(폭 1.6), 막힌 바닥
const fs=require('fs'),path=require('path');const dir=path.join(__dirname,'../shop3d/models/homes/');
const homes=JSON.parse(fs.readFileSync(path.join(__dirname,'../shop3d/home/homes.json')));const S=.2,cache={};
function shape(id){   // 높이 .3~2.4 에 걸리는 삼각형을 위에서 본 점들로
  if(cache[id])return cache[id];if(!fs.existsSync(dir+id+'.glb'))return null;
  const b=fs.readFileSync(dir+id+'.glb'),n=b.readUInt32LE(12),j=JSON.parse(b.slice(20,20+n)),bin=b.slice(28+n),out=new Set(),lo=[9,9],hi=[-9,-9];
  for(const m of j.meshes)for(const p of m.primitives){const a=j.accessors[p.attributes.POSITION],v=j.bufferViews[a.bufferView],o=(v.byteOffset||0)+(a.byteOffset||0),st=v.byteStride||12,ia=j.accessors[p.indices],iv=j.bufferViews[ia.bufferView],io=(iv.byteOffset||0)+(ia.byteOffset||0);
    const at=i=>[0,4,8].map(k=>bin.readFloatLE(o+i*st+k)),ix=i=>ia.componentType===5125?bin.readUInt32LE(io+i*4):bin.readUInt16LE(io+i*2);
    for(let i=0;i<ia.count;i+=3){const q=[at(ix(i)),at(ix(i+1)),at(ix(i+2))],h=q.map(p=>p[1]);if(Math.max(...h)<.3||Math.min(...h)>2.4)continue;
      const k=Math.max(1,Math.ceil(Math.max(...[0,1,2].map(e=>Math.hypot(q[e][0]-q[(e+1)%3][0],q[e][2]-q[(e+1)%3][2])))/.08));
      for(let s=0;s<=k;s++)for(let t=0;t<=k-s;t++){const x=q[0][0]+(q[1][0]-q[0][0])*s/k+(q[2][0]-q[0][0])*t/k,z=q[0][2]+(q[1][2]-q[0][2])*s/k+(q[2][2]-q[0][2])*t/k;out.add(Math.round(x*12)/12+','+Math.round(z*12)/12);lo[0]=Math.min(lo[0],x);lo[1]=Math.min(lo[1],z);hi[0]=Math.max(hi[0],x);hi[1]=Math.max(hi[1],z)}}}
  return cache[id]={pts:[...out].map(s=>s.split(',').map(Number)),lo,hi}}
const res=[],none=new Set();let bad=0;
for(const h of homes){
  const x0=-h.w/2,z0=-h.d/2,W=Math.round(h.w/S)+1,H=Math.round(h.d/S)+1,own=new Int16Array(W*H).fill(-1),hits={},boxes=[];
  const put=(x,z,k)=>{const i=Math.round((x-x0)/S),j=Math.round((z-z0)/S);if(i<0||j<0||i>=W||j>=H)return;const c=j*W+i;if(own[c]>=0&&own[c]!==k){const n=[own[c],k].sort((a,b)=>a-b).join('-');(hits[n]??=new Set()).add(c)}own[c]=k};
  const names=['벽'];
  for(const [a,b,c,d] of h.walls)for(let x=a;x<=c+.01;x+=.1)for(let y=b;y<=d+.01;y+=.1)for(const e of [-.15,0,.15])put(x-h.w/2+(b===d?0:e),-(y-h.d/2)+(b===d?e:0),0);
  if(h.pool)for(let x=h.pool[0];x<=h.pool[2];x+=.1)for(let y=h.pool[1];y<=h.pool[3];y+=.1)put(x-h.w/2,-(y-h.d/2),0);
  for(const [id,x,y,t,up] of h.items){const s=shape(id);if(!s){none.add(id);continue}names.push(id);const k=names.length-1;if(up||!s.pts.length)continue;
    const c=Math.cos(t*Math.PI/180),n=Math.sin(t*Math.PI/180),cx=x-h.w/2,cz=-(y-h.d/2);let out=0;
    for(const [px,pz] of s.pts){const wx=cx+px*c+pz*n,wz=cz-px*n+pz*c;boxes[k]=[Math.min(boxes[k]?.[0]??999,wx),Math.min(boxes[k]?.[1]??999,wz),Math.max(boxes[k]?.[2]??-999,wx),Math.max(boxes[k]?.[3]??-999,wz)];const r=Math.hypot(px,pz)||1,e=1-Math.min(.14,r)/r,qx=px*e,qz=pz*e;out=Math.max(out,Math.abs(wx)-h.w/2,Math.abs(wz)-h.d/2);put(cx+qx*c+qz*n,cz-qx*n+qz*c,k)}
    if(out>.12){bad++;console.log(h.name,'벽 밖으로',id,x,y,out.toFixed(2))}}
  for(const k in hits)if(hits[k].size>4){bad++;const [a,b]=k.split('-').map(Number);const c=[...hits[k]][0];console.log(h.name,'겹침',names[a],names[b],hits[k].size,'자리',(c%W*S).toFixed(1),(h.d-Math.floor(c/W)*S).toFixed(1))}
  // 거리 지도 (0.1 단위로 저장)
  const dist=new Uint8Array(W*H),R=13;
  for(let j=0;j<H;j++)for(let i=0;i<W;i++){let d=Math.min(i,j,W-1-i,H-1-j)*S;for(let v=-R;v<=R;v++)for(let u=-R;u<=R;u++){const a=i+u,b=j+v;if(a>=0&&b>=0&&a<W&&b<H&&own[b*W+a]>=0)d=Math.min(d,Math.hypot(u,v)*S)}dist[j*W+i]=Math.min(250,Math.round(d*10))}
  // 가장 큰 덩어리와 닿지 않는 바닥
  const seen=new Int32Array(W*H),groups=[];
  for(let c=0;c<W*H;c++)if(!seen[c]&&dist[c]>=8){const q=[c];seen[c]=groups.length+1;for(let p=0;p<q.length;p++)for(const o of [1,-1,W,-W]){const n=q[p]+o;if(n>=0&&n<W*H&&!seen[n]&&dist[n]>=8){seen[n]=groups.length+1;q.push(n)}}groups.push(q)}
  groups.sort((a,b)=>b.length-a.length);
  const free=groups[0].length*S*S;
  for(const g of groups.slice(1))if(g.length>8){const c=g[g.length>>1],gx=x0+c%W*S,gz=z0+Math.floor(c/W)*S;if(boxes.some(b=>b&&gx>b[0]&&gx<b[2]&&gz>b[1]&&gz<b[3]))continue;bad++;console.log(h.name,'못 가는 곳',(g.length*S*S).toFixed(1),'자리',(c%W*S).toFixed(1),(h.d-Math.floor(c/W)*S).toFixed(1))}
  const main=new Set(groups[0]);for(let c=0;c<W*H;c++)if(dist[c]>=8&&!main.has(c))dist[c]=0;
  console.log(h.name,h.w+'x'+h.d,'걸을 수 있는 넓이',free.toFixed(0),'('+(free/h.w/h.d*100).toFixed(0)+'%)');
  res.push({name:h.name,x0,z0,w:W,h:H,step:S,dist:Buffer.from(dist).toString('base64'),shops:[]})}
fs.writeFileSync(path.join(__dirname,'home_walk.json'),JSON.stringify({floors:res}));
if(none.size)console.log('아직 없는 가구',[...none].join(' '));console.log(bad?'고칠 곳 '+bad:'통과');
