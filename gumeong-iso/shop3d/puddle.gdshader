shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform vec2 axes;
uniform vec4 tint : source_color = vec4(1.0);
uniform float seed;
uniform vec3 rings[16]; // local hit position and age, negative for paw splashes
varying vec2 local;
void vertex(){
	local = VERTEX.xz;
}
void fragment(){
	vec2 q = local/axes;
	float a = atan(q.y,q.x);
	float edge = 0.8 + 0.13*sin(3.0*a+seed) + 0.085*cos(5.0*a-seed) + 0.045*sin(8.0*a+seed*1.7);
	float shore = (edge-length(q))*min(axes.x,axes.y);
	if(shore<0.0) discard;
	float sky = 0.48+0.26*q.y+0.13*sin(8.0*q.y+q.x*2.0+TIME*0.8+seed);
	vec3 deep = vec3(0.18,0.40,0.49) + vec3(0.025,0.018,0.01)*sin(seed*2.3);
	vec3 bright = vec3(0.69,0.89,0.97) + vec3(0.035,0.018,0.025)*cos(seed*1.4);
	vec3 water = mix(deep,bright,sky);
	float shine = 0.0;
	for(int i=0;i<16;i++){
		float age = abs(rings[i].z);
		if(age>=1.0) continue;
		bool paw = rings[i].z<0.0;
		float d = length(local-rings[i].xy);
		float r = (paw ? 1.37 : 0.68)*age*(1.6-0.6*age);
		float ripple = 1.0-smoothstep(0.012,0.065,abs(d-r));
		ripple += 0.58*(1.0-smoothstep(0.0,0.043,abs(d-r*0.63)));
		shine += ripple*(1.0-age)*(paw ? 1.7 : 1.0);
	}
	float rim = 1.0-smoothstep(0.01,0.085,shore);
	water = mix(water,vec3(0.12,0.31,0.38),rim*0.63);
	shine += (1.0-smoothstep(0.0,0.055,abs(shore-0.105)))*smoothstep(0.15,0.6,q.y);
	ALBEDO = mix(water,vec3(0.93,0.99,1.0),min(1.0,shine))*tint.rgb;
	ALPHA = smoothstep(0.0,0.03,shore)*0.92;
}
