shader_type spatial;
render_mode specular_disabled;
uniform vec3 pigment : source_color;
uniform sampler2D silk : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform bool brocade;
uniform bool hair;
uniform bool trim;
uniform bool steel;
uniform bool face;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 col = pigment;
	float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	// Fine waves echo gold-thread embroidery at the hem of the animated skirt.
	if (brocade) {
		float phi = atan(local.x,local.z);
		float height = local.y + 0.016*cos(12.0*phi);
		float thread = 1.0-smoothstep(0.003,0.008,abs(abs(height-0.44)-0.044));
		float pleat = sin(phi*19.0+local.y*1.3);
		float diamond = abs(fract(4.0*phi)-0.5) + abs(fract(5.4*local.y)-0.5);
		float pattern = 1.0-smoothstep(0.008,0.05,abs(diamond-0.46));
		col *= mix(vec3(0.92),texture(silk,UV).rgb,0.37);
		col *= 0.87 + 0.10*pleat + 0.09*pattern;
		col = mix(col,vec3(0.018,0.13,0.19),0.86*(1.0-smoothstep(0.31,0.56,height)));
		col = mix(col,vec3(0.86,0.52,0.12),thread*0.9);
	}
	if (hair) {
		float streak = 0.5+0.5*sin(atan(local.x,local.z)*38.0+local.y*3.2);
		col = mix(vec3(0.014,0.026,0.063),pigment,0.13+streak*0.075);
	}
	if (face && local.z > 0.09) {
		vec2 q = vec2(abs(local.x)-0.051,local.y-1.864);
		float eye = length(vec2(q.x*0.43,q.y-0.20*q.x));
		float brow = abs(q.y-0.033-0.25*q.x);
		float line = max(1.0-smoothstep(0.009,0.015,eye),
			(1.0-smoothstep(0.004,0.009,brow))*step(abs(q.x),0.031));
		col = mix(col,vec3(0.025,0.026,0.065),line);
		col = mix(col,vec3(0.5,0.10,0.095),1.0-smoothstep(0.004,0.01,length(vec2(local.x*0.42,q.y+0.073))));
	}
	if (steel) {
		col = mix(vec3(0.045,0.20,0.31),vec3(0.56,0.95,1.0),smoothstep(0.24,0.29,abs(NORMAL.x)));
	}
	ALBEDO = col * (OUTPUT_IS_SRGB ? 0.73 : 0.94);
	ROUGHNESS = 0.89;
	EMISSION = col*vec3(0.045,0.085,0.15) + vec3(0.18,0.15,0.08)*rim;
	if (steel) {
		float glint = pow(max(0.0,cos(dot(local,vec3(2.2,3.1,4.0))-TIME*4.2)),12.0);
		EMISSION += vec3(0.045,0.47,0.74)*(0.37+glint) + vec3(0.65,0.49,0.24)*rim;
	}
	if (trim || steel) { EMISSION += col * (0.18 + rim*0.19); }
}

void light() {
	float ndl = clamp(dot(NORMAL,LIGHT)*0.5+0.5,0.0,1.0);
	float cel = floor(ndl*4.98)*0.205 + 0.10;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * cel / PI;
}
