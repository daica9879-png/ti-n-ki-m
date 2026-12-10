shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// 3D Spatial Rift Tear (Không Gian Liệt Phùng) for Súc Địa Thành Thốn / Nhất Bộ Thiên Lý
uniform float open_amount : hint_range(0.0, 1.0) = 1.0;
uniform vec3 void_core_col : source_color = vec3(0.03, 0.02, 0.12);
uniform vec3 rift_edge_col : source_color = vec3(0.45, 0.72, 1.0);
uniform vec3 rift_gold_col : source_color = vec3(1.0, 0.85, 0.42);
uniform float hdr_intensity : hint_range(1.0, 5.0) = 3.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// Vertical almond/slash rift shape that widens with open_amount
	float w = max(0.03, 0.36 * open_amount);
	float jagged = sin(p.y * 18.0 + TIME * 9.0) * 0.035 + sin(p.y * 34.0 - TIME * 13.0) * 0.018;
	float dist = length(vec2((p.x + jagged) / w, p.y / 0.88));

	float inside = 1.0 - smoothstep(0.68, 0.95, dist);
	float rim = smoothstep(0.28, 0.0, abs(dist - 0.88));
	float outer_glow = smoothstep(1.45, 0.85, dist) * (1.0 - inside) * 0.65;

	// Shimmering distant starlight inside the torn void
	float star = step(0.975, hash21(floor((p + vec2(0.0, TIME * 0.25)) * 28.0))) * inside;
	vec3 core = void_core_col + vec3(0.75, 0.88, 1.0) * star * 2.4;

	float gold_pulse = 0.5 + 0.5 * sin(p.y * 12.0 - TIME * 8.0);
	vec3 edge = mix(rift_edge_col, rift_gold_col, gold_pulse * 0.55) * hdr_intensity;

	vec3 col = mix(core, edge, clamp(rim + outer_glow * 0.8, 0.0, 1.0));
	float alpha = clamp((inside * 0.94 + rim + outer_glow) * smoothstep(0.0, 0.15, open_amount), 0.0, 1.0);

	ALBEDO = col;
	ALPHA = alpha;
}
