shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, fog_disabled, shadows_disabled;

// Kim quang (golden light, dark = 0) and ma khí (demonic miasma, dark = 1)
// flowing along RealmMeshes.ribbon strips. Premultiplied blending lets one
// shader both add light (alpha 0) and cover what lies behind (alpha > 0).
// UV.x runs along the ribbon in widths, UV.y across; COLOR.r is 0..1 along
// the whole stream for the end fades.

uniform vec3 core_col = vec3(3.2, 2.3, 0.9);
uniform vec3 edge_col = vec3(1.4, 0.7, 0.18);
uniform vec3 smoke_col : source_color = vec3(0.10, 0.03, 0.12);
uniform float dark = 0.0;
uniform float speed = 0.35;
uniform float strength = 1.0;
uniform float stretch = 0.25;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * value_noise(p);
		p = p * 2.07 + vec2(13.1, 7.7);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	float along = UV.x * stretch;
	float across = UV.y * 2.0 - 1.0;
	float flow = fbm(vec2(along - TIME * speed, across * 1.4 + along * 0.2));
	float strands = fbm(vec2(along * 2.2 - TIME * speed * 1.7, across * 4.0));
	// Packets of light (or knots of smoke) travelling along the stream, so it
	// reads as a current rather than a solid tube.
	float packets = smoothstep(0.30, 0.72, fbm(vec2(along * 0.45 - TIME * speed * 0.8, 3.7)));
	float wisp = smoothstep(0.42, 0.78, strands);
	float width = 1.0 - abs(across);
	float body = smoothstep(0.0, 0.55 + flow * 0.35, width);
	float thread = exp(-across * across * 26.0);
	float ends = smoothstep(0.0, 0.08, COLOR.r) * (1.0 - smoothstep(0.84, 1.0, COLOR.r));
	float spark = pow(hash12(floor(vec2(along * 9.0 - TIME * speed * 9.0, across * 3.0))), 40.0);
	// Kim quang: a bright thread inside a soft golden haze.
	float ga = clamp(ends * (body * (0.18 + 0.5 * flow) * (0.35 + 0.65 * packets) + thread * (0.4 + 0.6 * packets)) * strength, 0.0, 1.0);
	vec3 glow = mix(edge_col, core_col, thread) * (0.55 + wisp * 0.8) + core_col * spark * body * 0.8;
	// Ma khí: torn wisps of miasma with a faint ember seam.
	float sa = clamp(ends * body * smoothstep(0.25, 0.75, flow + wisp * 0.25) * (0.45 + 0.55 * packets) * strength, 0.0, 1.0);
	vec3 smoke = smoke_col * (0.6 + flow) + edge_col * thread * wisp * 0.7;
	float a = mix(ga, sa, dark);
	ALBEDO = mix(glow, smoke, dark) * a;
	// Gold keeps its hue against a bright sky by covering a little of it.
	ALPHA = a * mix(0.4, 0.7, dark);
}
