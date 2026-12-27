// 녹음한 빗소리를 게임용으로: 음색은 그대로 두고 크기만 맞추고, 끝과 처음을 겹쳐 이음매를 없앤다
const fs=require("fs"),b=fs.readFileSync(__dirname+"/../art/sound_raw/rain_loopable_1.wav"),S=b.readUInt32LE(24),at=b.indexOf("data",12,"latin1")+8,n=b.readUInt32LE(at-4)>>2,F=S*0.6|0,N=n-F;
const ch=[0,1].map(c=>{const o=new Float64Array(N),x=i=>b.readInt16LE(at+4*i+2*c)/32768;for(let i=0;i<N;i++){const t=i/F;o[i]=i<F?x(i)*Math.sqrt(t)+x(N+i)*Math.sqrt(1-t):x(i)}return o});
let e=0,p=0;for(const o of ch)for(const v of o){e+=v*v;p=Math.max(p,Math.abs(v))}const g=Math.min(0.8/p,10**(-28/20)/Math.sqrt(e/2/N));
const w=Buffer.alloc(44+4*N);w.write("RIFF");w.writeUInt32LE(w.length-8,4);w.write("WAVEfmt ",8);w.writeUInt32LE(16,16);w.writeUInt16LE(1,20);w.writeUInt16LE(2,22);w.writeUInt32LE(S,24);w.writeUInt32LE(S*4,28);w.writeUInt16LE(4,32);w.writeUInt16LE(16,34);w.write("data",36);w.writeUInt32LE(4*N,40);
for(let i=0;i<N;i++)for(let c=0;c<2;c++)w.writeInt16LE(Math.round(ch[c][i]*g*32767),44+4*i+2*c);
fs.writeFileSync(__dirname+"/../audio/rain.wav",w);
let step=0;for(let i=1;i<N;i++)step+=Math.abs(ch[0][i]-ch[0][i-1]);
console.log("길이",(N/S).toFixed(1),"초, 이음매",(Math.abs(ch[0][0]-ch[0][N-1])/(step/N)).toFixed(1),"배, 크기",(20*Math.log10(g*Math.sqrt(e/2/N))).toFixed(1),"최대",(g*p).toFixed(2));
console.log([...Array(N/S|0)].map((_,k)=>{let q=0;for(let i=k*S;i<(k+1)*S;i++)q+=ch[0][i]**2;return (20*Math.log10(g*Math.sqrt(q/S))).toFixed(0)}).join(" "));
