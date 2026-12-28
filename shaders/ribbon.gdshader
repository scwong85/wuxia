// A brush stroke. UV: metres along, 0..1 across. UV2: birth time, 0..1 from tail to head.
// The style decides the hand (split, wash, bump), the 内功 the colour and how the ink spreads.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "ink.gdshaderinc"

uniform vec3 accent_colour : source_color = vec3(0.36, 0.62, 0.50);
uniform float clock = 0.0;
uniform float life = 0.4;
uniform float strength = 1.0;
uniform float split = 0.0;  // the brush falls apart into single hairs, like rain
uniform float wash = 0.0;  // thin, watery ink
uniform float bump = 0.0;  // round, cloudy edges
uniform float colouring = 0.0;  // how much of the stroke takes the colour
uniform vec3 edge_colour : source_color = vec3(0.7, 0.1, 0.1);
uniform float edged = 0.0;  // how much of the rim keeps this colour
uniform int spread = 0;  // 1 flame, 2 frost, 3 earth, 4 wind, 5 void, 6 plain

void fragment() {
	float age = clamp((clock - UV2.x) / life, 0.0, 1.0);
	float across = UV.y;
	float edge = 1.0 - abs(across * 2.0 - 1.0);
	float hair = texture(ink_noise, vec2(UV.x * 0.09, across * 0.33)).b;
	float blot = texture(ink_noise, vec2(UV.x * 0.35, across * 0.6)).g;
	vec3 accent = accent_colour;
	float eaten = (blot - 0.5) * 0.22;
	float coloured = colouring;
	if (spread == 1) {  // tongues of fire on the outer edge
		float tongue = texture(ink_noise, vec2(UV.x * 0.8 - clock * 0.5, across * 0.25 + clock * 0.3)).g;
		eaten += (tongue - 0.62) * (0.5 + age) * smoothstep(0.3, 1.0, across);
		coloured = max(coloured, smoothstep(0.35, 0.75, across + tongue * 0.3 - 0.15));
		accent = mix(accent, vec3(1.0, 0.62, 0.20), smoothstep(0.72, 1.0, across) * 0.7);
	} else if (spread == 2) {  // angular shards with pale hearts
		vec2 cell = floor(vec2(UV.x * 5.0 + across * 2.0, across * 5.0 - UV.x * 1.5));
		float shard = texture(ink_noise, cell * 0.137).g;
		eaten += (shard - 0.5) * 0.9;
		accent = mix(accent, vec3(0.80, 0.90, 0.97), step(0.56, shard) * 0.75);
		coloured = max(coloured, 0.55);
	} else if (spread == 3) {  // heavy, wet, with grit in it
		float grit = texture(ink_noise, vec2(UV.x * 1.3, across * 1.9)).g;
		eaten += 0.10 + (grit - 0.5) * 0.35;
		coloured = max(coloured * smoothstep(0.35, 0.6, grit + 0.1), smoothstep(0.7, 1.0, across) * 0.8);
	} else if (spread == 4) {  // drawn out into threads
		float thread = texture(ink_noise, vec2(UV.x * 0.05, across * 1.6)).b;
		eaten += (thread - 0.5) * 0.9;
		coloured = max(coloured, 0.5);
	} else if (spread == 5) {  // dark heart, colour drawn inwards
		float swirl = texture(ink_noise, vec2(UV.x * 0.3 + across * 0.8 + clock * 0.25, across * 0.4 - clock * 0.2)).g;
		coloured = max(coloured * 0.6, smoothstep(0.45, 0.0, across + (swirl - 0.5) * 0.5));
		eaten += (swirl - 0.5) * 0.4 * (0.4 + age);
	}
	float puff = abs(sin(UV.x * 3.4 + blot * 1.5));
	eaten += bump * (puff * 0.5 - 0.38);
	// The brush runs dry towards the tail, and the whole stroke breaks up as it ages.
	float dryness = mix(0.62, 0.02, smoothstep(0.0, 0.75, UV2.y)) + age * age * 1.15 + split * 0.34 - wash * 0.12;
	float bristle = mix(hair, texture(ink_noise, vec2(UV.x * 0.05, across * 1.1)).b, split);
	float wet = smoothstep(dryness - 0.10, dryness + 0.10, bristle * 0.75 + blot * 0.25 + 0.06);
	float body = wet * smoothstep(0.0, 0.16 + bump * 0.12, edge + eaten);
	float rim = smoothstep(0.62, 0.95, across);
	vec3 ink = mix(ink_colour, vec3(0.40, 0.41, 0.45), wash * (0.35 + 0.65 * smoothstep(0.15, 0.8, edge)));
	ALBEDO = mix(ink, accent, clamp(max(rim * 0.75 + (1.0 - wet) * 0.2, coloured), 0.0, 1.0));
	ALBEDO = mix(ALBEDO, edge_colour, edged * smoothstep(0.55, 0.85, across + (blot - 0.5) * 0.3));
	ALPHA = body * (1.0 - age * age) * strength * (1.0 - wash * 0.25) * step(UV2.x, clock);
}
