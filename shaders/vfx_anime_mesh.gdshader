shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
// Roblox Anime Battlegrounds 3D Mesh VFX Shader (Curved Slash Ribbons, Flared Shock Cones, Energy Domes, Twisted Tornados, Spiral Helixes)
// Sharp cel-shaded bands, dark anime ink border, UV-scrolled streaks, Fresnel rim & noise alpha erosion!

uniform vec4 u_col_outer : source_color = vec4(0.0, 0.72, 1.0, 1.0);
uniform vec4 u_col_inner : source_color = vec4(1.0, 0.82, 0.15, 1.0);
uniform vec4 u_col_ink   : source_color = vec4(0.04, 0.02, 0.12, 1.0);
uniform vec2 u_scroll    = vec2(2.4, -0.6);
uniform vec2 u_noise_scale = vec2(6.0, 3.0);
uniform float u_progress : hint_range(0.0, 1.0) = 0.0;
uniform float u_alpha    : hint_range(0.0, 1.0) = 0.95;
uniform float u_fresnel_power : hint_range(0.0, 5.0) = 0.0; // > 0 turns mesh into hollow glowing Fresnel dome/shell!
uniform float u_edge_fade_v   : hint_range(0.0, 1.0) = 1.0; // Taper alpha cleanly at UV.y = 0 and 1
uniform float u_edge_fade_u   : hint_range(0.0, 1.0) = 0.0; // Taper alpha cleanly at UV.x = 0 and 1 (slash tips!)
uniform float u_boost         : hint_range(0.6, 1.5) = 1.18;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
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
	float v = 0.0;
	v += 0.62 * noise2d(p);
	v += 0.38 * noise2d(p * 2.3 + vec2(3.1, 1.7));
	return v;
}

void fragment() {
	vec2 suv = UV * u_noise_scale + u_scroll * TIME;
	float n1 = fbm(suv);
	// High-speed anime directional streaks along UV.x
	float streak = fbm(vec2(UV.x * u_noise_scale.x * 0.55 + u_scroll.x * TIME * 1.4, UV.y * u_noise_scale.y * 2.4));
	float pattern = mix(n1, streak, 0.58);

	// Optional soft tapering at UV ends so ribbons & cones have razor-sharp anime tips
	float mask_v = 1.0;
	if (u_edge_fade_v > 0.01) {
		mask_v = smoothstep(0.0, 0.22, UV.y) * (1.0 - smoothstep(0.76, 1.0, UV.y));
	}
	float mask_u = 1.0;
	if (u_edge_fade_u > 0.01) {
		mask_u = smoothstep(0.0, 0.16, UV.x) * (1.0 - smoothstep(0.82, 1.0, UV.x));
	}

	// Fresnel rim shell for Domain / Explosion Domes (keeps center transparent so character stays visible!)
	float fres = 1.0;
	if (u_fresnel_power > 0.05) {
		float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
		fres = clamp(pow(1.0 - ndv, u_fresnel_power) * 1.35 + 0.12, 0.0, 1.0);
	}

	// Energy intensity & progress-driven jagged anime alpha erosion!
	float erode_cut = u_progress * 0.88;
	float density = pattern * mask_v * mask_u * (0.45 + 0.55 * fres);
	float alpha_mask = smoothstep(erode_cut + 0.06, erode_cut + 0.18, density);
	if (alpha_mask < 0.02) {
		discard;
	}

	// Crisp stepped anime color bands: Dark Ink Edge -> Vibrant Outer -> Electric Inner -> Thin Hot Filament
	float t_outer = smoothstep(erode_cut + 0.10, erode_cut + 0.30, density);
	float t_inner = smoothstep(erode_cut + 0.34, erode_cut + 0.62, density);
	float t_core  = smoothstep(erode_cut + 0.68, erode_cut + 0.86, density);

	vec3 col = mix(u_col_ink.rgb, u_col_outer.rgb, t_outer);
	col = mix(col, u_col_inner.rgb, t_inner);
	col = mix(col, vec3(1.0, 0.99, 0.96), t_core * 0.68);

	ALBEDO = col * u_boost;
	ALPHA = clamp(alpha_mask * u_alpha * (1.0 - u_progress * 0.35), 0.0, 0.96);
}
