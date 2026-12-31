// The ring on the ground under the one who matters, and one that closes around it as its blow comes down.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D ink_noise : filter_linear_mipmap, repeat_enable;
instance uniform float inner : hint_range(0.0, 1.0) = 0.3;  // the ring that stays, as a share of the size
instance uniform float closing : hint_range(0.0, 1.0) = 1.0;  // where the other one is; at 1 it cannot be seen
instance uniform float marks : hint_range(0.0, 1.0) = 1.0;  // 0 leaves only the one that closes

float brushed(float far, float at, float wide) {
	return smoothstep(at - wide, at - wide * 0.55, far) * (1.0 - smoothstep(at + wide * 0.55, at + wide, far));
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float rough = texture(ink_noise, UV * 0.8).g - 0.5;
	float far = length(at) + rough * 0.03;
	float comes = step(closing, 0.985);
	float stays = brushed(far, inner, 0.055) * max(marks, comes);
	float shuts = brushed(far, closing, 0.045) * comes;
	float near_it = 1.0 - smoothstep(0.0, 0.3, closing - inner);  // bright when the two are about to meet
	vec3 gold = mix(vec3(0.80, 0.50, 0.05), vec3(1.0, 0.86, 0.40), near_it * comes);
	ALBEDO = gold;
	ALPHA = clamp(max(stays, shuts) * 0.95 + (1.0 - smoothstep(inner - 0.1, inner, far)) * 0.16 * marks, 0.0, 1.0);
}
