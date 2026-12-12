shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color;
uniform float surge;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float rim = pow(1.0-abs(dot(VIEW,NORMAL)),2.3);
	float flash = pow(max(0.0,cos(dot(local,vec3(1.7,4.1,0.9))-TIME*4.4)),12.0);
	ALBEDO = mix(tint,vec3(1.0,0.95,0.76),flash*0.75)*(1.12+0.68*surge);
	ALPHA = min(0.78,0.09+0.46*rim + flash*0.45 + surge*0.18);
}
