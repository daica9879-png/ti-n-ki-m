shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform sampler2D sprite_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 ghost_color : source_color = vec4(0.35, 0.95, 1.0, 1.0);
uniform float hdr_intensity : hint_range(0.5, 4.0) = 1.9;
uniform float fade : hint_range(0.0, 1.0) = 0.85;
uniform float flip_x : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	mat4 billboard_mat = mat4(
		INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]
	);
	billboard_mat[0] *= length(MODEL_MATRIX[0].xyz);
	billboard_mat[1] *= length(MODEL_MATRIX[1].xyz);
	billboard_mat[2] *= length(MODEL_MATRIX[2].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * billboard_mat;
}

void fragment() {
	vec2 uv = UV;
	if (flip_x > 0.5) {
		uv.x = 1.0 - uv.x;
	}
	vec4 tex = texture(sprite_tex, uv);
	float luma = dot(tex.rgb, vec3(0.3, 0.59, 0.11));
	float a = tex.a * fade;
	ALBEDO = ghost_color.rgb * (0.45 + luma * 0.85) * hdr_intensity;
	ALPHA = a;
}
