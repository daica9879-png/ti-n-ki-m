shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform sampler2D flipbook_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform int cols = 4;
uniform int rows = 4;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint_color : source_color = vec4(0.65, 0.95, 1.0, 1.0);
uniform float hdr_intensity : hint_range(0.5, 6.0) = 2.2;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform float frame_blend : hint_range(0.0, 1.0) = 0.75;
uniform float billboard_enabled : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	if (billboard_enabled > 0.5) {
		mat4 billboard_mat = mat4(
			INV_VIEW_MATRIX[0],
			INV_VIEW_MATRIX[1],
			INV_VIEW_MATRIX[2],
			MODEL_MATRIX[3]
		);
		float sx = length(MODEL_MATRIX[0].xyz);
		float sy = length(MODEL_MATRIX[1].xyz);
		float sz = length(MODEL_MATRIX[2].xyz);
		billboard_mat[0] *= sx;
		billboard_mat[1] *= sy;
		billboard_mat[2] *= sz;
		MODELVIEW_MATRIX = VIEW_MATRIX * billboard_mat;
	}
}

vec4 sample_frame(int idx, vec2 uv_local) {
	int total = max(1, cols * rows);
	int cidx = clamp(idx, 0, total - 1);
	int cx = cidx % cols;
	int cy = cidx / cols;
	vec2 cell_size = vec2(1.0 / float(cols), 1.0 / float(rows));
	vec2 cell_uv = (vec2(float(cx), float(cy)) + uv_local) * cell_size;
	return texture(flipbook_tex, cell_uv);
}

void fragment() {
	float total_f = float(max(1, cols * rows - 1));
	float f = clamp(progress, 0.0, 1.0) * total_f;
	int f0 = int(floor(f));
	int f1 = min(f0 + 1, cols * rows - 1);
	float blend_t = fract(f) * frame_blend;

	vec4 c0 = sample_frame(f0, UV);
	vec4 c1 = sample_frame(f1, UV);
	vec4 tex = mix(c0, c1, blend_t);

	// Preserve bright white-hot core while tinting midtones with elemental color
	float luma = max(tex.r, max(tex.g, tex.b));
	vec3 tinted = mix(tex.rgb * tint_color.rgb, tex.rgb * mix(tint_color.rgb, vec3(1.0), 0.65), smoothstep(0.55, 0.95, luma));
	float a = tex.a * opacity * tint_color.a;

	ALBEDO = tinted * hdr_intensity * a;
	ALPHA = a;
}
