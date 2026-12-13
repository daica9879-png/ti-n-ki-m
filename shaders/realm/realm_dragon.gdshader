shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Scaled hide of the realm dragons: overlapping scale rows from the mesh UVs,
// a metallic sheen on each scale, a belly tone underneath and a rim glow
// (gold in Thiên Giới, ember red on the Ma Giới bone dragon).

uniform vec3 scale_col : source_color = vec3(0.95, 0.68, 0.22);
uniform vec3 belly_col : source_color = vec3(1.0, 0.90, 0.62);
uniform vec3 rim_col = vec3(1.6, 1.0, 0.35);
uniform vec3 seam_col = vec3(0.0);
uniform float metal = 0.75;
uniform float rows = 14.0;

varying float up_dot;

void vertex() {
	up_dot = NORMAL.y;
}

void fragment() {
	vec2 p = UV * vec2(rows, rows * 0.5);
	p.x += floor(p.y) * 0.5;
	vec2 f = fract(p) - vec2(0.5, 0.15);
	float d = length(f * vec2(1.0, 1.4));
	float scale_shape = 1.0 - smoothstep(0.2, 0.55, d);
	// Only the thin gaps between scales glow, and only where a slow pulse
	// passes, so lava seams flicker along the hide instead of striping it.
	float gap = smoothstep(0.46, 0.56, d) * (1.0 - smoothstep(0.62, 0.74, d));
	float pulse = 0.35 + 0.65 * smoothstep(0.2, 0.9, sin(UV.y * 9.0 + UV.x * 5.0 - TIME * 1.3) * 0.5 + 0.5);
	float seam = gap * pulse;
	vec3 base = mix(belly_col, scale_col, smoothstep(-0.55, 0.1, up_dot));
	base *= 0.72 + 0.38 * scale_shape;
	ALBEDO = base;
	METALLIC = metal;
	ROUGHNESS = mix(0.55, 0.28, scale_shape);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = rim_col * rim * 0.8 + seam_col * seam;
}
