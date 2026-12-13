shader_type sky;

// One sky shared by Thiên Giới and Ma Giới. Ma Giới always lies along +X, so
// the sky splits by azimuth: azure and gold over the celestial continent,
// purple storm and the blood moon over the demon one. realm_side moves the
// seam so the zone you stand in owns most of the dome.

uniform float realm_side = 0.0;
uniform vec3 sun_dir = vec3(-0.58, 0.55, 0.60);
uniform vec3 moon_dir = vec3(0.80, 0.34, -0.50);
uniform float flash = 0.0;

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

vec3 celestial_sky(vec3 d, vec2 sp, bool detail, float sky_time) {
	float up = d.y;
	float hz = pow(clamp(1.0 - max(up, 0.0), 0.0, 1.0), 4.0);
	vec3 col = mix(vec3(0.50, 0.72, 0.96), vec3(0.15, 0.37, 0.80), smoothstep(0.05, 0.85, up));
	col = mix(col, vec3(1.00, 0.88, 0.68), hz * 0.9);
	float sd = max(dot(d, normalize(sun_dir)), 0.0);
	col += vec3(1.0, 0.80, 0.48) * (pow(sd, 5.0) * 0.38 + pow(sd, 48.0) * 0.9);
	col += vec3(1.0, 0.96, 0.86) * smoothstep(0.99955, 0.9998, sd) * 22.0;
	if (!detail) {
		return col;
	}
	// Towering cumulus near the horizon, lit gold from the sun side.
	vec2 q = sp * 0.85 + vec2(sky_time * 0.0025, 0.0);
	float c = fbm(q + fbm(q * 0.6) * 0.9);
	float band = smoothstep(-0.03, 0.10, up) * (1.0 - smoothstep(0.30, 0.62, up));
	float cover = smoothstep(0.46, 0.72, c) * band;
	float lit = clamp(0.55 + (c - fbm(q + normalize(sun_dir).xz * 0.06)) * 6.0, 0.0, 1.0);
	vec3 cloud = mix(vec3(0.70, 0.74, 0.86), vec3(1.0, 0.97, 0.90), lit);
	cloud += vec3(1.0, 0.72, 0.36) * pow(sd, 4.0) * 0.55;
	col = mix(col, cloud, cover);
	// Thin high cirrus.
	float ci = fbm(vec2(sp.x * 0.5, sp.y * 2.2) + vec2(sky_time * 0.004, 0.0));
	col = mix(col, vec3(1.0, 0.98, 0.94), smoothstep(0.55, 0.85, ci) * smoothstep(0.15, 0.5, up) * 0.35);
	return col;
}

vec3 demon_sky(vec3 d, vec2 sp, bool detail, float sky_time) {
	float up = d.y;
	float hz = pow(clamp(1.0 - max(up, 0.0), 0.0, 1.0), 3.0);
	vec3 col = mix(vec3(0.20, 0.05, 0.15), vec3(0.04, 0.015, 0.07), smoothstep(0.0, 0.75, up));
	col = mix(col, vec3(0.52, 0.09, 0.06), hz * 0.85);
	vec3 md = normalize(moon_dir);
	float m = dot(d, md);
	col += vec3(0.9, 0.12, 0.06) * (pow(max(m, 0.0), 14.0) * 0.5 + pow(max(m, 0.0), 160.0) * 1.2);
	if (!detail) {
		return col;
	}
	// Swirling storm deck, purple above and lava-lit from beneath.
	vec2 q = sp * 1.5 + vec2(sky_time * 0.008, -sky_time * 0.005);
	float st = fbm(q + fbm(q * 0.55 + sky_time * 0.003) * 1.6);
	vec3 storm = mix(vec3(0.07, 0.03, 0.10), vec3(0.34, 0.18, 0.40), smoothstep(0.3, 0.8, st));
	storm += vec3(1.0, 0.20, 0.06) * pow(1.0 - clamp(up * 2.5, 0.0, 1.0), 2.0) * st * 0.34;
	storm += vec3(0.62, 0.52, 1.0) * flash * smoothstep(0.45, 0.8, st) * 1.6;
	col = mix(col, storm, smoothstep(0.32, 0.62, st) * smoothstep(-0.05, 0.12, up) * 0.92);
	// Blood moon with dark maria and a corona that bleeds into the clouds.
	vec3 right = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
	vec3 upv = cross(right, md);
	vec2 muv = vec2(dot(d, right), dot(d, upv)) / 0.085;
	float disc = smoothstep(1.0, 0.97, length(muv)) * step(0.0, m);
	float maria = fbm(muv * 2.4 + 3.0);
	vec3 moon = mix(vec3(2.4, 0.32, 0.14), vec3(0.75, 0.06, 0.04), smoothstep(0.45, 0.7, maria));
	moon *= 0.75 + 0.25 * (1.0 - length(muv));
	col = mix(col, moon, disc);
	return col;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec2 sp = d.xz / (abs(d.y) + 0.22);
	vec2 flat_dir = normalize(d.xz + vec2(1e-5));
	bool detail = !AT_CUBEMAP_PASS;
	float centre = mix(0.40, -0.40, realm_side);
	float warp = detail ? (fbm(sp * 0.6 + vec2(0.0, TIME * 0.003)) - 0.5) * 0.8 : 0.0;
	float demon = smoothstep(centre - 0.26, centre + 0.26, flat_dir.x + warp);
	// Seen from Ma Giới the far heaven is dimmed so it reads as distant light,
	// not a wall of bloom.
	vec3 col = mix(celestial_sky(d, sp, detail, TIME) * mix(1.0, 0.5, realm_side), demon_sky(d, sp, detail, TIME), demon);
	// Bright seam over the vortex between the realms.
	col += vec3(1.0, 0.82, 0.62) * pow(max(flat_dir.x * (1.0 - 2.0 * realm_side), 0.0), 24.0)
		* smoothstep(-0.05, 0.25, d.y) * (1.0 - smoothstep(0.25, 0.7, d.y)) * 0.35;
	vec3 below = mix(vec3(0.90, 0.88, 0.84), vec3(0.14, 0.05, 0.09), demon);
	col = mix(col, below, smoothstep(0.0, -0.06, d.y));
	COLOR = col;
}
