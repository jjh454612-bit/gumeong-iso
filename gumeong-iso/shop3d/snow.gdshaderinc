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
	float lane = min(abs(p.y-14.55),max(abs(p.x+13.75),p.y-14.55));
	float entry = max(abs(p.x),abs(p.y-12.8)-1.4);
	float tracks = abs(abs(p.y-21.69)-1.35);
	return max(max(1.0-smoothstep(1.06,2.03,lane),1.0-smoothstep(0.8,1.7,entry)),
		0.85*(1.0-smoothstep(0.32,0.85,tracks)));
}
