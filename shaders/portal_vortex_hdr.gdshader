shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 core_color : source_color = vec4(0.28, 0.86, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.62, 0.34, 1.0, 1.0);
uniform float hdr_strength = 1.45;
uniform float spin_speed = 1.55;

varying vec2 disc_position;

void vertex() {
	disc_position = normalize(VERTEX).xy;
}

void fragment() {
	vec2 p = disc_position;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float ang = atan(p.y, p.x);
	float t = TIME * spin_speed;

	// Crisp swirling celestial spiral arms & ancient concentric rune rings (no whiteout!)
	float spiral1 = pow(sin(ang * 5.0 - r * 14.0 + t * 2.4) * 0.5 + 0.5, 1.8);
	float spiral2 = pow(sin(ang * 8.0 + r * 18.0 - t * 1.8) * 0.5 + 0.5, 2.2);
	float ring_outer = exp(-pow((r - 0.88) * 18.0, 2.0));
	float ring_mid = exp(-pow((r - 0.54) * 20.0, 2.0)) * (0.35 + 0.65 * sin(ang * 8.0 + t * 1.5));
	float void_eye = smoothstep(0.06, 0.34, r); // Deep mystic void center so spiral detail reads crisply!
	float core_pin = exp(-r * r * 14.0) * 0.32;

	float edge_fade = smoothstep(1.0, 0.72, r);
	float vortex = (spiral1 * 0.62 + spiral2 * 0.45) * void_eye * edge_fade;

	vec3 deep_space = rim_color.rgb * 0.25;
	vec3 col = mix(deep_space, mix(core_color.rgb, rim_color.rgb, clamp(r * 1.1, 0.0, 1.0)), clamp(vortex + ring_mid * 0.6, 0.0, 1.0));
	col += mix(core_color.rgb, vec3(1.0, 0.96, 0.86), 0.55) * (ring_outer * 0.78 + core_pin);

	float alpha = clamp((0.30 * edge_fade + vortex * 0.78 + ring_outer * 0.92 + ring_mid * 0.55) * edge_fade, 0.0, 0.94);
	ALBEDO = col * hdr_strength;
	ALPHA = alpha;
}
