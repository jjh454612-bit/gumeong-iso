shader_type spatial;
render_mode specular_disabled;

varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// 정면과 옆길이 만나는 자리에서 세 줄이 정확히 이어진다.
	vec2 grid = (ground - vec2(-16.7, 10.8)) / (5.9 / 3.0);
	vec2 edge = 0.5 - abs(fract(grid) - 0.5);
	vec2 pixel = max(fwidth(grid), vec2(0.0001));
	vec2 joint = clamp((0.0115 - edge) / pixel + 0.5, 0.0, 1.0) * min(vec2(1.0), 0.023 / pixel);
	float shade = mod(dot(floor(grid), vec2(1.0, 2.0)), 3.0) - 1.0;
	vec3 stone = vec3(0.735, 0.760, 0.736) + shade * 0.015;
	vec3 color = mix(stone, vec3(0.51, 0.56, 0.55), max(joint.x, joint.y));
	color = mix(color, vec3(0.855, 0.868, 0.831), UV.x);
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color, vec3(2.2));
	ROUGHNESS = 0.9;
}
