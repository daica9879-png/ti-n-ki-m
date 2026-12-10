shader_type sky;

uniform vec3 u_top_color : source_color = vec3(0.055, 0.133, 0.266);
uniform vec3 u_horizon_color : source_color = vec3(0.29, 0.53, 0.70);
uniform vec3 u_moon_color : source_color = vec3(1.0, 0.91, 0.68);
uniform vec3 u_distort_color : source_color = vec3(1.0, 0.16, 0.33);
uniform float u_distort_mix : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y, 0.0, 1.0);
	vec3 col = mix(u_horizon_color, u_top_color, pow(h, 0.62));

	// Drifting Xianxia spirit clouds near horizon
	float cloud_uv = atan(dir.z, dir.x) * 2.5 + TIME * 0.035;
	float cloud = sin(cloud_uv * 2.0 + dir.y * 8.0) * cos(cloud_uv * 1.3 - TIME * 0.02);
	float cloud_band = smoothstep(0.02, 0.32, h) * (1.0 - smoothstep(0.35, 0.68, h));
	col += u_horizon_color * max(0.0, cloud) * cloud_band * 0.28;

	// Twinkling stars in upper dome
	vec2 star_cell = floor(dir.xz / max(0.15, dir.y) * 38.0);
	float star_rnd = hash21(star_cell);
	if (star_rnd > 0.992 && h > 0.18) {
		float tw = 0.55 + 0.45 * sin(TIME * 3.0 + star_rnd * 90.0);
		col += vec3(0.95, 0.97, 1.0) * tw * smoothstep(0.18, 0.5, h);
	}

	// Giant Immortal Moon / Blood Moon
	vec3 moon_dir = normalize(vec3(0.32, 0.44, -0.84));
	float md = dot(dir, moon_dir);
	float disc = smoothstep(0.9945, 0.9975, md);
	float halo = pow(max(0.0, md), 28.0) * 0.45;
	col += u_moon_color * (disc * 1.6 + halo);

	// Space distortion takeover (Ý Cảnh / Ultimate / Độ Kiếp / Đại Năng)
	if (u_distort_mix > 0.001) {
		float ripple = 0.5 + 0.5 * sin(atan(dir.z, dir.x) * 8.0 + h * 18.0 - TIME * 4.0);
		vec3 dcol = mix(u_distort_color * 0.25, u_distort_color * 0.85, ripple * 0.45 + (1.0 - h) * 0.55);
		col = mix(col, dcol, clamp(u_distort_mix * 0.78, 0.0, 0.88));
	}

	COLOR = col;
}
