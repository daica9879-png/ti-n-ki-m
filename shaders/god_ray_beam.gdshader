shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Volumetric Sunbeam / God-Ray Shaft (Tia Nắng Xuyên Rừng Trúc & Sơn Môn)
uniform vec3 beam_color : source_color = vec3(1.0, 0.90, 0.66);
uniform float intensity = 0.26;
uniform float shimmer_speed = 0.35;

void fragment() {
	// Soft fade along length (top bright -> bottom dissipating softly) and across width
	float y_fade = smoothstep(0.0, 0.16, UV.y) * pow(1.0 - UV.y, 1.45);
	float x_fade = pow(sin(UV.x * PI), 1.8);
	// Subtle internal dust-ray striations
	float ray1 = sin(UV.x * 18.0 + TIME * shimmer_speed) * 0.5 + 0.5;
	float ray2 = sin(UV.x * 31.0 - TIME * shimmer_speed * 0.6 + UV.y * 4.0) * 0.5 + 0.5;
	float streaks = 0.55 + 0.45 * (ray1 * 0.6 + ray2 * 0.4);
	// View-angle fade so ray never looks sharp when seen edge-on
	float view_soft = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.65);

	float alpha = clamp(y_fade * x_fade * streaks * view_soft * intensity, 0.0, 0.65);
	ALBEDO = beam_color * 1.45;
	ALPHA = alpha;
}
