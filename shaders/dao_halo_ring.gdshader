shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Majestic Dao Halo rotating slowly behind high-realm Elders (Thông Huyền / Vấn Đạo)
uniform vec4 gold_col : source_color = vec4(1.0, 0.86, 0.42, 1.0);
uniform vec4 jade_col : source_color = vec4(0.38, 0.96, 1.0, 1.0);
uniform float hdr_intensity : hint_range(0.5, 4.0) = 2.0;
uniform float alpha_scale : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	float outer = smoothstep(0.032, 0.006, abs(r - 0.86));
	float mid = smoothstep(0.022, 0.005, abs(r - 0.68));
	float runes = step(0.35, sin(ang * 12.0 + TIME * 1.1)) * smoothstep(0.05, 0.01, abs(r - 0.77));
	float rays = pow(max(0.0, cos(ang * 8.0 - TIME * 0.6)), 8.0) * smoothstep(0.86, 0.42, r) * smoothstep(0.28, 0.55, r);

	float mask = clamp(outer + mid * 0.75 + runes * 0.8 + rays * 0.55, 0.0, 1.0) * smoothstep(1.0, 0.92, r);
	vec3 col = mix(gold_col.rgb, jade_col.rgb, smoothstep(0.60, 0.84, r) * 0.45);
	float a = mask * alpha_scale;

	ALBEDO = col * hdr_intensity * a;
	ALPHA = a;
}
