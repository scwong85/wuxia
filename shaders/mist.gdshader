// The mist below a cliff: bare paper that drifts.
shader_type spatial;
render_mode unshaded;
#include "ink.gdshaderinc"
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float drift = texture(ink_noise, world.xz * 0.012 + TIME * 0.004).g * 0.6 + texture(ink_noise, world.zx * 0.03 - TIME * 0.006).g * 0.4;
	ALBEDO = on_paper(mix(paper_colour, mix(paper_colour, vec3(0.45, 0.52, 0.56), 0.6), smoothstep(0.42, 0.66, drift)), FRAGCOORD.xy);
}
