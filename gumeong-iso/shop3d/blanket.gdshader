shader_type spatial;
render_mode depth_draw_never;
uniform float snow;
uniform float wet;
uniform bool lawn;
uniform vec4 ramp;
uniform vec4 stairs;   // 지하철역 계단 구멍
uniform vec4 horizon : source_color;
uniform float grown = 0.0; // 가게가 넓어진 만큼 흐려지는 자리도 밖으로 민다
varying vec3 world;
varying float slope;
#include "res://shop3d/snow.gdshaderinc"
void vertex(){
	VERTEX += NORMAL*(lawn ? 0.002 : 0.045*snow);
 world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	slope = (MODEL_NORMAL_MATRIX*NORMAL).y;
}
void fragment(){
	if (lawn && all(greaterThan(world.xz,ramp.xy)) && all(lessThan(world.xz,ramp.zw))) discard;
	if (lawn && all(greaterThan(world.xz,stairs.xy)) && all(lessThan(world.xz,stairs.zw))) discard;
	vec2 p = world.xz + world.y*0.37;
	float drift = snow_drift(p);
	float cover = smoothstep(0.0,0.2,snow*1.23-drift-(1.0-slope)*0.94);
	if(world.y<0.09) cover *= 1.0-traffic(world.xz)*smoothstep(0.17,0.64,drift);
	float glint = pow(noise(p*3.8),12.0)*(0.5+0.5*sin(TIME*3.3+p.x*11.0));
	vec3 ice = mix(vec3(0.68,0.82,0.96),vec3(1.0,0.99,1.0),drift);
	float damp = lawn ? wet*0.43 : 0.0;
	ALBEDO = mix(vec3(0.16,0.36,0.42),ice,cover);
	EMISSION = vec3(glint*0.44+0.055)*cover;
	ROUGHNESS = mix(0.34,0.89,cover);
	ALPHA = max(cover,damp)*smoothstep(0.12,0.49,slope);
	if (lawn) {
		float haze = smoothstep(20.0+grown*1.5,52.0+grown*2.5,length(vec2(world.x-grown*0.5,min(world.z,0.0))))*0.86;
		float blend = haze/max(0.001, mix(ALPHA,1.0,haze));
		ALBEDO *= 1.0-blend;
		EMISSION = mix(EMISSION,horizon.rgb,blend);
		ALPHA = mix(ALPHA,1.0,haze);
	}
}

