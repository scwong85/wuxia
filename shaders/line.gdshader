// Straight ink from one place to another. The first column of the transform is the way, the second how far the middle hangs.
// INSTANCE_CUSTOM: birth, life, width, number: 0 brush line, 1 rope, 2 thread, 3 beam, 4 cut, 5 chalk line on the ground.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;
#include "ink.gdshaderinc"

uniform float clock = 0.0;
varying float age;
varying float metres;
varying flat float number;
varying flat vec4 paint;

void vertex() {
	paint = COLOR;
	number = INSTANCE_CUSTOM.w;
	float time = clock - INSTANCE_CUSTOM.x;
	age = clamp(time / INSTANCE_CUSTOM.y, 0.0, 1.0);
	vec3 way = MODEL_MATRIX[0].xyz;
	metres = length(way);
	// It runs out from its start, quicker than the eye.
	float t = UV.x * smoothstep(0.0, 0.07, time);
	vec3 place = MODEL_MATRIX[3].xyz + way * t + MODEL_MATRIX[1].xyz * 4.0 * t * (1.0 - t);
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 side = normalize(cross(way + vec3(0.0, 0.0001, 0.0), eye - place));
	float shape = 1.0;
	if (number < 1.0) {
		shape = 0.35 + 0.65 * sin(min(UV.x * 1.25, 1.0) * 2.6);
	} else if (number >= 4.0 && number < 5.0) {
		shape = sin(UV.x * 3.1416);
	}
	place += side * (UV.y - 0.5) * INSTANCE_CUSTOM.z * shape * step(0.0, time) * step(age, 0.999);
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
}

void fragment() {
	float across = abs(UV.y * 2.0 - 1.0);
	float along = UV.x * metres;
	float hair = texture(ink_noise, vec2(along * 0.12 + number, UV.y * 0.3 + number * 3.1)).b;
	vec3 colour = mix(ink_colour, paint.rgb, 0.35);
	float body = 1.0 - smoothstep(0.7, 1.0, across);
	float dry = age * age * 1.2;
	if (number < 1.0) {
		body *= smoothstep(dry + UV.x * 0.35 - 0.2, dry + UV.x * 0.35 + 0.05, hair + 0.25);
		colour = mix(ink_colour, paint.rgb, smoothstep(0.55, 0.95, across) * 0.8);
	} else if (number < 2.0) {  // two strands around each other
		float twist = sin(along * 26.0 + UV.y * 5.0);
		colour = mix(ink_colour, mix(paint.rgb, paper_colour, 0.35), smoothstep(-0.2, 0.7, twist));
	} else if (number < 3.0) {
		colour = mix(paint.rgb, paper_colour, 0.55 * smoothstep(0.8, 1.0, sin(along * 3.0 - clock * 9.0)));
		body = 1.0 - smoothstep(0.55, 1.0, across);
	} else if (number < 4.0) {
		body = (1.0 - smoothstep(0.86, 0.94, across + (hair - 0.5) * 0.16)) * smoothstep(dry - 0.25, dry + 0.05, hair + 0.2);
		colour = mix(ink_colour, paint.rgb, smoothstep(0.62, 0.8, hair) * 0.55);
	} else if (number < 5.0) {
		colour = mix(paint.rgb, ink_colour, 1.0 - smoothstep(0.12, 0.35, across));
	} else {
		colour = ink_colour;
		body *= smoothstep(dry - 0.2, dry + 0.1, hair + 0.3);
	}
	ALBEDO = colour;
	ALPHA = body * paint.a * (1.0 - smoothstep(0.6, 1.0, age));
}
