// A figure of coloured mist: a dark brushed edge, a light middle, and gaps like a dry brush that grow until nothing is left.
// It is cut out instead of blended, so nothing has to be sorted.
shader_type spatial;
render_mode unshaded, cull_back;
#include "ink.gdshaderinc"

instance uniform vec3 mist : source_color = vec3(0.36, 0.62, 0.50);
instance uniform float gone : hint_range(0.0, 1.0) = 0.0;

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float hair = texture(ink_noise, vec2(place.x * 0.9 + place.z * 0.7, place.y * 0.16)).b;
	if (hair < 0.16 + gone * 0.9 - edge * 0.12) discard;
	vec3 colour = mix(mix(paper_colour, mist, 0.55), mist * 0.55, smoothstep(0.45, 0.75, edge));
	ALBEDO = fade_out(on_paper(colour, FRAGCOORD.xy), length(VERTEX));
}
