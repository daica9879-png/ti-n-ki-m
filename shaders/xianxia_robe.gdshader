shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Stylized Xianxia Immortal Daoist Robes on the 23-bone player.glb bind-pose UV map
uniform vec3 robe_white : source_color = vec3(0.92, 0.95, 0.94);
uniform vec3 robe_jade : source_color = vec3(0.14, 0.48, 0.46);
uniform vec3 sash_gold : source_color = vec3(0.88, 0.72, 0.28);
uniform vec3 boot_ink : source_color = vec3(0.10, 0.13, 0.16);
uniform vec3 skin_col : source_color = vec3(0.86, 0.70, 0.58);
uniform float is_demon = 0.0;
uniform float aura_emissive : hint_range(0.0, 2.0) = 0.15;

void fragment() {
	float x = UV.x - 0.5;
	float ax = abs(x);
	float y = UV.y;
	float z = COLOR.r - 0.5;

	float arm_sep = (y < 1.24) ? (0.202 - 0.042 * clamp((y - 0.85) / 0.38, 0.0, 1.0)) : 0.160;
	bool is_arm = (y >= 0.65) && (ax >= arm_sep);

	vec3 col = robe_white;
	vec3 emis = vec3(0.0);
	float rough = 0.68;
	float metal = 0.05;

	if (is_demon > 0.5) {
		// Corrupted Obsidian & Crimson Spirit-Fissure Demon Armor (Yêu Binh / Yêu Soái)
		col = vec3(0.13, 0.11, 0.16);
		rough = 0.52;
		metal = 0.35;
		if (y >= 0.94 && y < 1.06) {
			col = vec3(0.45, 0.28, 0.14);
			metal = 0.75;
		}
		float fissure = sin(y * 28.0 + x * 18.0) * sin(y * 14.0 - x * 24.0);
		if (fissure > 0.72 && y > 0.40 && y < 1.44) {
			emis = vec3(1.8, 0.26, 0.15);
		}
		if (y >= 1.46) {
			col = vec3(0.24, 0.20, 0.28);
			if (z > 0.02 && y > 1.54 && y < 1.62 && ax < 0.07) {
				emis = vec3(2.2, 0.22, 0.18);
			}
		}
	} else {
		// Daoist Immortal Robes: White-Celadon Silk + Jade Outer Mantle + Gold Sash & Trim
		if (is_arm) {
			if (y < 0.84) {
				col = skin_col;
				rough = 0.55;
			} else if (y < 0.90) {
				// Gold-trimmed jade sleeve bracer
				col = sash_gold;
				metal = 0.55;
				rough = 0.32;
			} else if (y < 1.25) {
				col = robe_jade;
				rough = 0.62;
			} else {
				col = robe_white;
			}
		} else {
			if (y < 0.22) {
				col = boot_ink;
				rough = 0.55;
				if (y > 0.195) {
					col = sash_gold;
					metal = 0.6;
				}
			} else if (y < 0.92) {
				// Lower flowing robe split: jade outer panels, white inner fold
				col = (ax > 0.055) ? robe_jade : robe_white;
				if (y < 0.27) {
					col = sash_gold * 0.92;
					metal = 0.45;
				}
			} else if (y < 1.03) {
				// Golden Daoist waist belt + jade pendant center
				col = sash_gold;
				metal = 0.65;
				rough = 0.30;
				if (z > 0.01 && ax < 0.04) {
					col = vec3(0.32, 0.95, 0.88);
					emis = vec3(0.18, 0.75, 0.78) * (0.4 + aura_emissive);
				}
			} else if (y < 1.455) {
				// Crossed-collar Xianxia tunic (Giao Lĩnh)
				col = robe_white;
				float lapel = abs(x - (y - 1.24) * 0.42);
				if (z > 0.01 && lapel < 0.028) {
					col = robe_jade;
				} else if (z > 0.01 && lapel < 0.042) {
					col = sash_gold;
					metal = 0.5;
				}
				if (y > 1.38 && ax > 0.10) {
					col = robe_jade;
				}
			} else {
				col = skin_col;
				rough = 0.55;
				// Dark ink hair crown above forehead
				if (y > 1.63 || z < -0.02) {
					col = boot_ink;
					rough = 0.45;
				}
			}
		}
	}

	float weave = sin(UV.y * 105.0 + 2.0 * sin(UV.x * 47.0));
	ALBEDO = col * (0.83 + 0.038 * weave);
	EMISSION = col * vec3(0.03,0.057,0.094);
	EMISSION += emis * 0.44;
	ROUGHNESS = max(rough,0.78);
	METALLIC = metal;
	SPECULAR = 0.10;
}
