shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform float fade;
uniform float snow;
#include "res://shop3d/snow.gdshaderinc"
varying vec2 ground;
void vertex(){
	ground = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
float pad(vec2 p) {
	float d = length((p-vec2(0,-0.14))*vec2(0.87,1.1))-0.215;
	p.x = abs(p.x);
	d = min(d,length(p-vec2(0.119,0.205))-0.10);
	return min(d,length(p-vec2(0.31,0.065))-0.091);
}
void fragment(){
	vec2 p = UV-0.5;
	float d = pad(p);
	float ridge = pad(p-vec2(0.0,0.055));
	ALBEDO = mix(vec3(0.28,0.44,0.64),vec3(1.0),smoothstep(-0.02,0.045,d));
	float cover = smoothstep(0.0,0.2,snow*1.23-snow_drift(ground));
	cover *= 1.0-traffic(ground)*smoothstep(0.17,0.64,snow_drift(ground));
	ALPHA = fade*cover*(1.0-smoothstep(-0.02,0.03,min(d,ridge)));
}
