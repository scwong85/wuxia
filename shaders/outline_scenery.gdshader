// The outline of scenery. It opens around the hero like the scenery itself.
// A slightly larger copy seen from behind. The width wanders like a brush under changing pressure.
shader_type spatial;
render_mode unshaded, cull_front;
#include "ink.gdshaderinc"
#include "see_through.gdshaderinc"

uniform float width = 0.0022;  // part of the screen height at 1.0

void vertex() {
	float pressure = 0.55 + 0.9 * textureLod(ink_noise, VERTEX.xy * 0.35 + VERTEX.z * 0.21, 0.0).g;
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec2 push = (PROJECTION_MATRIX * vec4(MODELVIEW_NORMAL_MATRIX * NORMAL, 0.0)).xy;
	push = normalize(push + vec2(1e-5)) * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	clip.xy += push * width * 2.0 * pressure * UV.y * clip.w;
	POSITION = clip;
}

void fragment() {
	if (hides_the_hero(VERTEX, FRAGCOORD.xy, (VIEW_MATRIX * vec4(hero_at, 1.0)).xyz)) discard;
	ALBEDO = fade_out(ink_colour, length(VERTEX));
}
