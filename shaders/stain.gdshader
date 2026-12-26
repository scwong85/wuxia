// Ink on the ground: blots that spread and fade, and the soft shadow under each person.
// INSTANCE_CUSTOM: birth time, life (0 = a shadow that stays), shape number, darkness.
shader_type spatial;
render_mode unshaded, depth_draw_never;
#include "ink.gdshaderinc"

uniform float clock = 0.0;
varying float age;
varying flat vec3 kind;

void vertex() {
	kind = INSTANCE_CUSTOM.yzw;
	age = kind.x > 0.0 ? clamp((clock - INSTANCE_CUSTOM.x) / kind.x, 0.0, 1.0) : 0.0;
	if (kind.x > 0.0) {
		VERTEX *= 0.55 + 0.45 * smoothstep(0.0, 0.05, age);
	}
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float blot = texture(ink_noise, UV * 0.22 + kind.y * 0.31).g - 0.5;
	float fine = texture(ink_noise, UV * 0.9 + kind.y * 0.17).g - 0.5;
	float far = length(at) + blot * 1.05 + fine * 0.25;
	float splat = (1.0 - smoothstep(0.50, 0.60, far)) * (0.72 + 0.28 * smoothstep(0.25, 0.5, far));
	float shadow = 1.0 - smoothstep(0.35, 0.95, length(at) + blot * 0.35);
	ALBEDO = ink_colour;
	ALPHA = (kind.x > 0.0 ? splat * (1.0 - smoothstep(0.45, 1.0, age)) : shadow) * kind.z
			* (1.0 - smoothstep(fade_distance.x, fade_distance.y, length(VERTEX)));
}
