shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
// Nano Banana 2.5D Cel-Shaded Projection Shader for 24-Bone Rigged 3D Humanoids
// Projects each character's Nano Banana artwork directly onto 3D Face / Robe / Armor surfaces
// with 3-band Anime Cel-Shading, vibrant Fresnel rim highlight, and live Lobby color tinting!

uniform sampler2D u_banana_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 u_uv_rect = vec4(0.0, 0.0, 1.0, 1.0); // (x, y, width, height) sub-rect in Nano Banana image
uniform vec4 u_base_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 u_shadow_tint : source_color = vec4(0.32, 0.28, 0.48, 1.0);
uniform vec4 u_rim_color : source_color = vec4(0.45, 0.88, 1.0, 1.0);
uniform vec4 u_tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float u_tex_mix : hint_range(0.0, 1.0) = 0.0;
uniform float u_tint_mix : hint_range(0.0, 0.75) = 0.0;
uniform float u_rim_strength : hint_range(0.0, 1.5) = 0.45;
uniform float u_emission_strength : hint_range(0.0, 2.5) = 0.0;
uniform float u_hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float u_metallic : hint_range(0.0, 1.0) = 0.05;
uniform float u_is_face : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 col = u_base_color.rgb;
	if (u_tex_mix > 0.001) {
		vec2 sub_uv = u_uv_rect.xy + clamp(UV, vec2(0.01), vec2(0.99)) * u_uv_rect.zw;
		vec4 tex = texture(u_banana_tex, sub_uv);
		// On face surface, blend smoothly around outer UV rim into skin base color so temples/ears never seam!
		float m = u_tex_mix;
		if (u_is_face > 0.5) {
			vec2 d = (UV - vec2(0.5, 0.5)) * vec2(2.15, 2.05);
			float edge_fade = 1.0 - smoothstep(0.68, 0.98, length(d));
			m *= edge_fade;
		}
		// Keep anime illustration rich and crisp without muddying dark outlines
		col = mix(col, tex.rgb, m);
	}
	if (u_tint_mix > 0.001) {
		col = mix(col, col * u_tint_color.rgb * 1.28, u_tint_mix);
	}
	// Vibrant anime rim highlight along grazing edges
	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - ndotv, 2.6) * u_rim_strength;
	vec3 emit = col * u_emission_strength + u_rim_color.rgb * rim * 0.55;
	col = mix(col, vec3(1.0, 0.92, 0.88), u_hit_flash * 0.72);
	emit += vec3(1.0, 0.85, 0.78) * u_hit_flash * 0.4;

	ALBEDO = col;
	METALLIC = u_metallic;
	ROUGHNESS = mix(0.68, 0.24, u_metallic);
	EMISSION = emit;
}

void light() {
	// Crisp 3-band Anime Cel-Shading (Lit -> Mid-tone -> Cool Shadow) so 3D form reads like 2.5D hand-drawn art!
	float ndotl = dot(NORMAL, LIGHT);
	float band_hi = smoothstep(0.06, 0.14, ndotl);
	float band_mid = smoothstep(-0.28, -0.14, ndotl);
	// Face gets softer lighting so anime eyes & features remain super legible from every angle
	float cel = mix(
		mix(0.46, 0.76, band_mid) * (1.0 - band_hi) + 1.04 * band_hi,
		mix(0.74, 1.02, smoothstep(-0.35, 0.25, ndotl)),
		u_is_face * 0.72
	);
	vec3 shade_col = mix(u_shadow_tint.rgb, vec3(1.0), clamp((cel - 0.42) / 0.58, 0.0, 1.0));
	DIFFUSE_LIGHT += ALBEDO * shade_col * LIGHT_COLOR * ATTENUATION * cel * 0.62;

	// Crisp anime specular gleam for metallic trim, blades, and silk hair
	vec3 h = normalize(LIGHT + VIEW);
	float spec = pow(max(dot(NORMAL, h), 0.0), mix(18.0, 48.0, u_metallic));
	float spec_band = smoothstep(0.45, 0.58, spec) * (0.14 + u_metallic * 0.55) * (1.0 - u_is_face * 0.8);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec_band;
}
