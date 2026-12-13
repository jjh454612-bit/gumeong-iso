shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform bool flakes;
uniform vec4 tint : source_color = vec4(1.0);
uniform float density;
varying float strength;
varying float sparkle;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float speed = flakes ? mix(1.4,3.3,seed.w) : mix(21.0,29.0,seed.w);
	float height = fract(seed.z - TIME*speed/21.0)*21.0;
	vec2 pos = (seed.xy-0.5)*104.0;
	float wave = TIME*1.25 + seed.x*123.0;
	float gust = sin(TIME*0.67);
	pos.x += flakes ? sin(wave)*0.74 + 1.8*gust - height*0.28 : -height*0.18;
	pos.y += flakes ? cos(wave*0.73)*0.8 : 0.0;
	vec3 center = vec3(pos.x,height,pos.y);
	float size = mix(0.085,0.295,seed.w*seed.w);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 shift = flakes ? size*(right*VERTEX.x+up*VERTEX.y)
		: right*VERTEX.x*0.058 + vec3(-0.18,1.0,0.0)*VERTEX.y*mix(0.7,1.6,seed.w);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(center+shift,1.0);
	strength = density*smoothstep(10.8,11.2,max(abs(pos.x),abs(pos.y)))
		*(1.0-smoothstep(12.0,21.0,height))*smoothstep(0.0,0.45,height);
	sparkle = 0.5+0.5*sin(wave*2.4);
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	if(flakes) {
		float d = length(p);
		ALBEDO = mix(vec3(0.79,0.91,1.0),vec3(1.0),1.0-d);
		ALPHA = strength*(1.0-smoothstep(0.44,1.0,d))*(0.77+0.23*sparkle);
	} else {
		ALBEDO = vec3(0.77,0.91,1.0);
		ALPHA = strength*(1.0-abs(p.x))*UV.y*0.78;
	}
	ALBEDO *= tint.rgb;
}
