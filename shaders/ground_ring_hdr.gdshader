shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 ring_color : source_color = vec4(0.35, 0.92, 1.0, 1.0);
uniform float hdr_intensity : hint_range(0.5, 4.0) = 1.8;
uniform float alpha_scale : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	float outer_ring = smoothstep(0.055, 0.012, abs(r - 0.82));
	float inner_ring = smoothstep(0.04, 0.01, abs(r - 0.50));
	float dashes = step(0.15, sin(ang * 8.0 + TIME * 3.2));
	float inner_dashes = step(-0.2, sin(ang * 4.0 - TIME * 2.4));
	float center_dot = smoothstep(0.16, 0.04, r) * 0.65;

	float mask = outer_ring * (0.45 + 0.55 * dashes) + inner_ring * (0.35 + 0.65 * inner_dashes) + center_dot;
	mask *= smoothstep(1.0, 0.88, r);
	float a = clamp(mask * alpha_scale, 0.0, 1.0);

	ALBEDO = ring_color.rgb * hdr_intensity;
	ALPHA = a;
}
