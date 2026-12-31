// What a sentry sees, as a thin wash of ink on the ground. It fills from the sentry outwards while they begin to notice somebody.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D ink_noise : filter_linear_mipmap, repeat_enable;
instance uniform float filled : hint_range(0.0, 1.0) = 0.0;
instance uniform float friendly : hint_range(0.0, 1.0) = 0.0;  // they know the word and look past you

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// UV.x: how far from the sentry, as a share of what they can see at most; UV.y: 1 where the sight ends
	float rough = texture(ink_noise, world.xz * 0.11).g - 0.5;
	float edge = smoothstep(0.90, 0.985, UV.y + rough * 0.06);
	float full = 1.0 - smoothstep(filled - 0.03, filled + 0.03, UV.x + rough * 0.06);
	vec3 calm = mix(vec3(0.20, 0.33, 0.52), vec3(0.30, 0.55, 0.36), friendly);
	ALBEDO = mix(calm, vec3(0.42, 0.10, 0.34), full * step(0.01, filled));
	ALPHA = clamp(0.13 + 0.10 * rough + edge * 0.38 + full * step(0.01, filled) * 0.34, 0.0, 0.8) * mix(1.0, 0.55, friendly);
}
