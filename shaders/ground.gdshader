// Bare paper with pale washes. It never gets dark, so characters and danger stay readable.
shader_type spatial;
render_mode unshaded;
#include "ink.gdshaderinc"

uniform float pigment : hint_range(0.0, 1.0) = 1.0;

// What a zone paints on its ground: worn path, mud and sand in red, green and blue. See ZonePaint.
uniform sampler2D laid : filter_linear, repeat_disable, hint_default_black;
uniform float green = 0.0;  // farming country: meadows for the sand, ploughed fields for the mud
uniform vec2 laid_half = vec2(0.0);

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
	if (laid_half.x > 0.0) {
		vec2 off = vec2(texture(ink_noise, world.xz * 0.06).g, texture(ink_noise, world.zx * 0.06 + 0.37).g) - 0.5;
		vec3 what = texture(laid, (world.xz + off * 5.0) / (laid_half * 2.0) + 0.5).rgb;
		float mud = smoothstep(0.38, 0.62, what.g + (earth - 0.5) * 0.25);
		float sand = smoothstep(0.30, 0.62, what.b + (wash - 0.5) * 0.4);
		float path = smoothstep(0.28, 0.60, what.r + (wash - 0.5) * 0.3);
		colour = mix(colour, paper_colour * mix(vec3(0.99, 0.94, 0.80), vec3(0.86, 0.92, 0.72), green), sand * 0.75);
		// Ripples that the water has left in the sand.
		colour *= 1.0 - (1.0 - green) * sand * 0.10 * smoothstep(0.62, 0.78, texture(ink_noise, world.xz * vec2(0.035, 0.24)).b);
		// Mud, dried until it broke.
		if (green > 0.5) {
			float furrow = abs(fract((world.x + world.z * 0.35 + off.x * 0.5) * 0.85) - 0.5) * 2.0;
			colour = mix(colour, paper_colour * vec3(0.86, 0.78, 0.64) * (1.0 - 0.17 * smoothstep(0.45, 0.8, furrow)), mud * 0.9);
		} else if (mud > 0.01) {
			vec2 cell = world.xz * 0.75 + off * 1.6;
			vec2 id = floor(cell);
			float near = 9.0;
			float next = 9.0;
			for (int x = -1; x <= 1; x++) {
				for (int y = -1; y <= 1; y++) {
					vec2 there = id + vec2(float(x), float(y));
					float far = distance(cell, there + 0.15 + 0.7 * fract(sin(vec2(dot(there, vec2(12.7, 31.1)), dot(there, vec2(26.9, 18.3)))) * 437.5));
					next = min(next, max(far, near));
					near = min(near, far);
				}
			}
			vec3 dried = paper_colour * vec3(0.78, 0.74, 0.68) * (1.0 - 0.34 * (1.0 - smoothstep(0.02, 0.09, next - near)));
			colour = mix(colour, dried, mud);
		}
		colour = mix(colour, paper_colour * vec3(0.90, 0.85, 0.76) * (1.0 - 0.10 * dry), path * 0.85);
	}
	ALBEDO = fade_out(on_paper(colour, FRAGCOORD.xy), length(VERTEX));
}
