shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Drifting Layered Mountain Mist Ribbon (Sương Mù Thung Lũng & Quanh Đỉnh Núi HH3D)
uniform vec3 mist_color : source_color = vec3(0.86, 0.92, 0.92);
uniform float opacity = 0.36;
uniform float scroll_speed = 0.045;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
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

float fbm(vec2 p) {
	float v = 0.55 * noise2d(p);
	v += 0.30 * noise2d(p * 2.13 + vec2(1.7, 3.2));
	v += 0.15 * noise2d(p * 4.21 - vec2(2.4, 1.1));
	return v;
}

void fragment() {
	vec2 uv1 = UV * vec2(3.5, 1.8) + vec2(TIME * scroll_speed, -TIME * scroll_speed * 0.25);
	vec2 uv2 = UV * vec2(6.0, 2.8) - vec2(TIME * scroll_speed * 0.7, TIME * scroll_speed * 0.18);
	float wisp = fbm(uv1) * 0.65 + fbm(uv2) * 0.45;
	// Soft elliptical fade around ribbon edges so ZERO hard quad boundaries appear!
	float fx = smoothstep(0.0, 0.22, UV.x) * (1.0 - smoothstep(0.78, 1.0, UV.x));
	float fy = smoothstep(0.0, 0.26, UV.y) * (1.0 - smoothstep(0.74, 1.0, UV.y));
	float alpha = smoothstep(0.32, 0.82, wisp) * fx * fy * opacity;
	ALBEDO = mist_color;
	ALPHA = alpha;
}
