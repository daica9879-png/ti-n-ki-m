shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Sea of clouds under the floating continents (puff = 0) and the soft cloud
// banks that collar each island (puff = 1). One sea spans both realms: the
// sunlit palette (lit/shade/glow) holds on the Thiên Giới side and the
// lava-lit storm palette (*_b) on the Ma Giới side, which is always +X of
// seam_x. Soft-faded where it meets rock, so stalactites sink into it.

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 lit_col : source_color = vec3(0.92, 0.91, 0.89);
uniform vec3 shade_col : source_color = vec3(0.52, 0.59, 0.76);
uniform vec3 glow_col = vec3(0.0);
uniform vec3 lit_b : source_color = vec3(0.21, 0.12, 0.17);
uniform vec3 shade_b : source_color = vec3(0.07, 0.035, 0.07);
uniform vec3 glow_b = vec3(1.3, 0.24, 0.06);
uniform float seam_x = 850.0;
uniform float seam_width = 260.0;
uniform vec3 sun_dir = vec3(-0.58, 0.55, 0.60);
uniform float puff = 0.0;
uniform float opacity = 1.0;
uniform float scale = 0.0045;
uniform float drift = 1.0;
uniform float soft_distance = 14.0;

varying vec3 world_pos;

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * value_noise(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return v;
}

uniform float billboard = 0.0;

void vertex() {
	if (billboard > 0.5) {
		// Puffs that always face the camera, for clouds drifting between islands.
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
				vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		world_pos = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	} else {
		world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
}

void fragment() {
	vec2 p = (puff > 0.5 ? (UV - 0.5) * 3.0 + world_pos.xz * 0.002 : world_pos.xz * scale);
	vec2 flow = vec2(TIME * 0.010, TIME * 0.004) * drift;
	float c = fbm(p + flow + fbm(p * 0.45 - flow) * 0.9);
	vec2 to_sun = normalize(sun_dir.xz + vec2(1e-4)) * 0.05;
	float c_sun = fbm(p + flow + to_sun + fbm((p + to_sun) * 0.45 - flow) * 0.9);
	float lit = clamp(0.55 + (c - c_sun) * 7.0, 0.0, 1.0);
	float demon = smoothstep(seam_x - seam_width, seam_x + seam_width, world_pos.x + (c - 0.5) * seam_width);
	vec3 lit_c = mix(lit_col, lit_b, demon);
	vec3 shade_c = mix(shade_col, shade_b, demon);
	vec3 glow_c = mix(glow_col, glow_b, demon);
	vec3 col = mix(shade_c, lit_c, smoothstep(0.36, 0.86, c * 0.75 + lit * 0.4));
	col += glow_c * pow(clamp(1.0 - c * 1.35, 0.0, 1.0), 2.5);

	float a = opacity;
	if (puff > 0.5) {
		float r = length(UV - 0.5) * 2.0;
		a *= smoothstep(1.0, 0.35, r + (c - 0.5) * 0.7) * smoothstep(0.25, 0.55, c);
	} else {
		a *= mix(0.82, 1.0, smoothstep(0.3, 0.7, c));
	}

	float z = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec3 clip = vec3(SCREEN_UV * 2.0 - 1.0, OUTPUT_IS_SRGB ? z * 2.0 - 1.0 : z);
	vec4 scene = INV_PROJECTION_MATRIX * vec4(clip, 1.0);
	float gap = VERTEX.z - scene.z / max(scene.w, 1e-5);
	a *= clamp(gap / soft_distance, 0.0, 1.0);

	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
