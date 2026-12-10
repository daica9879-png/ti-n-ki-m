shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_opaque;
// Monumental Xianxia Star-Gate Portal Vortex Shader (Dual-tone swirling cosmic energy, crisp rim, ZERO whiteout!)

uniform vec4 u_outer_color : source_color = vec4(0.18, 0.72, 1.0, 1.0);
uniform vec4 u_inner_color : source_color = vec4(0.95, 0.85, 0.45, 1.0);
uniform vec4 u_core_ink : source_color = vec4(0.05, 0.04, 0.14, 1.0);
uniform float u_speed : hint_range(0.2, 4.0) = 1.45;
uniform float u_alpha : hint_range(0.0, 1.0) = 0.94;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float ang = atan(p.y, p.x);
	float t = TIME * u_speed;

	// Counter-rotating cosmic spiral arms + radial ripples
	float swirl1 = sin(ang * 4.0 - r * 11.0 + t * 2.8);
	float swirl2 = cos(ang * 6.0 + r * 8.5 - t * 1.9);
	float vortex = clamp((swirl1 * 0.55 + swirl2 * 0.45) * 0.5 + 0.5, 0.0, 1.0);

	// Crisp glowing portal rim + dark abyssal center + sparkling runes
	float rim = smoothstep(0.68, 0.93, r) * (1.0 - smoothstep(0.94, 1.0, r));
	float inner_ring = smoothstep(0.22, 0.36, r) * (1.0 - smoothstep(0.42, 0.58, r));
	float core_dark = 1.0 - smoothstep(0.0, 0.42, r);

	vec2 sp = p * 5.5 + vec2(cos(t * 0.45), sin(t * 0.45));
	vec2 scell = floor(sp);
	vec2 sf = fract(sp) - 0.5;
	float dot_mask = smoothstep(0.24, 0.03, length(sf));
	float spark = step(0.82, hash21(scell)) * dot_mask * (0.45 + 0.55 * sin(t * 5.5 + scell.x * 3.1));

	vec3 col = mix(u_core_ink.rgb, u_outer_color.rgb, clamp(vortex * 0.85 + r * 0.45, 0.0, 1.0));
	col = mix(col, u_inner_color.rgb, clamp(inner_ring * vortex * 0.72 + rim * 0.85 + spark * 0.65, 0.0, 1.0));
	col = mix(col, u_core_ink.rgb * 1.4, core_dark * 0.68);

	float edge_alpha = 1.0 - smoothstep(0.90, 1.0, r);
	ALBEDO = col * 1.18;
	ALPHA = clamp(edge_alpha * u_alpha * (0.82 + rim * 0.18), 0.0, 1.0);
}
