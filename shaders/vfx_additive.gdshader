shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
// Crisp Anime / Roblox Battlegrounds Dual-Tone Seal, Slash & Impact Disc Shader
// Uses blend_mix + Dark Ink Contour + Dual-Color Saturated Ramp + Noise Alpha Erosion so details NEVER blow out to white!

uniform sampler2D u_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 u_color : source_color = vec4(0.0, 0.83, 1.0, 1.0);
uniform vec4 u_accent : source_color = vec4(1.0, 0.78, 0.15, 1.0);
uniform vec4 u_ink : source_color = vec4(0.04, 0.02, 0.12, 1.0);
uniform float u_hdr_boost : hint_range(0.5, 2.2) = 1.18;
uniform float u_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float u_threshold : hint_range(0.02, 0.5) = 0.08;
uniform float u_spin_speed = 0.0;
uniform float u_pulse_amp = 0.08;
uniform float u_erode : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	if (abs(u_spin_speed) > 0.001) {
		vec2 p = uv - vec2(0.5);
		float a = TIME * u_spin_speed;
		float ca = cos(a);
		float sa = sin(a);
		uv = vec2(p.x * ca - p.y * sa, p.x * sa + p.y * ca) + vec2(0.5);
	}
	vec3 tex = texture(u_tex, uv).rgb;
	float r = length(UV - vec2(0.5)) * 2.0;
	float edge_mask = 1.0 - smoothstep(0.84, 1.0, r);
	// Preserve high-frequency texture details via luminance contrast curve
	float lum = max(max(tex.r, tex.g), tex.b);
	float n = vnoise(uv * 9.0 + vec2(TIME * 1.4, -TIME * 1.1));
	float eroded_lum = lum - u_erode * (0.45 + n * 0.55);

	float outer_alpha = smoothstep(u_threshold, u_threshold + 0.09, eroded_lum) * edge_mask;
	if (outer_alpha < 0.02) {
		discard;
	}

	// 4-Band Anime Ramp: Dark Ink Contour -> Saturated Primary -> Vibrant Accent -> Crisp Thin Core Filament
	float band_primary = smoothstep(u_threshold + 0.06, 0.36, eroded_lum);
	float band_accent  = smoothstep(0.38, 0.72, eroded_lum);
	float band_core    = smoothstep(0.80, 0.98, eroded_lum);

	vec3 col = mix(u_ink.rgb, u_color.rgb, band_primary);
	col = mix(col, u_accent.rgb, band_accent * 0.85);
	col = mix(col, vec3(1.0, 0.99, 0.96), band_core * 0.65);

	float pulse = 1.0 + sin(TIME * 7.5) * u_pulse_amp;
	float safe_boost = min(u_hdr_boost, 1.32);
	ALBEDO = col * safe_boost * pulse;
	ALPHA = clamp(outer_alpha * u_alpha * u_color.a, 0.0, 0.96);
}
