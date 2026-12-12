shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// The rift between the realms: a spiralling vortex disc (part 0) pierced by a
// crackling column of lightning (part 1). Additive and above 1.0 so it blooms.

uniform int part = 0;
uniform vec3 core_col = vec3(1.0, 0.94, 0.82);
uniform vec3 mid_col = vec3(1.0, 0.62, 0.28);
uniform vec3 rim_col = vec3(0.46, 0.34, 1.0);
uniform float hdr = 2.2;
uniform float spin = 0.35;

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
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec3 col;
	if (part == 0) {
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		float a = atan(p.y, p.x);
		float swirl = a + log(r + 0.02) * 2.6 - TIME * spin;
		float arms = 0.5 + 0.5 * sin(swirl * 3.0);
		float turb = fbm(vec2(swirl * 1.6, r * 5.0 - TIME * 0.25));
		float body = pow(arms, 1.6) * (0.45 + 0.9 * turb);
		body *= smoothstep(1.0, 0.55, r) * smoothstep(0.02, 0.18, r);
		float core = exp(-r * 7.0) * 2.2 + exp(-r * 2.4) * 0.35;
		col = mix(core_col, mid_col, smoothstep(0.08, 0.45, r));
		col = mix(col, rim_col, smoothstep(0.45, 0.95, r));
		col *= body + core;
	} else {
		float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
		float y = UV.y;
		float flick = value_noise(vec2(y * 40.0 - TIME * 9.0, floor(TIME * 14.0)));
		float strand = smoothstep(0.55, 1.0, value_noise(vec2(UV.x * 18.0 + floor(TIME * 9.0) * 3.1, y * 6.0 - TIME * 5.0)));
		float beam = pow(facing, 3.0) * (0.55 + 0.45 * flick) + strand * 0.35 * facing;
		beam *= smoothstep(0.0, 0.12, y) * smoothstep(1.0, 0.85, y);
		col = mix(rim_col, core_col, pow(facing, 6.0)) * beam;
	}
	ALBEDO = col * hdr;
}
