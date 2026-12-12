shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// World-space triplanar PBR for the xianxia architecture GLBs.
//
// The bundled architecture meshes ship with neither normals nor tangents, so a
// StandardMaterial3D lights every face the same way and cannot use normal maps.
// This shader rebuilds a crisp per-face normal from screen-space derivatives and
// perturbs it with tangent-free "whiteout" triplanar blending, so the existing
// roof/wood/stone/plaster/bark texture sets finally read as carved material.
//
// The authored GLB color stays the dominant hue: the texture contributes its
// luminance detail plus `tex_color` of its own chroma.

// Sampled raw (no source_color) so detail ratios are identical on Forward+ and
// Compatibility; tex_mean_srgb is the texture's sRGB-encoded average color.
uniform sampler2D albedo_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 tex_mean_srgb = vec3(0.5);
uniform sampler2D normal_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform sampler2D roughness_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool use_textures = true;

uniform vec4 tint : source_color = vec4(1.0);
uniform float tex_color : hint_range(0.0, 1.0) = 0.25;
uniform float detail_contrast : hint_range(0.0, 2.0) = 1.0;
// Caps how far texture detail may brighten or darken the authored color, so
// painted accents in a texture (gilded bands on lacquer) never bleach a pillar.
uniform vec2 detail_range = vec2(0.45, 1.6);
uniform float tile_meters = 2.2;
uniform float blend_sharpness = 4.0;
uniform float normal_strength : hint_range(0.0, 2.0) = 1.0;

uniform float metallic_value : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.8;
uniform float roughness_tex_amount : hint_range(0.0, 1.0) = 0.7;
uniform float specular_value : hint_range(0.0, 1.0) = 0.5;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;

// Weathering: soil grime creeping up from the model's base, broad blotchy
// discoloration and faint rain streaks on vertical faces.
uniform float grime_height = 1.1;
uniform float grime_strength : hint_range(0.0, 1.0) = 0.35;
uniform vec4 grime_color : source_color = vec4(0.32, 0.29, 0.24, 1.0);
uniform float weathering : hint_range(0.0, 1.0) = 0.35;
uniform float streaks : hint_range(0.0, 1.0) = 0.25;

varying vec3 world_pos;
varying float local_height;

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
	for (int i = 0; i < 4; i++) {
		v += a * value_noise(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_height = VERTEX.y;
}

vec3 unpack_normal(vec4 s, float fade) {
	vec2 xy = (s.xy * 2.0 - 1.0) * normal_strength * fade;
	return vec3(xy, sqrt(clamp(1.0 - dot(xy, xy), 0.0, 1.0)));
}

void fragment() {
	// Per-face normal; the meshes carry none of their own.
	vec3 n_view = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n_view, -VERTEX) < 0.0) {
		n_view = -n_view;
	}
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(n_view, 0.0)).xyz);

	vec3 w = pow(abs(n), vec3(blend_sharpness));
	w /= max(w.x + w.y + w.z, 1e-4);

	vec3 p = world_pos / tile_meters;
	vec2 uv_x = p.zy;
	vec2 uv_y = p.xz;
	vec2 uv_z = p.xy;

	vec3 base = tint.rgb;
	float rough = roughness_value;
	vec3 n_out = n;
	float detail_fade = 1.0;

	if (use_textures) {
		vec3 cx = texture(albedo_tex, uv_x).rgb;
		vec3 cy = texture(albedo_tex, uv_y).rgb;
		vec3 cz = texture(albedo_tex, uv_z).rgb;
		vec3 tex = cx * w.x + cy * w.y + cz * w.z;

		// The 1x1 mip is the texture's mean color in whatever space this
		// renderer samples in, so detail is normalised around 1.0 everywhere.
		vec3 mean = max(tex_mean_srgb, vec3(0.02));
		float lum = dot(tex, vec3(0.2126, 0.7152, 0.0722));
		float mean_lum = max(dot(mean, vec3(0.2126, 0.7152, 0.0722)), 0.02);
		vec3 ratio = mix(vec3(lum / mean_lum), tex / mean, tex_color);
		// Texel footprint: far away the tiling ripples into moire even with
		// mipmaps, so detail eases back to the mean color in the distance.
		float footprint = max(length(dFdx(p)), length(dFdy(p))) * 1024.0;
		detail_fade = 1.0 - smoothstep(10.0, 48.0, footprint);
		ratio = clamp(mix(vec3(1.0), ratio, detail_fade), vec3(detail_range.x), vec3(detail_range.y));
		// Ratios were taken in sRGB; bring them to linear before tinting.
		base = tint.rgb * pow(max(ratio, vec3(0.0)), vec3(2.2 * detail_contrast));

		float rx = texture(roughness_tex, uv_x).r;
		float ry = texture(roughness_tex, uv_y).r;
		float rz = texture(roughness_tex, uv_z).r;
		rough = mix(roughness_value, rx * w.x + ry * w.y + rz * w.z, roughness_tex_amount * detail_fade);

		// Whiteout triplanar normal blend (tangent-free).
		vec3 tnx = unpack_normal(texture(normal_tex, uv_x), detail_fade);
		vec3 tny = unpack_normal(texture(normal_tex, uv_y), detail_fade);
		vec3 tnz = unpack_normal(texture(normal_tex, uv_z), detail_fade);
		tnx = vec3(tnx.xy + n.zy, abs(tnx.z) * n.x);
		tny = vec3(tny.xy + n.xz, abs(tny.z) * n.y);
		tnz = vec3(tnz.xy + n.xy, abs(tnz.z) * n.z);
		n_out = normalize(tnx.zyx * w.x + tny.xzy * w.y + tnz.xyz * w.z);
	}

	// Broad weathering blotches so repeated tiles never read as a flat print.
	float blotch = fbm(world_pos.xz * 0.11 + world_pos.y * 0.07);
	base *= mix(1.0, 0.82 + 0.36 * blotch, weathering);
	rough = clamp(rough + (blotch - 0.5) * 0.18 * weathering, 0.04, 1.0);

	// Rain streaks only on walls.
	float vertical = 1.0 - abs(n.y);
	float streak = value_noise(vec2((world_pos.x + world_pos.z) * 3.1, world_pos.y * 0.18));
	streak = smoothstep(0.55, 1.0, streak) * vertical * streaks;
	base *= 1.0 - streak * 0.28;

	// Soil grime and contact darkening near the base of the model.
	float g = 1.0 - smoothstep(0.0, grime_height, local_height);
	g *= 0.65 + 0.35 * fbm(world_pos.xz * 0.9 + world_pos.y);
	base = mix(base, base * grime_color.rgb * 1.6, g * grime_strength);
	rough = mix(rough, 1.0, g * grime_strength * 0.6);

	ALBEDO = clamp(base, vec3(0.0), vec3(1.0));
	METALLIC = metallic_value;
	ROUGHNESS = rough;
	EMISSION = emission_color.rgb * emission_energy;
	SPECULAR = specular_value;
	NORMAL = normalize((VIEW_MATRIX * vec4(n_out, 0.0)).xyz);
	// Cavity-ish occlusion from the grime band keeps footings grounded.
	AO = 1.0 - g * 0.35;
	AO_LIGHT_AFFECT = 0.25;
}
