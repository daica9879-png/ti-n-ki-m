shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// HH3D Air-Step Lotus Spatial Ripple spawned beneath each boot during Đạp Không Bộ Hành
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 primary_col : source_color = vec4(0.42, 0.96, 0.92, 1.0);
uniform vec4 gold_col : source_color = vec4(1.0, 0.88, 0.48, 1.0);
uniform float hdr_intensity : hint_range(0.5, 4.0) = 2.1;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	// Expanding outer spatial ripple ring
	float target_r = mix(0.18, 0.92, pow(progress, 0.72));
	float outer_w = mix(0.08, 0.025, progress);
	float outer_ring = smoothstep(outer_w, 0.0, abs(r - target_r));

	// Delicate 8-petal lotus silhouette blooming near center
	float petal_r = mix(0.16, 0.56, pow(progress, 0.8)) * (0.82 + 0.18 * cos(ang * 8.0 + progress * 1.4));
	float lotus_edge = smoothstep(0.045, 0.008, abs(r - petal_r));
	float inner_glow = smoothstep(petal_r, 0.0, r) * (1.0 - progress) * 0.45;

	// Subtle secondary echo ring trailing behind
	float echo_r = max(0.05, target_r - 0.16);
	float echo_ring = smoothstep(0.028, 0.0, abs(r - echo_r)) * 0.55;

	float fade = (1.0 - smoothstep(0.45, 1.0, progress)) * smoothstep(0.0, 0.08, progress);
	float mask = clamp(outer_ring + lotus_edge * 0.9 + echo_ring + inner_glow, 0.0, 1.0);
	float a = mask * fade * smoothstep(1.0, 0.92, r);

	vec3 col = mix(primary_col.rgb, gold_col.rgb, clamp(lotus_edge + inner_glow * 1.2, 0.0, 1.0));
	ALBEDO = col * hdr_intensity * a;
	ALPHA = a;
}
