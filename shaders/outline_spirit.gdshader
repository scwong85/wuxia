// The outline of a creature of ink; see outline.gdshader.
shader_type spatial;
render_mode unshaded, cull_front;
#include "ink.gdshaderinc"
#include "spirit.gdshaderinc"

uniform float width = 0.0026;

varying vec3 rest;

void vertex() {
	rest = VERTEX;
	float pressure = 0.55 + 0.9 * textureLod(ink_noise, VERTEX.xy * 0.35 + VERTEX.z * 0.21, 0.0).g;
	bend(VERTEX, NORMAL, UV.x);
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec2 push = (PROJECTION_MATRIX * vec4(MODELVIEW_NORMAL_MATRIX * NORMAL, 0.0)).xy;
	push = normalize(push + vec2(1e-5)) * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	clip.xy += push * width * 2.0 * pressure * UV.y * clip.w;
	POSITION = clip;
}

void fragment() {
	float edge;
	if (missing(rest, edge)) discard;
	ALBEDO = ink_colour;
}
