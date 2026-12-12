uniform sampler2D tState : filter_linear, repeat_disable;
global uniform vec2 surface_origin;
uniform float state_extent = 64.0;

vec4 surface_state(vec2 p) {
	p -= surface_origin;
	vec2 at = p / (2.0 * state_extent) + 0.5;
	return textureLod(tState, at, 0.0) * step(max(abs(p.x), abs(p.y)), state_extent);
}

float ice_vein(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 minima = vec2(9.0);
	for (int y=-1; y<=1; y++) {
		for (int x=-1; x<=1; x++) {
			vec2 n = vec2(float(x),float(y));
			vec2 h = fract(sin(vec2(dot(cell+n,vec2(91.7,13.3)),dot(cell+n,vec2(17.1,87.7)))) * 3125.0);
			vec2 d = n + 0.2 + 0.6 * h - f;
			float r = dot(d,d);
			minima = vec2(min(minima.x,r), min(minima.y,max(minima.x,r)));
		}
	}
	return 1.0 - smoothstep(0.006,0.056,minima.y-minima.x);
}

vec3 ice_color(vec2 at, vec3 look) {
	float top = ice_vein(at * 1.16);
	float under = ice_vein(at * 2.43 + look.xz * 0.24);
	return mix(vec3(0.072,0.36,0.59),vec3(0.78,0.97,1.0),max(top,under * 0.46));
}
