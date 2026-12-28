// Ink on the ground: blots that spread and fade, and the soft shadow under each person.
// INSTANCE_CUSTOM: birth time, life (0 = a shadow that stays), 10 x InkMarks.Mark + some chance, darkness.
shader_type spatial;
render_mode unshaded, depth_draw_never;
#include "ink.gdshaderinc"

uniform float clock = 0.0;
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;  // red: ink, green: when it appears, blue: ink, colour, paper
const vec2 PICTURES = vec2(6.0, 5.0);
varying float age;
varying flat vec3 kind;
varying flat vec4 paint;  // COLOR: tint, and how strongly

void vertex() {
	paint = COLOR;
	kind = INSTANCE_CUSTOM.yzw;
	age = kind.x > 0.0 ? clamp((clock - INSTANCE_CUSTOM.x) / kind.x, 0.0, 1.0) : 0.0;
	if (kind.x > 0.0) {
		VERTEX *= kind.y < 30.0 ? 0.55 + 0.45 * smoothstep(0.0, 0.05, age) : 1.0;
	}
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float blot = texture(ink_noise, UV * 0.22 + kind.y * 0.31).g - 0.5;
	float fine = texture(ink_noise, UV * 0.9 + kind.y * 0.17).g - 0.5;
	float far = length(at) + blot * 1.05 + fine * 0.25;
	float splat = (1.0 - smoothstep(0.50, 0.60, far)) * (0.72 + 0.28 * smoothstep(0.25, 0.5, far));
	float shadow = 1.0 - smoothstep(0.35, 0.95, length(at) + blot * 0.35);
	vec3 colour = mix(ink_colour, paint.rgb, paint.a);
	if (kind.y >= 30.0) {
		float number = floor(kind.y / 10.0) - 3.0;
		vec2 cell = vec2(mod(number, PICTURES.x), floor(number / PICTURES.x));
		vec3 picture = texture(sheet, (cell + UV) / PICTURES).rgb;
		float grown = age * kind.x / 0.38;
		splat = picture.r * smoothstep(picture.g - 0.16, picture.g, grown * 1.1) * smoothstep(-0.55, -0.15, fine + 0.55 - age * age * 1.1);
		colour = mix(mix(ink_colour, paint.rgb, min(picture.b * 2.0, 1.0) * paint.a), paper_colour * 1.05, max(picture.b * 2.0 - 1.0, 0.0));
	} else if (kind.y >= 20.0) {  // frost: a star of cracks
		float turn = atan(at.y, at.x);
		float spike = abs(fract(turn * 7.0 / 6.2832 + fine * 0.5) - 0.5) * 2.0;
		splat = (1.0 - smoothstep(0.55, 0.75, length(at) + spike * 0.5 + fine * 0.3)) * (0.45 + 0.55 * smoothstep(0.35, 0.0, spike));
	} else if (kind.y >= 10.0) {  // a ring that runs outwards
		float ring = age * 1.6;
		splat = smoothstep(0.24, 0.0, abs(length(at) + blot * 0.18 - min(ring, 0.70)));
	}
	ALBEDO = colour;
	ALPHA = (kind.x > 0.0 ? splat * (1.0 - smoothstep(0.45, 1.0, age)) : shadow) * kind.z
			* (1.0 - smoothstep(fade_distance.x, fade_distance.y, length(VERTEX)));
}
