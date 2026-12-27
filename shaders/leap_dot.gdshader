shader_type spatial;
render_mode unshaded, depth_test_disabled;
uniform sampler2D ink_noise : filter_linear_mipmap, repeat_enable;

void fragment() {
	ALBEDO = vec3(0.10, 0.36, 0.38);
	ALPHA = 0.8;
}
