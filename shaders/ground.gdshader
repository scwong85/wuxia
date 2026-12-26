// Bare paper with pale washes. It never gets dark, so characters and danger stay readable.
shader_type spatial;
render_mode unshaded;
#include "ink.gdshaderinc"

uniform float pigment : hint_range(0.0, 1.0) = 1.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float wash = texture(ink_noise, world.xz * 0.021).g * 0.65 + texture(ink_noise, world.zx * 0.083).g * 0.35;
	float pale = smoothstep(0.45, 0.55, wash) * 0.045 + smoothstep(0.66, 0.70, wash) * 0.05;
	float dry = texture(ink_noise, world.xz * vec2(0.05, 0.16)).b;
	pale += smoothstep(0.80, 0.92, dry) * smoothstep(0.55, 0.75, wash) * 0.09;
	vec3 colour = mix(paper_colour, ink_colour, pale);
	// A breath of green and ochre in the washes.
	float earth = texture(ink_noise, world.zx * 0.013 + 0.4).g;
	vec3 tint = mix(vec3(0.80, 0.90, 0.72), vec3(1.0, 0.86, 0.66), smoothstep(0.42, 0.58, earth));
	colour *= mix(vec3(1.0), tint, pigment * smoothstep(0.35, 0.6, wash) * 0.34);
	ALBEDO = fade_out(on_paper(colour, FRAGCOORD.xy), length(VERTEX));
}
