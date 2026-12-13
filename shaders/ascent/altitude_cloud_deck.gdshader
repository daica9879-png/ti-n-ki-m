shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

// A drifting deck of cumulus seen from above or below once a cultivator
// climbs high. Noise is taken in world space so the deck can ride along
// with the player without the clouds sliding.
uniform vec3 top_col : source_color = vec3(0.98, 0.97, 0.94);
uniform vec3 under_col : source_color = vec3(0.62, 0.68, 0.78);
uniform vec3 haze_col : source_color = vec3(0.78, 0.84, 0.90);
uniform vec2 wind = vec2(6.0, 2.5);
uniform float scale = 0.0021;
uniform float coverage = 0.48;
uniform float opacity = 1.0;
uniform float radius = 5200.0;

varying vec3 v_world;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 r = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	for (int i = 0; i < 5; i++) {
		v += a * noise2d(p);
		p = r * p * 2.03 + 11.7;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (v_world.xz + wind * TIME) * scale;
	float base = fbm(p);
	float detail = fbm(p * 3.1 + vec2(TIME * 0.01, 0.0));
	float d = base * 0.78 + detail * 0.22;
	float cov = smoothstep(coverage, coverage + 0.2, d);
	vec3 cam = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float dist = length(v_world.xz - cam.xz);
	float edge = 1.0 - smoothstep(radius * 0.55, radius, dist);
	// Fade the patch the camera is passing through so climbing through the
	// deck reads as mist rather than a hard sheet.
	float pass_through = smoothstep(4.0, 38.0, abs(cam.y - v_world.y));
	bool above = cam.y > v_world.y;
	float shade = smoothstep(0.0, 0.55, d - coverage + 0.25);
	vec3 col = above ? mix(under_col, top_col, shade) : mix(under_col * 0.82, under_col, shade);
	float far_haze = smoothstep(radius * 0.25, radius * 0.9, dist);
	col = mix(col, haze_col, far_haze * 0.65);
	ALBEDO = col;
	ALPHA = cov * edge * pass_through * opacity * 0.94;
}
