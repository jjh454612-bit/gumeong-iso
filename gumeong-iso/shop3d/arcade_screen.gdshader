shader_type spatial;
render_mode unshaded;
// 켜진 오락기 화면: 굵은 점으로 된 우주선 놀이 (가볍게, 그림 파일 없이)
float box(vec2 p, vec2 at, vec2 size) { vec2 d = step(at, p) * step(p, at + size - 1.0); return d.x * d.y; }
void fragment() {
	vec2 p = floor(UV * vec2(24.0, 20.0));
	float t = floor(TIME * 6.0);
	vec3 c = vec3(0.04, 0.05, 0.16);
	float star = step(0.965, fract(sin(dot(vec2(p.x, p.y - t), vec2(12.98, 78.23))) * 43758.5));
	c = mix(c, vec3(0.75, 0.85, 1.0), star);
	float sway = floor(sin(TIME * 1.3) * 3.0);
	for (int i = 0; i < 4; i++) {
		vec2 at = vec2(3.0 + float(i) * 5.0 + sway, 4.0);
		float bug = max(box(p, at, vec2(3.0, 2.0)), max(box(p, at + vec2(-1.0, 1.0), vec2(1.0, 2.0)), box(p, at + vec2(3.0, 1.0), vec2(1.0, 2.0))));
		c = mix(c, i % 2 == 0 ? vec3(1.0, 0.42, 0.45) : vec3(1.0, 0.82, 0.3), bug);
	}
	float x = 11.0 + floor(sin(TIME * 2.1) * 7.0);
	c = mix(c, vec3(0.4, 0.95, 0.8), max(box(p, vec2(x - 1.0, 17.0), vec2(3.0, 2.0)), box(p, vec2(x, 15.0), vec2(1.0, 2.0))));
	c = mix(c, vec3(1.0), box(p, vec2(x, 14.0 - mod(t * 2.0, 12.0)), vec2(1.0, 2.0)));
	ALBEDO = c;
}
