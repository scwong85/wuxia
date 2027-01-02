shader_type spatial;
render_mode unshaded, cull_front;
uniform sampler2D ink_noise : filter_linear_mipmap, repeat_enable;
uniform float width = 0.0036;
void vertex() {
	float pressure = 0.5 + 1.0 * textureLod(ink_noise, VERTEX.xy * 1.3 + VERTEX.z * 0.9, 0.0).g;
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec2 push = (PROJECTION_MATRIX * vec4(MODELVIEW_NORMAL_MATRIX * NORMAL, 0.0)).xy;
	push = normalize(push + vec2(1e-5)) * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	// Thinner lines far away, or a small figure would turn black.
	clip.xy += push * min(width, 0.0042 / clip.w * abs(PROJECTION_MATRIX[1][1])) * 2.0 * pressure * UV.y * clip.w;
	POSITION = clip;
}
void fragment() { ALBEDO = vec3(0.022, 0.018, 0.020); }
