// 넓힌 매장(깊이 4칸)에서 물건 덩어리를 어디로 옮길지 찾는다.
// 먼저 blender -b -P tools/build_shop_X.py -- trace, 그다음 node tools/shop_spread.js X [X2 ...] → tools/shop_wide_auto/X.json {물건 번호: [앞으로, 뒤로]}
const fs=require('fs');const W=21.6/7,S=.2,X0=-4.6,Y0=-4.6,NX=62,NY=47;
const all={};
let seed=5;const rnd=()=>{seed=(seed*1103515245+12345)&0x7fffffff;return seed/0x7fffffff};
const key=(x,y)=>Math.round((x-X0)/.1)+Math.round((y-Y0)/.1)*1000;
for(const id of process.argv.slice(2)){
 const{staff,faces}=JSON.parse(fs.readFileSync('.godot/trace_'+id+'.json'));const items={};
 for(const f of faces){const n=f[0],it=items[n]??={n,solid:new Set(),any:new Set(),lo:[9,9],hi:[-9,-9]};const v=[];for(let i=1;i<f.length;i+=3)v.push(f.slice(i,i+3));
  for(const p of v)for(const d of[0,1]){it.lo[d]=Math.min(it.lo[d],p[d]);it.hi[d]=Math.max(it.hi[d],p[d])}
  for(let t=2;t<v.length;t++){const[a,b,c]=[v[0],v[t-1],v[t]],e=(p,q)=>Math.hypot(p[0]-q[0],p[1]-q[1],p[2]-q[2]),k=Math.max(1,Math.ceil(Math.max(e(a,b),e(b,c),e(c,a))/.09));
   for(let i=0;i<=k;i++)for(let j=0;j<=k-i;j++){const p=[0,1,2].map(d=>a[d]+(b[d]-a[d])*i/k+(c[d]-a[d])*j/k);it.any.add(key(p[0],p[1]));if(p[2]>.2&&p[2]<1.8)it.solid.add(key(p[0],p[1]))}}}
 // 닿아 있는 것끼리 한 덩어리
 const L=Object.values(items),up=L.map((_,i)=>i),find=i=>up[i]===i?i:up[i]=find(up[i]);
 for(let i=0;i<L.length;i++)for(let j=0;j<i;j++){const a=L[i],b=L[j];if(a.lo[0]>b.hi[0]+.1||b.lo[0]>a.hi[0]+.1||a.lo[1]>b.hi[1]+.1||b.lo[1]>a.hi[1]+.1)continue;const[s,t]=a.any.size<b.any.size?[a,b]:[b,a];for(const c of s.any)if(t.any.has(c)){up[find(i)]=find(j);break}}
 const G={};L.forEach((it,i)=>{const g=G[find(i)]??={ids:[],solid:new Set(),any:new Set(),lo:[9,9],hi:[-9,-9]};g.ids.push(it.n);for(const c of it.solid)g.solid.add(c);for(const c of it.any)g.any.add(c);for(const d of[0,1]){g.lo[d]=Math.min(g.lo[d],it.lo[d]);g.hi[d]=Math.max(g.hi[d],it.hi[d])}});
 const C=Object.values(G);const front=[staff[0]+staff[2]*1.36,staff[1]+staff[3]*1.36];
 const un=c=>[X0+(c%1000)*.1,Y0+Math.floor(c/1000)*.1];
 for(const g of C){g.pts=[...g.solid].map(un);g.all=[...new Set([...g.any].map(c=>{const[x,y]=un(c);return Math.round(x/S)*S+','+Math.round(y/S)*S}))].map(t=>t.split(',').map(Number));
  g.counter=g.pts.some(p=>Math.hypot(p[0]-front[0],p[1]-front[1])<.5);const cx=(g.lo[0]+g.hi[0])/2;g.want=W*Math.max(0,Math.min(1,(cx+1.6)/5));if(g.counter)g.want=cx>-1.2?W/2:0;g.back=g.hi[1]>3.95;g.d=[Math.min(g.want,4.45+W-g.hi[0]),0]}
 let shift=0;const cg=C.find(g=>g.counter);
 const own=new Int16Array(NX*NY),dist=new Float32Array(NX*NY);
 const score=(full)=>{own.fill(-1);let e=0;const occ=new Uint8Array(NX*NY);
  C.forEach((g,n)=>{const[dx,dy]=g.d;e+=((dx-g.want)**2*.6+dy*dy*1.2)*(g.counter?8:1);
   e+=60*(Math.max(0,g.hi[0]+dx-4.5-W)+Math.max(0,-4.5-g.lo[0]-dx)+Math.max(0,g.hi[1]+dy-4.5)+Math.max(0,-4.5-g.lo[1]-dy));
   let hit=0;for(const[x,y]of g.all){const i=Math.round((x+dx-X0)/S),j=Math.round((y+dy-Y0)/S);if(i<0||j<0||i>=NX||j>=NY)continue;const o=own[j*NX+i];if(o>=0&&o!==n)hit++;own[j*NX+i]=n}e+=hit*4;
   for(const[x,y]of g.pts){const i=Math.round((x+dx-X0)/S),j=Math.round((y+dy-Y0)/S);if(i>=0&&j>=0&&i<NX&&j<NY)occ[j*NX+i]=1}});
  // 물건 사이가 어중간하게 붙지 않게
  dist.fill(99);for(let j=0;j<NY;j++)for(let i=0;i<NX;i++){const k=j*NX+i;if(occ[k]||j===0||j===NY-1||i===0)dist[k]=0;else{if(i)dist[k]=Math.min(dist[k],dist[k-1]+1);if(j){dist[k]=Math.min(dist[k],dist[k-NX]+1);if(i)dist[k]=Math.min(dist[k],dist[k-NX-1]+1.41);if(i<NX-1)dist[k]=Math.min(dist[k],dist[k-NX+1]+1.41)}}}
  for(let j=NY-1;j>=0;j--)for(let i=NX-1;i>=0;i--){const k=j*NX+i;if(i<NX-1)dist[k]=Math.min(dist[k],dist[k+1]+1);if(j<NY-1){dist[k]=Math.min(dist[k],dist[k+NX]+1);if(i)dist[k]=Math.min(dist[k],dist[k+NX-1]+1.41);if(i<NX-1)dist[k]=Math.min(dist[k],dist[k+NX+1]+1.41)}}
  const pay=[staff[0]+cg.d[0]+staff[2]*3.15,staff[1]+cg.d[1]+staff[3]*3.15];const out={};
  for(const[r,w]of[[4.7,1],[3.6,1.5]]){const seen=new Uint8Array(NX*NY),st=[];for(let j=0;j<NY;j++){const k=j*NX+NX-1;if(dist[k]>=r){st.push(k);seen[k]=1}}let near=9,area=0;
   while(st.length){const k=st.pop(),i=k%NX,j=(k/NX)|0;area++;near=Math.min(near,Math.hypot(X0+i*S-pay[0],Y0+j*S-pay[1]));for(const[u,v]of[[1,0],[-1,0],[0,1],[0,-1]]){const a=i+u,b=j+v,q=b*NX+a;if(a>=0&&b>=0&&a<NX&&b<NY&&!seen[q]&&dist[q]>=r){seen[q]=1;st.push(q)}}}
   e+=w*30*Math.max(0,near-.35)-w*area*S*S*.35;out[r]=[near,area*S*S];
   if(r===4.7)C.forEach((g,n)=>{if(g.pts.length<12)return;let ok=false;for(const[x,y]of g.pts){const i=Math.round((x+g.d[0]-X0)/S),j=Math.round((y+g.d[1]-Y0)/S);for(const[u,v]of[[7,0],[-7,0],[0,7],[0,-7],[6,0],[-6,0],[0,6],[0,-6],[4,4],[-4,4],[4,-4],[-4,-4]]){const a=i+u,b=j+v;if(a>=0&&b>=0&&a<NX&&b<NY&&seen[b*NX+a]){ok=true;break}}if(ok)break}if(!ok)e+=5})}
  return full?out:e};
 let best=Infinity,keep=null;const start=C.map(g=>[...g.d]);
 for(let run=0;run<3;run++){C.forEach((g,i)=>g.d=[...start[i]]);let cur=score(),heat=6;
  for(let t=0;t<1500;t++){heat*=.9965;const g=C[(rnd()*C.length)|0],old=[...g.d],big=t<700?1.2:.4;g.d[0]=Math.round((g.d[0]+(rnd()-.5)*2*big)*10)/10;if(!g.back)g.d[1]=Math.max(-1.2,Math.min(1.2,Math.round((g.d[1]+(rnd()-.5)*big)*10)/10));
   const e=score();if(e<cur||rnd()<Math.exp((cur-e)/heat))cur=e;else g.d=old;if(cur<best){best=cur;keep=C.map(q=>[...q.d])}}}
 C.forEach((g,i)=>g.d=keep[i]);const o=score(true);
 all[id]={};for(const g of C)if(g.d[0]||g.d[1])for(const n of g.ids)all[id][n]=g.d.map(v=>Math.round(v*100)/100);
 fs.writeFileSync('tools/shop_wide_auto/'+id+'.json',JSON.stringify(all[id]));
 console.log(id.padEnd(10),'덩어리',C.length,'점수',best.toFixed(1),'계산대까지',o[4.7][0].toFixed(1),o[3.6][0].toFixed(1),'넓이',o[4.7][1].toFixed(0),C.map(g=>g.ids.length+':'+g.d.map(v=>v.toFixed(1)).join('/')+(g.counter?'계':'')).join(' '))}
