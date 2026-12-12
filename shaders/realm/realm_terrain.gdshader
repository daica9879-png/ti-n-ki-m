shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Surfaces of the floating continents. World-space triplanar, so it dresses the
// generated islands, the imported TallRock meshes and the procedural fortress
// alike.
//   mode 0: island: meadow / ash on top, layered rock on cliffs and undersides
//   mode 1: bare rock with moss or ash settling on up-facing ledges
//   mode 2: dressed stone (marble terraces, black fortress masonry)
// Ma Giới (demon = 1) threads glowing lava veins through everything; Thiên
// Giới keeps a faint gold spirit vein on the undersides.

uniform float demon = 0.0;
uniform int mode = 0;
uniform bool face_normals = false;

// Sampled raw with their sRGB means, as in arch_surface, so the detail ratio is
// the same on Forward+ and Compatibility.
uniform sampler2D ground_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 ground_mean = vec3(0.5);
uniform sampler2D ground_nrm : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform sampler2D rock_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 rock_mean = vec3(0.5);
uniform sampler2D rock_nrm : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform sampler2D stone_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 stone_mean = vec3(0.5);

uniform vec4 top_a : source_color = vec4(0.30, 0.50, 0.16, 1.0);
uniform vec4 top_b : source_color = vec4(0.55, 0.64, 0.24, 1.0);
uniform vec4 rock_a : source_color = vec4(0.80, 0.74, 0.64, 1.0);
uniform vec4 rock_b : source_color = vec4(0.55, 0.49, 0.43, 1.0);
uniform vec4 stone_col : source_color = vec4(0.93, 0.91, 0.87, 1.0);
uniform vec3 vein_col = vec3(5.5, 1.3, 0.22);
uniform float vein_amount = 1.0;
// The other realm, seen across the void, keeps its own light: self_lit swaps
// this realm's sun for a flat self_light so Thiên Giới stays white-gold from
// Ma Giới and Ma Giới stays black-red from Thiên Giới.
uniform float self_lit = 0.0;
uniform vec3 self_light = vec3(1.0);
uniform float ground_tile = 7.0;
uniform float rock_tile = 11.0;
uniform float stone_tile = 3.2;
uniform float normal_strength = 0.9;

varying vec3 world_pos;
varying vec3 world_nrm;
varying vec4 tag;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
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
	for (int i = 0; i < 4; i++) {
		v += a * value_noise(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return v;
}

// Distance to the nearest Voronoi edge: thin values trace cracks.
float crack_edge(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = hash22(i + g);
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

vec3 unpack_normal(vec4 s, float k) {
	vec2 xy = (s.xy * 2.0 - 1.0) * normal_strength * k;
	return vec3(xy, sqrt(clamp(1.0 - dot(xy, xy), 0.0, 1.0)));
}

vec3 tri_color(sampler2D tex, vec3 p, vec3 w) {
	return texture(tex, p.zy).rgb * w.x + texture(tex, p.xz).rgb * w.y + texture(tex, p.xy).rgb * w.z;
}

vec3 tri_normal(sampler2D tex, vec3 p, vec3 w, vec3 n, float k) {
	vec3 tnx = unpack_normal(texture(tex, p.zy), k);
	vec3 tny = unpack_normal(texture(tex, p.xz), k);
	vec3 tnz = unpack_normal(texture(tex, p.xy), k);
	tnx = vec3(tnx.xy + n.zy, abs(tnx.z) * n.x);
	tny = vec3(tny.xy + n.xz, abs(tny.z) * n.y);
	tnz = vec3(tnz.xy + n.xy, abs(tnz.z) * n.z);
	return normalize(tnx.zyx * w.x + tny.xzy * w.y + tnz.xyz * w.z);
}

float detail_ratio(vec3 c, vec3 mean) {
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
	return lum / max(dot(mean, vec3(0.2126, 0.7152, 0.0722)), 0.02);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tag = COLOR;
}

void fragment() {
	vec3 n = normalize(world_nrm);
	if (face_normals) {
		vec3 nv = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		if (dot(nv, -VERTEX) < 0.0) {
			nv = -nv;
		}
		n = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	}
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(w.x + w.y + w.z, 1e-4);

	vec3 pr = world_pos / rock_tile;
	float footprint = max(length(dFdx(pr)), length(dFdy(pr))) * 1024.0;
	float near = 1.0 - smoothstep(8.0, 40.0, footprint);

	// Layered rock: strata bands warped by broad noise, darker in the hollows.
	float warp = fbm(world_pos.xz * 0.018) * 5.0;
	float strata = value_noise(vec2(world_pos.y * 0.42 + warp, 4.7));
	strata = mix(strata, value_noise(vec2(world_pos.y * 1.7 + warp * 2.0, 9.1)), 0.35);
	float blotch = fbm(world_pos.xz * 0.05 + world_pos.y * 0.03);
	vec3 rock = mix(rock_b.rgb, rock_a.rgb, smoothstep(0.25, 0.8, strata));
	rock *= 0.8 + 0.4 * blotch;
	float rr = mix(1.0, detail_ratio(tri_color(rock_tex, pr, w), rock_mean), near);
	rock *= pow(clamp(rr, 0.45, 1.7), 2.0);

	vec3 base = rock;
	float rough = 0.86;
	vec3 n_out = tri_normal(rock_nrm, pr, w, n, near);

	// Up-facing cover: meadow / ash on islands, moss or ash on bare rock.
	float topness = smoothstep(0.55, 0.85, n.y);
	if (mode == 0) {
		topness *= tag.g;
	} else if (mode == 1) {
		topness *= smoothstep(0.45, 0.75, fbm(world_pos.xz * 0.35)) * 0.85;
	} else {
		topness = 0.0;
	}
	if (topness > 0.001) {
		vec2 pg = world_pos.xz / ground_tile;
		vec3 gt = texture(ground_tex, pg).rgb;
		float gr = mix(1.0, detail_ratio(gt, ground_mean), near);
		float meadow = fbm(world_pos.xz * 0.025);
		vec3 grass = mix(top_a.rgb, top_b.rgb, smoothstep(0.35, 0.7, meadow));
		grass *= pow(clamp(gr, 0.5, 1.6), 1.6);
		// Wildflowers in Thiên Giới, ember-glints in the ash of Ma Giới.
		vec2 cell = floor(world_pos.xz * 1.4);
		float pick = hash12(cell);
		float dot_r = length(fract(world_pos.xz * 1.4) - 0.5);
		float bloom = step(0.965, pick) * smoothstep(0.22, 0.12, dot_r) * near * (1.0 - demon);
		vec3 petal = mix(vec3(1.0, 0.72, 0.84), vec3(1.0, 0.98, 0.9), step(0.985, pick));
		grass = mix(grass, petal, bloom * smoothstep(0.4, 0.6, meadow));
		base = mix(base, grass, topness);
		rough = mix(rough, 0.95, topness);
		vec3 gn = normalize(vec3(0.0, 1.0, 0.0) + vec3(texture(ground_nrm, pg).x - 0.5, 0.0, texture(ground_nrm, pg).y - 0.5) * normal_strength * near);
		n_out = normalize(mix(n_out, gn, topness));
	}

	if (mode == 2) {
		vec3 ps = world_pos / stone_tile;
		float sr = mix(1.0, detail_ratio(tri_color(stone_tex, ps, w), stone_mean), near);
		base = stone_col.rgb * pow(clamp(sr, 0.6, 1.4), 1.8) * (0.92 + 0.12 * blotch);
		rough = mix(0.55, 0.75, demon);
		n_out = n;
	}

	// Undersides and stalactite tips: darker, cooler, thinning out.
	float under = mode == 0 ? clamp(tag.r, 0.0, 1.0) : 0.0;
	base *= mix(1.0, 0.55, under);

	// Veins: lava in Ma Giới, faint gold spirit veins beneath Thiên Giới.
	vec2 vp = mix(vec2(world_pos.x + world_pos.z, world_pos.y * 1.6), world_pos.xz, w.y) * mix(0.09, 0.06, demon);
	float edge = crack_edge(vp + fbm(vp * 2.0) * 0.6);
	float vein_w = mix(0.03, 0.045, demon) * (0.6 + 0.8 * fbm(world_pos.xz * 0.04));
	float vein = 1.0 - smoothstep(0.0, vein_w, edge);
	// Lava runs in a few broad seams, not across every face: most rock stays black.
	float seam = smoothstep(0.46, 0.66, fbm(world_pos.xz * 0.011 + vec2(world_pos.y * 0.013, 3.7)));
	float where = mix(under * 0.9 + 0.1 * (1.0 - topness), (1.0 - topness * 0.7) * mix(0.12, 1.0, seam), demon);
	if (mode == 2) {
		where = demon * 0.35;
	}
	vein *= where * vein_amount;
	float pulse = 0.75 + 0.25 * sin(TIME * 1.4 + fbm(world_pos.xz * 0.02) * 9.0);
	float glow_halo = (1.0 - smoothstep(0.0, vein_w * 5.0, edge)) * where * vein_amount * demon;
	base = mix(base, base * vec3(1.4, 0.45, 0.3), glow_halo * 0.45);

	ALBEDO = clamp(base, vec3(0.0), vec3(1.0)) * (1.0 - self_lit * 0.85);
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	EMISSION = vein_col * vein * pulse + vein_col * glow_halo * 0.05 + clamp(base, vec3(0.0), vec3(1.0)) * self_light * self_lit;
	NORMAL = normalize((VIEW_MATRIX * vec4(n_out, 0.0)).xyz);
}
