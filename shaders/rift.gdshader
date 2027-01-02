// The bottom of a gorge: a dark stream far down, and mist that drifts over it.
shader_type spatial;
render_mode unshaded;
#include "ink.gdshaderinc"
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float drift = texture(ink_noise, world.xz * 0.018 + TIME * 0.006).g * 0.6 + texture(ink_noise, world.zx * 0.05 - TIME * 0.009).g * 0.4;
	float glint = texture(ink_noise, world.xz * vec2(0.30, 0.05) - vec2(0.0, TIME * 0.03)).b;
	vec3 deep = mix(vec3(0.20, 0.29, 0.32), vec3(0.36, 0.47, 0.50), smoothstep(0.74, 0.90, glint));
	ALBEDO = on_paper(mix(deep, vec3(0.66, 0.72, 0.70), smoothstep(0.46, 0.70, drift) * 0.75), FRAGCOORD.xy);
}
