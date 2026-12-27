// Needles of ink that fall, stand in the ground for a moment and run off. INSTANCE_CUSTOM: birth, seconds to fall, length, shape number.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;
#include "ink.gdshaderinc"

uniform float clock = 0.0;
uniform float stands = 0.42;
varying float left;
varying float number;

void vertex() {
	float time = clock - INSTANCE_CUSTOM.x;
	float fall = clamp(time / INSTANCE_CUSTOM.y, 0.0, 1.0);
	float after = clamp((time - INSTANCE_CUSTOM.y) / stands, 0.0, 1.0);
	number = INSTANCE_CUSTOM.w;
	left = 1.0 - after;
	float size = INSTANCE_CUSTOM.z * step(0.0, time) * step(after, 0.999);
	vec3 ground = MODEL_MATRIX[3].xyz;
	// All lean the same way, as rain in a painting does.
	vec3 up = normalize(vec3(0.16, 1.0, 0.05));
	vec3 foot = ground + up * (1.0 - fall) * 9.0;
	vec3 side = normalize(cross(up, (INV_VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz));
	vec3 place = foot + up * UV.y * size * (1.0 + 0.9 * (1.0 - fall)) + side * (UV.x - 0.5) * 0.17 * step(0.001, size);
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	COLOR = COLOR;
}

void fragment() {
	float edge = abs(UV.x * 2.0 - 1.0);
	float width = smoothstep(0.0, 0.16, UV.y) * (1.0 - 0.75 * UV.y);  // a point below, thin above
	float hair = texture(ink_noise, vec2(UV.x * 0.4 + number * 0.31, UV.y * 0.16 + number)).b;
	float dry = smoothstep(0.35, 1.0, UV.y) * 0.75 + (1.0 - left) * 1.1;
	ALBEDO = mix(ink_colour, COLOR.rgb, COLOR.a * smoothstep(0.25, 0.9, UV.y + hair * 0.3));
	ALPHA = (1.0 - smoothstep(width - 0.18, width + 0.02, edge)) * smoothstep(dry - 0.35, dry, hair + 0.35) * COLOR.a;
}
