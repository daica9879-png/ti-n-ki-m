shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Fluttering Xianxia Sect Prayer Banner & Silk Ribbon Shader
uniform vec3 cloth_color : source_color = vec3(0.76, 0.14, 0.14);
uniform vec3 gold_trim : source_color = vec3(0.95, 0.78, 0.30);
uniform float wind_speed = 3.2;
uniform float wave_amp = 0.22;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// UV.y = 0 is pinned at top crossbar; UV.y = 1 whips freely in the wind!
	float free_w = UV.y * UV.y;
	float w1 = sin(TIME * wind_speed - UV.y * 5.2 + wp.x * 0.3) * wave_amp * free_w;
	float w2 = cos(TIME * wind_speed * 1.7 - UV.y * 8.5 + wp.z * 0.4) * (wave_amp * 0.35) * free_w;
	VERTEX.z += w1 + w2;
	VERTEX.x += w2 * 0.4;
}

void fragment() {
	float border = step(0.88, max(abs(UV.x * 2.0 - 1.0), abs(UV.y * 2.0 - 1.0)));
	// Decorative central golden Xianxia diamond emblem
	vec2 c = (UV - vec2(0.5, 0.45)) * vec2(1.0, 1.6);
	float diamond = 1.0 - smoothstep(0.18, 0.22, abs(c.x) + abs(c.y));
	float inner_d = 1.0 - smoothstep(0.10, 0.13, abs(c.x) + abs(c.y));
	float emblem = clamp(diamond - inner_d, 0.0, 1.0);
	// Swallow-tail V-notch cut at bottom of banner!
	if (UV.y > 0.84 && abs(UV.x - 0.5) < (UV.y - 0.84) * 2.4) {
		discard;
	}
	vec3 col = mix(cloth_color, gold_trim, clamp(border + emblem, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 0.55;
	METALLIC = clamp(border + emblem, 0.0, 1.0) * 0.65;
	BACKLIGHT = col * 0.35;
}
