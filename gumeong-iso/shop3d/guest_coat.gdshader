shader_type spatial;
uniform bool spotted;
uniform vec3 base : source_color;
uniform vec3 patch_color : source_color;
varying vec3 p;
void vertex() {
	p = VERTEX;
}
void fragment() {
	float d;
	if (spotted) {
		float eye = length((p.xy - vec2(-0.46, 2.04)) / vec2(0.43, 0.46));
		float ear = length((p.xy - vec2(0.91, 2.47)) / vec2(0.42, 0.49));
		d = min(eye, ear) - 1.0;
	} else {
		float blaze = 0.69 * exp(-pow(abs(p.x + 0.04) * 3.7, 2.0));
		d = p.y - 1.62 - blaze * smoothstep(0.35,0.72,p.z);
	}
	float edge = max(fwidth(d), 0.002);
	ALBEDO = mix(patch_color,base,smoothstep(-edge,edge,d));
	ROUGHNESS = 0.8;
}
