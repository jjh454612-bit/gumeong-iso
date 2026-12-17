float hash(vec2 p) {
	vec3 p3 = fract(p.xyx*0.1031);
	p3 += dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float snow_drift(vec2 p) { return noise(p*0.48)*0.57 + noise(p*1.8)*0.31 + noise(p*6.0)*0.12; }
float traffic(vec2 p) {
	// 한산한 인도에는 군데군데 얕게 눌린 눈만 남긴다.
	vec2 q = p + (noise(p*0.76)-0.5)*0.94;
	float lane = min(abs(q.y-14.55),length(vec2(q.x+13.75,max(q.y-14.55,0.0))));
	float entry = length((q-vec2(0.0,12.8))*vec2(1.0,0.48));
	float wear = max(0.22*(1.0-smoothstep(0.0,1.12,lane)),
	                 0.34*(1.0-smoothstep(0.0,1.20,entry)));
	return wear*smoothstep(0.38,0.76,noise(p*2.3));
}
