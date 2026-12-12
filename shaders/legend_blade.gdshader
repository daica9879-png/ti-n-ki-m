shader_type spatial;
render_mode cull_disabled;

// FBX vertex channels mark steel, gold inlay and bevels. UV.y runs pommel to tip.
uniform vec3 tint : source_color;

void fragment() {
	float steel = smoothstep(0.24, 0.76, COLOR.r);
	float filigree = smoothstep(0.26, 0.71, COLOR.g);
	float bevel = smoothstep(0.24, 0.94, COLOR.b);
	float braid = smoothstep(0.25, 0.65, sin(UV.y*179.0 + UV.x*28.0));
	vec3 grip = mix(vec3(0.023,0.024,0.055), vec3(0.18,0.068,0.036), braid);
	vec3 gold = mix(vec3(0.62,0.25,0.055), vec3(1.0,0.77,0.29), bevel);
	vec3 blade = mix(tint*0.42+vec3(0.042,0.066,0.135), mix(tint,vec3(1.0),0.63), bevel);
	float engraving = abs(UV.x) + abs(fract(UV.y*10.0)-0.5)*0.061;
	float rune = (1.0-smoothstep(0.002,0.006,abs(engraving-0.023)))*steel;
	float glint = pow(max(0.0,cos(UV.y*4.5-UV.x*3.0-TIME*2.6)),36.0);
	ALBEDO = mix(mix(grip,gold,filigree),blade,steel);
	ROUGHNESS = 0.31+0.24*(1.0-steel);
	METALLIC = 0.38;
	EMISSION = tint*(rune*1.3+steel*(0.12+bevel*0.28)) + glint*steel*vec3(0.58,0.68,0.73) + gold*filigree*0.16;
}
