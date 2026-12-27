// Water: a pale blue wash, darker at the bank, with slow brush lines for the current.
shader_type spatial;
render_mode unshaded;
#include "ink.gdshaderinc"

uniform float pigment : hint_range(0.0, 1.0) = 1.0;
varying vec3 world;
varying vec2 size;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec2 to_bank = (0.5 - abs(UV - 0.5)) * size;
	float rough = texture(ink_noise, world.xz * 0.11).g - 0.5;
	float bank = min(to_bank.x, to_bank.y) + rough * 0.7;
	float flow = texture(ink_noise, world.xz * vec2(0.035, 0.21) + vec2(TIME * 0.012, 0.0)).b;
	float glint = texture(ink_noise, world.xz * vec2(0.05, 0.30) - vec2(TIME * 0.02, 0.0)).b;
	vec3 colour = mix(vec3(0.42, 0.55, 0.60), vec3(0.70, 0.77, 0.76), smoothstep(0.2, 0.7, texture(ink_noise, world.xz * 0.03 + TIME * 0.003).g));
	colour = mix(colour, vec3(0.24, 0.33, 0.40), smoothstep(0.72, 0.86, flow) * 0.55);
	colour = mix(colour, paper_colour, smoothstep(0.78, 0.9, glint) * 0.55);
	colour = mix(ink_colour, colour, 0.35 + 0.65 * smoothstep(0.05, 0.42, bank));
	colour = mix(paper_colour * dot(colour, vec3(0.3, 0.6, 0.1)), colour, pigment);
	ALBEDO = fade_out(on_paper(colour, FRAGCOORD.xy), length(VERTEX));
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = step(0.02, bank);
}
