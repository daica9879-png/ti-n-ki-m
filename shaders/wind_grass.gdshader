shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Crisp Alpha-Cutout Stylized Wind Grass & Reeds Shader (ZERO chunky solid polygons!)

uniform sampler2D u_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 u_base_color : source_color = vec3(0.08, 0.28, 0.14);
uniform vec3 u_mid_color : source_color = vec3(0.22, 0.56, 0.28);
uniform vec3 u_tip_color : source_color = vec3(0.58, 0.84, 0.40);

varying float v_tip;

void vertex() {
	v_tip = clamp(1.0 - UV.y, 0.0, 1.0);
	vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float gust = sin(TIME * 2.2 + wp.x * 0.45 + wp.z * 0.35) * 0.11 + sin(TIME * 4.0 + wp.x * 1.1) * 0.035;
	VERTEX.x += gust * v_tip * v_tip;
	VERTEX.z += gust * 0.55 * v_tip * v_tip;
}

void fragment() {
	vec4 tx = texture(u_tex, UV);
	if (tx.a < 0.35) {
		discard;
	}
	vec3 tint = mix(u_base_color, u_mid_color, smoothstep(0.0, 0.55, v_tip));
	tint = mix(tint, u_tip_color, smoothstep(0.50, 1.0, v_tip));
	// Blend crisp hand-painted blade shading with biome tint
	ALBEDO = mix(tx.rgb, tx.rgb * tint * 2.1, 0.55);
	ROUGHNESS = 0.82;
}
