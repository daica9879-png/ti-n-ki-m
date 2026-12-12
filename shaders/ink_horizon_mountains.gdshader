shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 pigment : source_color;
uniform float layer_index;
uniform vec3 mist : source_color = vec3(0.76,0.89,0.91);
void fragment() {
	float a = UV.x * TAU + layer_index * 1.41;
	float spine = abs(sin(a * 6.0)) * 0.31 + abs(cos(a * 13.0)) * 0.25;
	float karst = smoothstep(0.48,0.89,abs(sin(a * 21.0))) * 0.20;
	float line = 0.24 + spine + karst + 0.04 * sin(a * 81.0) + 0.017 * sin(a * 179.0);
	float h = 1.0 - UV.y;
	if (h > line) { discard; }
	float haze = 1.0 - smoothstep(0.18,line,h);
	ALBEDO = mix(pigment * (0.94 + 0.06 * cos(a * 75.0)),mist,haze * 0.66);
}
