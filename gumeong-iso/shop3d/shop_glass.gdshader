shader_type spatial;
// 매장 사이 투명 유리: 거의 안 보이는 하늘빛에 비스듬한 반짝임 몇 줄
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec2 size = vec2(8.8, 4.3);
float band(float v, float at, float wide) { return smoothstep(wide, wide*0.75, abs(v-at)); }
void fragment() {
	vec2 p = UV*size;
	float pane = mod(p.x, size.x/3.0);
	float v = pane+(size.y-p.y)*-0.55+1.2;
	float shine = band(v, 1.35, 0.3)*0.26+band(v, 1.85, 0.1)*0.22;
	ALBEDO = mix(vec3(0.72, 0.91, 0.96), vec3(1.0), step(0.01, shine));
	ALPHA = 0.17+shine;
}
