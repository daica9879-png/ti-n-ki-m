shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://shaders/field_wind.gdshaderinc"
varying float glow;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float phase = INSTANCE_CUSTOM.x*6.283185;
	float t = TIME*(0.72+INSTANCE_CUSTOM.y*0.51)+phase;
	glow = 0.0;
	if (UV.x < 1.5) {
		vec2 breeze = vec2(0.095,0.04)*sin(t*2.1+base.x*0.39+base.z*0.31);
		VERTEX.xz += (breeze+displacement(base.xz)*0.36)*VERTEX.y;
		glow = UV.x*(0.29+0.14*sin(t*2.0));
	} else if (UV.x < 2.5) {
		float angle = 0.35+sin(t*15.0)*0.87;
		VERTEX.y += abs(VERTEX.x)*sin(angle)*UV.y;
		VERTEX.x *= mix(1.0,cos(angle),UV.y);
		VERTEX += vec3(0.68*cos(t),0.18*sin(3.0*t)+0.12*sin(t),0.57*sin(t*1.9));
		glow = UV.y*0.44;
	} else {
		VERTEX += vec3(0.43*sin(t),0.44*sin(1.35*t),0.31*cos(t));
		glow = 0.65+1.34*pow(0.5+0.5*sin(t*3.0),3.0);
	}
	NORMAL = vec3(0.0,1.0,0.0);
}
void fragment() {
	vec3 pigment = COLOR.rgb;
	ALBEDO = OUTPUT_IS_SRGB ? pigment*0.75 : pow(pigment,vec3(2.2));
	EMISSION = ALBEDO * (0.18+glow);
	NORMAL = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
	ROUGHNESS = 0.87;
}
