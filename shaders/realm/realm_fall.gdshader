shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Falls pouring off the island rims into the cloud sea: water in Thiên Giới,
// molten rock in Ma Giới (lava = 1, colours above 1.0 so the glow pass blooms).
// UV.y runs from the lip (0) to where the fall dissolves into cloud (1).

uniform float lava = 0.0;
uniform vec3 hot_col = vec3(0.92, 0.98, 1.0);
uniform vec3 body_col = vec3(0.46, 0.76, 0.86);
uniform float speed = 1.7;
uniform float length_m = 80.0;
uniform float width_m = 14.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	float y = UV.y * length_m;
	float x = (UV.x - 0.5) * width_m;
	float t = TIME * speed;
	// Streaks stretch as the fall accelerates.
	float stretch = 0.10 / (1.0 + UV.y * 2.0);
	float s1 = value_noise(vec2(x * 1.1, y * stretch * 1.0 - t * 1.0));
	float s2 = value_noise(vec2(x * 2.3 + 7.0, y * stretch * 2.2 - t * 1.6));
	float s3 = value_noise(vec2(x * 4.7 - 3.0, y * stretch * 4.0 - t * 2.4));
	float streak = s1 * 0.5 + s2 * 0.35 + s3 * 0.25;

	float ragged = (value_noise(vec2(y * 0.08 - t * 0.5, 1.7)) - 0.5) * 0.22;
	float edge = 1.0 - smoothstep(0.30, 0.5, abs(UV.x - 0.5) + ragged);
	float fade_top = smoothstep(0.0, 0.025, UV.y);
	float fade_bot = 1.0 - smoothstep(0.55, 1.0, UV.y);
	float spray = smoothstep(0.35, 1.0, UV.y);

	vec3 col;
	float a;
	if (lava > 0.5) {
		float heat = smoothstep(0.35, 0.8, streak);
		col = mix(vec3(0.22, 0.03, 0.01), hot_col, heat);
		col *= 1.0 - UV.y * 0.55;
		a = (0.75 + 0.25 * heat) * edge * fade_top * fade_bot;
	} else {
		float foam = smoothstep(0.42, 0.85, streak + spray * 0.25);
		col = mix(body_col, hot_col, foam);
		a = clamp(smoothstep(0.28, 0.75, streak) * 0.85 + spray * 0.25, 0.0, 0.92) * edge * fade_top * fade_bot;
	}
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
