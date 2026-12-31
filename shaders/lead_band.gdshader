// A tall band of golden ink that stands over the one who matters. Brushed, so it thins out upwards and at the edges.
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_back, shadows_disabled;
uniform sampler2D ink_noise : filter_linear_mipmap, repeat_enable;

void fragment() {
	float rise = 1.0 - UV.y;  // 0 at the foot
	float edge = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float hair = texture(ink_noise, vec2(UV.x * 2.0, UV.y * 0.35 + TIME * 0.22)).b;
	float there = smoothstep(0.0, 0.05, rise) * (1.0 - smoothstep(0.45, 1.0, rise));
	ALBEDO = mix(vec3(0.80, 0.46, 0.02), vec3(1.0, 0.80, 0.20), smoothstep(0.25, 0.75, hair));
	ALPHA = there * (0.68 + 0.32 * hair) * smoothstep(0.02, 0.45, edge);
}
