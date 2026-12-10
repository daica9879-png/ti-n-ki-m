shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;
// Crisp 2.5D Anime Inverted-Hull Dark Ink Silhouette Outline (Guilty Gear / Genshin / Ragnarok 2.5D look!)

uniform vec4 u_outline_color : source_color = vec4(0.06, 0.04, 0.10, 1.0);
uniform float u_outline_width : hint_range(0.0, 0.05) = 0.014;

void vertex() {
	VERTEX += NORMAL * u_outline_width;
}

void fragment() {
	ALBEDO = u_outline_color.rgb;
}
