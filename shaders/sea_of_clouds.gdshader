shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

// Billowing Celestial Sea of Clouds (Biển Mây Bồng Lai) rolling beneath the floating jade peaks
uniform vec3 cloud_lit_col : source_color = vec3(0.98, 0.94, 0.86);
uniform vec3 cloud_mid_col : source_color = vec3(0.68, 0.84, 0.88);
uniform vec3 cloud_shadow_col : source_color = vec3(0.28, 0.48, 0.62);
uniform float drift_speed = 0.018;

varying vec3 v_world_pos;
varying float v_crest;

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
	float v = 0.52 * noise2d(p);
	p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.02;
	v += 0.28 * noise2d(p);
	p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.04;
	v += 0.14 * noise2d(p);
	return v / 0.94;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h1 = fbm(wp.xz * 0.022 + vec2(TIME * drift_speed, -TIME * drift_speed * 0.6));
	float h2 = noise2d(wp.xz * 0.06 - vec2(TIME * drift_speed * 1.4, TIME * drift_speed));
	float billow = (h1 * 0.72 + h2 * 0.28);
	VERTEX.y += (billow - 0.5) * 3.8;
	v_crest = billow;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = v_world_pos.xz * 0.032 + vec2(TIME * drift_speed * 1.3, -TIME * drift_speed * 0.8);
	float detail = fbm(uv);
	float c = clamp(v_crest * 0.62 + detail * 0.48, 0.0, 1.0);

	vec3 col = mix(cloud_shadow_col, cloud_mid_col, smoothstep(0.18, 0.55, c));
	col = mix(col, cloud_lit_col, smoothstep(0.52, 0.86, c));

	// Warm sunlit sunrise horizon glow tint
	float dist = length(v_world_pos.xz);
	float horizon_t = smoothstep(55.0, 190.0, dist);
	col = mix(col, vec3(0.96, 0.84, 0.68), horizon_t * 0.45);

	ALBEDO = col;
	ALPHA = 0.96;
}
