// 받은 차 소리(빅사운드뱅크, art/sound_raw)를 게임 길이로 잘라 audio/ 에 넣는다 (대표님 2026-12-26). node tools/make_cars.js
const fs=require("fs"),RAW="art/sound_raw/",OUT=44100
function read(f){const b=fs.readFileSync(f);let i=12,ch,sr,bit
	for(;i<b.length-8;){const t=b.toString("latin1",i,i+4),n=b.readUInt32LE(i+4)
		if(t=="fmt "){ch=b.readUInt16LE(i+10);sr=b.readUInt32LE(i+12);bit=b.readUInt16LE(i+22)}
		if(t=="data"){const s=bit/8,c=Math.floor(Math.min(n,b.length-i-8)/s/ch),a=new Float64Array(c)
			for(let k=0;k<c;k++){let v=0;for(let j=0;j<ch;j++){const p=i+8+(k*ch+j)*s;v+=s==3?b.readIntLE(p,3)/8388608:b.readInt16LE(p)/32768}a[k]=v/ch}
			return {sr,a}}
		i+=8+n+n%2}}
// 원하는 구간을 44100으로 옮긴다 (창 씌운 사인 보간)
function take(w,from,len){const n=Math.round(len*OUT),o=new Float64Array(n)
	for(let i=0;i<n;i++){const t=(from+i/OUT)*w.sr,k=Math.floor(t);let v=0
		for(let j=-11;j<=12;j++){const x=w.a[k+j];if(x===undefined)continue;const d=(t-k-j)*.92;v+=x*(d?Math.sin(Math.PI*d)/(Math.PI*d):1)*.92*(.5+.5*Math.cos(Math.PI*(t-k-j)/12.5))}
		o[i]=v}
	return o}
// 쨍한 높은 소리와 웅웅대는 아주 낮은 소리를 덜어 낸다
function soften(a,hi,lo){let y1=0,y2=0,l=0;const h=1-Math.exp(-2*Math.PI*hi/OUT),g=1-Math.exp(-2*Math.PI*lo/OUT)
	return a.map(x=>{y1+=h*(x-y1);y2+=h*(y1-y2);l+=g*(y2-l);return y2-l})}
const s=x=>x<=0?0:x>=1?1:x*x*(3-2*x)
function loud(a){let m=0;const w=Math.round(OUT*.25);for(let i=0;i+w<=a.length;i+=w>>1){let e=0;for(let k=i;k<i+w;k++)e+=a[k]*a[k];m=Math.max(m,e/w)}return Math.sqrt(m)}
function save(f,a,fin,fout,level){const n=a.length;let g=level/loud(a);let p=0
	const o=a.map((x,i)=>x*g*s(i/OUT/fin)*s((n-1-i)/OUT/fout));for(const x of o)p=Math.max(p,Math.abs(x));if(p>.89)for(let i=0;i<n;i++)o[i]*=.89/p
	const b=Buffer.alloc(44+n*2);b.write("RIFF");b.writeUInt32LE(36+n*2,4);b.write("WAVEfmt ",8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(OUT,24);b.writeUInt32LE(OUT*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write("data",36);b.writeUInt32LE(n*2,40)
	o.forEach((x,i)=>b.writeInt16LE(Math.round(x*32767),44+i*2));fs.writeFileSync(f,b)
	console.log(f,(n/OUT).toFixed(2)+"초","크기",(20*Math.log10(loud(o))).toFixed(1),"꼭대기",Math.min(p,.89).toFixed(2))}
function peak(w){let m=0,at=0;const k=Math.round(w.sr*.25);for(let i=0;i+k<=w.a.length;i+=k>>2){let e=0;for(let j=i;j<i+k;j++)e+=w.a[j]*w.a[j];if(e>m){m=e;at=i+k/2}}return at/w.sr}
const car=read(RAW+"2986_car.wav"),truck=read(RAW+"2999_truck.wav"),van=read(RAW+"0512_van.wav"),sport=read(RAW+"0600_sport.wav"),stop=read(RAW+"0187_car_stop.wav"),door=read(RAW+"1276_door.wav")
const old=n=>loud(read(".godot/oldsfx/codex_cars/"+n+".wav").a)   // 크기는 지금 게임 소리에 맞춘다
const put=(n,w,from,len,fin,fout)=>save("audio/"+n+".wav",soften(take(w,from,len),6500,45),fin,fout,old(n))
console.log("가장 가까운 때",[car,truck,van,sport].map(w=>peak(w).toFixed(2)))
put("car_pass",car,peak(car)-2.5,5,.9,1.2)
put("heavy_pass",truck,peak(truck)-2.5,5,.9,1.2)
put("sport_pass",sport,peak(sport)-2.5,5,.9,1.2)
put("truck_in",van,peak(van)-4.1,4.5,.7,.6)
put("truck_out",van,peak(van)+.1,3.1,.35,1.4)
put("sport_in",stop,17.1,3,.5,.7)
put("sport_out",sport,.35,3,.25,.9)
// 홍보영상용: 고급차가 와서 서는 소리, 문 닫는 "퍽"만 (손잡이 소리는 뺌)
save("promo/sound/suv_in.wav",soften(take(stop,14.2,8),6500,45),1,1,.13)
save("promo/sound/truck_in.wav",soften(take(van,peak(van)-5,6),6500,45),1,1,.13)
let at=0;for(let i=Math.round(2.5*door.sr);i<3.3*door.sr;i++)if(Math.abs(door.a[i])>.08){at=i/door.sr;break}
console.log("문 닫는 때",at.toFixed(3))
save("promo/sound/door_close.wav",soften(take(door,at-.012,.55),7000,35),.008,.25,.2)
