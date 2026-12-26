// Characters and scenery in three ink tones. Vertex colour: red tone, green 内功 cloth, blue outline width.
shader_type spatial;
render_mode unshaded, cull_back;
#include "ink.gdshaderinc"

uniform vec3 light_from = vec3(-0.45, 0.8, 0.4);
uniform vec3 accent_colour : source_color = vec3(0.36, 0.62, 0.50);
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec3 light = normalize((VIEW_MATRIX * vec4(light_from, 0.0)).xyz);
	float lit = dot(normalize(NORMAL), light) * 0.5 + 0.5;
	// The blots push the edge between two tones back and forth, like a wet brush.
	lit += (texture(ink_noise, place.xy * 0.45 + place.z * 0.3).g - 0.5) * 0.22;
	float shade = 0.34 + 0.33 * smoothstep(0.36, 0.40, lit) + 0.33 * smoothstep(0.60, 0.64, lit);
	float tone = COLOR.r * shade;
	vec3 colour = mix(ink_colour, paper_colour, tone);
	colour = mix(colour, accent_colour * (0.45 + 0.75 * shade), COLOR.g);
	colour = fade_out(on_paper(colour, FRAGCOORD.xy), length(VERTEX));
	ALBEDO = mix(colour, vec3(1.0), flash);
}
