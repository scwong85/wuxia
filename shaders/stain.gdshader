// Ink on the ground: blots that spread and fade, and the soft shadow under each person.
// INSTANCE_CUSTOM: birth time, life (0 = a shadow that stays), shape number, darkness.
shader_type spatial;
render_mode unshaded, depth_draw_never;
#include "ink.gdshaderinc"

uniform float clock = 0.0;
varying float age;
varying flat vec3 kind;
varying flat vec4 paint;  // COLOR: tint, and how strongly

void vertex() {
	paint = COLOR;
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
	if (kind.y > 20.0) {  // frost: a star of cracks
		float turn = atan(at.y, at.x);
		float spike = abs(fract(turn * 7.0 / 6.2832 + fine * 0.5) - 0.5) * 2.0;
		splat = (1.0 - smoothstep(0.55, 0.75, length(at) + spike * 0.5 + fine * 0.3)) * (0.45 + 0.55 * smoothstep(0.35, 0.0, spike));
	} else if (kind.y > 10.0) {  // a ring that runs outwards
		float ring = age * 1.6;
		splat = smoothstep(0.24, 0.0, abs(length(at) + blot * 0.18 - min(ring, 0.70)));
	}
	ALBEDO = mix(ink_colour, paint.rgb, paint.a);
	ALPHA = (kind.x > 0.0 ? splat * (1.0 - smoothstep(0.45, 1.0, age)) : shadow) * kind.z
			* (1.0 - smoothstep(fade_distance.x, fade_distance.y, length(VERTEX)));
}
