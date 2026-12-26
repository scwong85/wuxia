// Ink drops. Each instance flies on its own: INSTANCE_CUSTOM is birth time, life, size and shape number.
// The instance's basis X holds the starting velocity.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;
#include "ink.gdshaderinc"

uniform float clock = 0.0;
varying float age;
varying float shape;

void vertex() {
	float time = clock - INSTANCE_CUSTOM.x;
	age = time / INSTANCE_CUSTOM.y;
	shape = INSTANCE_CUSTOM.w;
	vec3 speed = MODEL_MATRIX[0].xyz;
	vec3 place = MODEL_MATRIX[3].xyz + speed * time * (1.0 - 0.35 * age) + vec3(0.0, -7.0 * time * time, 0.0);
	place.y = max(place.y, 0.03);
	vec3 eye = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	vec3 going = (VIEW_MATRIX * vec4(speed + vec3(0.0, -14.0 * time, 0.0), 0.0)).xyz;
	vec2 along = normalize(going.xy + vec2(1e-4));
	float size = INSTANCE_CUSTOM.z * (1.0 - age * age) * step(0.0, age) * step(age, 1.0);
	float stretch = 1.0 + min(length(going.xy) * 0.16, 1.8);
	eye.xy += (along * VERTEX.x * stretch + vec2(-along.y, along.x) * VERTEX.y) * size;
	VERTEX = eye;
	COLOR = COLOR;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float rough = texture(ink_noise, UV * 0.13 + shape * 0.37).g - 0.5;
	ALBEDO = mix(ink_colour, COLOR.rgb, COLOR.a);
	ALPHA = 1.0 - smoothstep(0.62, 0.78, length(at) + rough * 0.6);
}
