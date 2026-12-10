shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_opaque;
// 2.5D 8-Direction Codex-to-2D-Sprites Playback Shader
// Crisp transparent RGBA atlas lookup (S, SE, E, NE, N, NW, W, SW) + subtle idle breathing + appearance tint + hit-flash!

uniform sampler2D u_sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 u_region = vec4(0.0, 0.0, 0.125, 0.125); // (u0, v0, du, dv)
uniform vec4 u_tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float u_tint_mix : hint_range(0.0, 0.45) = 0.0;
uniform float u_hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float u_breath_amp : hint_range(0.0, 0.04) = 0.014;
uniform float u_alpha : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	// Ground-pinned subtle anime breathing (foot at UV.y = 1.0 stays completely locked to floor!)
	float foot_pin = 1.0 - smoothstep(0.84, 1.0, UV.y);
	float breath = sin(TIME * 3.1) * u_breath_amp * foot_pin;
	VERTEX.y += breath * 1.4;
	VERTEX.x *= (1.0 - breath * 0.45);
}

void fragment() {
	vec2 uv = u_region.xy + UV * u_region.zw;
	vec4 tex = texture(u_sheet, uv);
	float a = tex.a * u_alpha;
	if (a < 0.12) {
		discard;
	}
	vec3 col = tex.rgb;
	col = mix(col, col * u_tint_color.rgb * 1.25, u_tint_mix);
	col = mix(col, vec3(1.0, 0.92, 0.88), u_hit_flash * 0.72);
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
