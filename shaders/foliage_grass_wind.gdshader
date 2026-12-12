shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled;
#include "res://shaders/element_surface.gdshaderinc"
#include "res://shaders/field_wind.gdshaderinc"
uniform vec3 root_tint : source_color = vec3(0.094,0.267,0.149);
uniform vec3 tip_tint : source_color = vec3(0.494,0.761,0.259);
varying vec4 paint;
varying vec3 seed;

void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	float h = UV.y;
	paint = surface_state(p.xz);
	seed = INSTANCE_CUSTOM.xyz;
	float lod = 1.0 - smoothstep(11.0 + seed.y * 5.0, 20.0, distance(p.xz,CAMERA_POSITION_WORLD.xz));
	vec2 push = displacement(p.xz);
	float wind = sin(TIME * 1.8 + dot(p.xz,vec2(0.51,0.37))) * 0.09 + sin(TIME * 3.3 + p.z * 1.48) * 0.035;
	float bend = clamp(length(push) + paint.a,0.0,1.0);
	VERTEX.xz += mix(INV_VIEW_MATRIX[0].xz,MODEL_MATRIX[0].xz,0.22) * UV.x * 0.085;
	VERTEX.xz += (vec2(wind,wind * 0.48) + push * 0.36 + vec2(paint.a * 0.21,0.0)) * h * h;
	VERTEX.y = mix(p.y,VERTEX.y,(1.0 - bend * 0.72) * (1.0 - paint.r * 0.75));
	VERTEX = mix(p,VERTEX,lod);
	NORMAL = vec3(0.0,1.0,0.0);
}

void fragment() {
	vec3 grass = mix(root_tint,tip_tint,smoothstep(0.05,0.95,UV.y)) * (0.74 + seed.z * 0.35);
	if (seed.x > 0.96 && UV.y > 0.72) {
		grass = seed.z > 0.66 ? vec3(1.0,0.94,0.78) : (seed.z > 0.33 ? vec3(1.0,0.63,0.09) : vec3(1.0,0.48,0.54));
	}
	grass = mix(grass,vec3(0.12,0.81,0.37),paint.b * UV.y);
	grass = mix(grass,mix(vec3(0.03,0.12,0.27),vec3(0.86,0.99,1.0),UV.y),paint.g);
	ALBEDO = mix(grass,mix(vec3(0.018,0.014,0.026),vec3(0.98,0.08,0.01),pow(UV.y,5.0)),paint.r);
	// Both faces of each card borrow the meadow's normal, including backfaces.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0,1.0,0.0,0.0)).xyz);
	EMISSION = ALBEDO * vec3(0.12,0.22,0.19);
	ROUGHNESS = 1.0;
}
