shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_opaque;
// 2.5D Ultra Skeletal Puppet Shader — crisp Nano Banana full-body PNG cutout with anime rim highlight,
// gentle robe/hair wind sway, custom tinting, and crisp hit-flash (ZERO whiteout, ZERO holes in dark robes!)

uniform sampler2D u_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 u_rim_color : source_color = vec4(0.0, 0.85, 1.0, 1.0);
uniform vec4 u_tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float u_tint_mix : hint_range(0.0, 0.45) = 0.0;
uniform float u_rim_strength : hint_range(0.0, 1.5) = 0.55;
uniform float u_hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float u_wind_amp : hint_range(0.0, 0.08) = 0.022;
uniform float u_alpha : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	// Subtle live silk-robe & hair edge flutter without detaching feet (UV.y = 1.0 is feet -> pinned!)
	float flank = smoothstep(0.18, 0.48, abs(UV.x - 0.5));
	float foot_pin = 1.0 - smoothstep(0.84, 1.0, UV.y);
	float sway = sin(TIME * 3.4 + UV.y * 5.2 + UV.x * 3.1) * u_wind_amp * flank * foot_pin;
	VERTEX.x += sway;
	VERTEX.z += cos(TIME * 2.8 + UV.y * 4.5) * u_wind_amp * 0.65 * flank * foot_pin;
}

void fragment() {
	vec4 tex = texture(u_tex, UV);
	float a = tex.a * u_alpha;
	if (a < 0.14) {
		discard;
	}
	// Detect alpha silhouette border by sampling 4 tiny UV offsets for crisp anime rim-light!
	vec2 px = vec2(0.0045, 0.0045);
	float a_min = min(
		min(texture(u_tex, UV + vec2(px.x, 0.0)).a, texture(u_tex, UV - vec2(px.x, 0.0)).a),
		min(texture(u_tex, UV + vec2(0.0, px.y)).a, texture(u_tex, UV - vec2(0.0, px.y)).a)
	);
	float rim_edge = clamp((a - a_min) * 1.8, 0.0, 1.0);

	// Slight vibrant anime contrast boost + optional player appearance tint
	vec3 col = tex.rgb;
	col = mix(col, col * u_tint_color.rgb * 1.35, u_tint_mix);
	// Dark ink outer pixel + vibrant rim highlight right inside edge
	col = mix(col, u_rim_color.rgb * 1.15, rim_edge * u_rim_strength);
	col = mix(col, vec3(1.0, 0.92, 0.88), u_hit_flash * 0.72);

	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
