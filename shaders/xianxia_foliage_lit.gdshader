shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// HH3D Xianxia Painted Foliage Shader: Alpha-Scissor + Wind Sway + Sunlit Backlight Translucency!
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint_col : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 backlight_col : source_color = vec3(1.0, 0.72, 0.80);
uniform float backlight_strength = 0.48;
uniform float alpha_cutoff = 0.38;
uniform float wind_speed = 1.65;
uniform float wind_strength = 0.14;
uniform float roughness_val = 0.62;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Gentle organic breeze flutter weighted by distance from branch root
	float phase = TIME * wind_speed + wp.x * 0.45 + wp.z * 0.38 + wp.y * 0.25;
	float sway = sin(phase) * wind_strength * (0.35 + 0.65 * UV.x);
	float flutter = cos(phase * 2.1 + wp.y) * wind_strength * 0.35;
	VERTEX.x += sway;
	VERTEX.z += flutter;
	VERTEX.y += sin(phase * 1.4) * wind_strength * 0.22;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (tex.a < alpha_cutoff) {
		discard;
	}
	vec3 col = tex.rgb * tint_col;
	ALBEDO = col;
	ROUGHNESS = roughness_val;
	SPECULAR = 0.18;
	BACKLIGHT = col * backlight_col * backlight_strength;
	// Softly lift normals skyward so foliage clusters shade like lush volumetric canopies!
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.36));
}
