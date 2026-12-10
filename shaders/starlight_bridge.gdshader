shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Translucent Celestial Starlight Bridge (Tinh Quang Kiều) connecting Outer-Space Continents!
uniform vec3 bridge_core : source_color = vec3(0.38, 0.82, 1.0);
uniform vec3 bridge_edge : source_color = vec3(0.95, 0.78, 0.38);
uniform float flow_speed = 0.42;

void fragment() {
	float edge_d = abs(UV.x * 2.0 - 1.0);
	float rail = exp(-pow((edge_d - 0.86) * 14.0, 2.0));
	float center_stream = (1.0 - smoothstep(0.0, 0.82, edge_d));
	float flow1 = sin(UV.y * 26.0 - TIME * flow_speed * 8.0 + sin(UV.x * 9.0) * 1.4) * 0.5 + 0.5;
	float flow2 = sin(UV.y * 44.0 + TIME * flow_speed * 5.0) * 0.5 + 0.5;
	// Glowing stepping stone runes spaced evenly along the bridge length
	float step_rune = exp(-pow(fract(UV.y * 12.0) - 0.5, 2.0) * 60.0) * smoothstep(0.65, 0.20, edge_d);
	float end_fade = smoothstep(0.0, 0.06, UV.y) * (1.0 - smoothstep(0.94, 1.0, UV.y));

	vec3 col = mix(bridge_core, bridge_edge, clamp(rail + step_rune * 0.65, 0.0, 1.0));
	float alpha = clamp((center_stream * (0.20 + 0.25 * flow1 * flow2) + rail * 0.85 + step_rune * 0.55) * end_fade, 0.0, 0.88);
	ALBEDO = col * 1.65;
	ALPHA = alpha;
}
