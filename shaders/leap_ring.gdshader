// The landing marker: a brushed ring with a gap, and a dot.
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled;
uniform sampler2D ink_noise : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float rough = texture(ink_noise, UV * 0.7).g - 0.5;
	float far = length(at) + rough * 0.06;
	float turn = atan(at.y, at.x) / 6.2832 + 0.5;
	float ring = smoothstep(0.62, 0.68, far) * (1.0 - smoothstep(0.80 + turn * 0.12, 0.86 + turn * 0.12, far)) * smoothstep(0.02, 0.10, turn);
	float dot_there = 1.0 - smoothstep(0.13, 0.18, far);
	float there = max(ring, dot_there);
	float paper = (1.0 - smoothstep(0.92, 1.0, far)) * 0.35;
	ALBEDO = mix(vec3(0.95, 0.93, 0.87), vec3(0.10, 0.36, 0.38), there);
	ALPHA = max(there * 0.95, paper);
}
