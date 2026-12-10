shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Crisp Alpha-Cutout Xianxia Foliage Canopy Shader (Blossoms, Pine Needles, Willow Fronds, Bamboo Leaves!)
// Replaces blobby marshmallows & plastic cones with razor-sharp wind-swaying painted leaf clusters!

uniform sampler2D u_leaf_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 u_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float u_tint_mix : hint_range(0.0, 0.85) = 0.0;
uniform float u_sway_amp : hint_range(0.0, 0.25) = 0.08;
uniform float u_subsurface : hint_range(0.0, 0.6) = 0.14;

void vertex() {
	vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float flex = clamp(1.0 - UV.y, 0.0, 1.0);
	float sway = sin(TIME * 1.85 + wp.x * 0.65 + wp.z * 0.55) * u_sway_amp * flex;
	VERTEX.x += sway;
	VERTEX.z += cos(TIME * 1.55 + wp.z * 0.72) * u_sway_amp * 0.6 * flex;
}

void fragment() {
	vec4 tx = texture(u_leaf_tex, UV);
	if (tx.a < 0.38) {
		discard;
	}
	vec3 col = mix(tx.rgb, tx.rgb * u_tint * 1.45, u_tint_mix);
	ALBEDO = col;
	EMISSION = col * u_subsurface;
	ROUGHNESS = 0.72;
}
