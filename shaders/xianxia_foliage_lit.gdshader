shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://shaders/field_wind.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint_col : source_color = vec3(1.0);
uniform vec3 backlight_col : source_color = vec3(1.0,0.84,0.48);
uniform float backlight_strength = 0.38;
uniform float wind_strength = 0.12;
uniform bool bamboo = false;
uniform bool blossom = false;
varying vec3 world;
varying float lift;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	vec3 crown = normalize(VERTEX - vec3(0.0,4.0,0.0) + vec3(0.001));
	float phase = TIME * 1.63 + dot(world.xz,vec2(0.45,0.38)) + world.y * 0.25;
	float weight = bamboo ? smoothstep(0.3,6.0,VERTEX.y) : 0.41 + 0.59 * UV.x;
	VERTEX.xz += (vec2(sin(phase),cos(phase * 2.2)*0.42) * wind_strength + displacement(world.xz) * 0.46) * weight;
	NORMAL = normalize(mix(NORMAL,crown,bamboo ? 0.25 : 0.68) + vec3(0,0.52,0));
	lift = clamp(crown.y * 0.38 + 0.49,0.0,1.0);
}

void fragment() {
	vec4 tex = texture(albedo_tex,UV);
	if (!bamboo && tex.a < 0.41) {discard;}
	vec2 xy = vec2(world.x + world.z * 0.83,world.y + world.z * 0.36) * vec2(3.9,7.5);
	xy.x += floor(xy.y) * 0.49;
	vec2 brush = fract(xy) - 0.5;
	float dab = 1.0 - smoothstep(0.15,0.51,length(brush + vec2(brush.y * 0.35,0)));
	float v = lift * 0.53 + tex.g * 0.26 + dab * 0.18;
	if (bamboo) { v = lift * 0.51 + dab * 0.10 + 0.17; }
	vec3 c = vec3(0.025,0.095,0.18);
	c = mix(c,vec3(0.028,0.185,0.105),step(0.21,v));
	c = mix(c,vec3(0.080,0.35,0.11),step(0.40,v));
	c = mix(c,vec3(0.27,0.52,0.095),step(0.62,v));
	c = mix(c,vec3(0.74,0.72,0.24),step(0.81,v));
	if (blossom) { c = mix(vec3(0.28,0.06,0.15),vec3(1.0,0.64,0.68),floor(v*5.0)*0.25); }
	ALBEDO = c * tint_col * (0.87 + dab * 0.20);
	EMISSION = c * vec3(0.055,0.116,0.20);
	ROUGHNESS = 0.94;
	BACKLIGHT = c * backlight_col * backlight_strength * 0.40;
}
