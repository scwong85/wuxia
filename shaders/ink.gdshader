// Characters and scenery, each pigment broken into three brush tones.
// Vertex colour: the pigment, stored as sRGB. UV: how much 内功 colour the cloth takes, outline width.
shader_type spatial;
render_mode unshaded, cull_back;
#include "ink.gdshaderinc"

uniform vec3 light_from = vec3(-0.45, 0.8, 0.4);
uniform vec3 accent_colour : source_color = vec3(0.36, 0.62, 0.50);
uniform float pigment : hint_range(0.0, 1.0) = 1.0;  // 0 is plain ink
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;
instance uniform float glaze : hint_range(0.0, 1.0) = 0.0;  // frost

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
	vec3 paint = pow(COLOR.rgb, vec3(1.6));
	paint = mix(paper_colour * dot(paint, vec3(0.3, 0.6, 0.1)) * 1.1, paint, pigment);
	vec3 colour = mix(ink_colour, paint, shade);
	colour = mix(colour, accent_colour * (0.45 + 0.75 * shade), UV.x);
	colour = fade_out(on_paper(colour, FRAGCOORD.xy), length(VERTEX));
	colour = mix(colour, mix(vec3(0.10, 0.24, 0.42), vec3(0.72, 0.86, 0.95), shade), glaze);
	ALBEDO = mix(colour, vec3(1.0), flash);
}
