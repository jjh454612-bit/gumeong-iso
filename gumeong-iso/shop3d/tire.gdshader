shader_type spatial;
render_mode depth_draw_never;
// 눈 위 바퀴 자국 (대표님 2026-12-17): 바퀴가 지나간 자리는 눈이 밀려 아스팔트가 드러남. 시간이 지나면 다시 덮임
uniform float fade;
uniform float snow;
// 드러난 자리는 도로와 같은 색·거칠기로 칠해 빛과 그림자를 똑같이 받는다.
// 이미 그린 화면을 다시 읽으면(hint_screen_texture) 휴대폰에서 건물·손님이 통째로 사라진다 (대표님 2026-12-27)
uniform vec3 asphalt : source_color = vec3(0.349,0.388,0.451);   // yard.glb 도로 596373
#include "res://shop3d/snow.gdshaderinc"
varying vec2 ground;
void vertex(){
	ground = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
void fragment(){
	// 토막 경계에서도 같은 눈 덩어리가 이어지도록 월드 좌표로 계산한다.
	float clump = noise(ground*vec2(1.45,3.7));
	float grain = noise(ground*11.0);
	float scatter = 0.64*clump + 0.36*grain;
	float across = abs(UV.y-0.5)*2.0;
	float edge = across + (grain-0.5)*0.25 + (clump-0.5)*0.16;
	float pressed = 1.0-smoothstep(0.36,0.68,edge);
	float bare = pressed*smoothstep(0.32,0.67,scatter-0.16*across);
	float ridge = smoothstep(0.46,0.69,edge)*(1.0-smoothstep(0.69,0.94,edge));
	ridge *= smoothstep(0.22,0.67,grain);

	vec3 ice = mix(vec3(0.48,0.61,0.75),vec3(0.78,0.87,0.94),1.0-scatter);
	ALBEDO = mix(mix(ice,vec3(1.0),ridge),asphalt,bare);
	EMISSION = vec3(0.12*ridge*(1.0-bare));
	ROUGHNESS = mix(0.86,0.72,bare);
	float cover = smoothstep(0.0,0.2,snow*1.23-snow_drift(ground));
	ALPHA = fade*cover*max(pressed,0.76*ridge)*(1.0-smoothstep(0.85,1.0,across));
}
