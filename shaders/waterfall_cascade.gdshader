shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec3 foam_top : source_color = vec3(0.92, 0.98, 1.0);
uniform vec3 water_mid : source_color = vec3(0.45, 0.82, 0.88);
uniform float scroll_speed = 2.2;

float hash21(vec2 p) {
	p = fract(p * vec2(234.1, 789.3));
	p += dot(p, p + 41.2);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	vec2 uv_a = UV * vec2(16.0, 3.2) - vec2(0.0, TIME * scroll_speed);
	vec2 uv_b = UV * vec2(28.0, 5.5) - vec2(0.12, TIME * scroll_speed * 1.5);
	float streak = noise2d(uv_a) * 0.62 + noise2d(uv_b) * 0.48;
	float edge_x = 1.0 - smoothstep(0.16, 0.48, abs(UV.x - 0.5));
	float fade_top = smoothstep(0.0, 0.12, UV.y);
	float fade_bot = 1.0 - smoothstep(0.84, 1.0, UV.y);
	float splash = smoothstep(0.65, 0.90, UV.y) * 0.35;
	float alpha = clamp((smoothstep(0.34, 0.84, streak) * 0.84 + splash) * edge_x * fade_top * fade_bot, 0.0, 0.92);
	ALBEDO = mix(water_mid, foam_top, smoothstep(0.42, 0.85, streak + splash * 0.6));
	ALPHA = alpha;
}
