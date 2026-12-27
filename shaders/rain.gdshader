// Needles of ink that fall, stand in the ground for a moment and run off. INSTANCE_CUSTOM: birth, seconds to fall, length, shape number.
// Shape numbers of 2 and more are flakes: snow, leaves or sparks that sway down.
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
	if (number >= 2.0) {
		float phase = number * 43.0;
		vec3 sway = vec3(sin(time * 3.1 + phase), 0.0, cos(time * 2.3 + phase * 1.7)) * 0.55 * (1.0 - fall);
		float spin = time * (3.0 + 4.0 * fract(phase)) * (1.0 - after) + phase;
		vec2 corner = (UV - 0.5) * size * vec2(1.0, 0.55 + 0.45 * sin(spin * 1.3));
		corner = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * corner;
		vec3 middle = ground + sway + vec3(0.0, 0.12 + (1.0 - fall) * 4.6, 0.0);
		VERTEX = (VIEW_MATRIX * vec4(middle, 1.0)).xyz + vec3(corner, 0.0);
	} else {
	vec3 place = foot + up * UV.y * size * (1.0 + 0.9 * (1.0 - fall)) + side * (UV.x - 0.5) * 0.17 * step(0.001, size);
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	}
}

void fragment() {
	vec2 hair_at = number >= 2.0 ? UV * 0.3 + number : vec2(UV.x * 0.4 + number * 0.31, UV.y * 0.16 + number);
	float hair = texture(ink_noise, hair_at).b;
	if (number >= 2.0) {
		vec2 at = UV * 2.0 - 1.0;
		// A small leaf: two arcs that meet in points.
		float leaf = 1.0 - abs(at.x) * abs(at.x) - abs(at.y) * 1.25 + (hair - 0.5) * 0.35;
		ALBEDO = mix(ink_colour, COLOR.rgb, COLOR.a * smoothstep(0.2, 0.7, hair + 0.25));
		ALPHA = smoothstep(0.0, 0.12, leaf) * COLOR.a * smoothstep(0.0, 0.5, left);
	} else {
	float edge = abs(UV.x * 2.0 - 1.0);
	float width = smoothstep(0.0, 0.16, UV.y) * (1.0 - 0.75 * UV.y);  // a point below, thin above
	float dry = smoothstep(0.35, 1.0, UV.y) * 0.75 + (1.0 - left) * 1.1;
	ALBEDO = mix(ink_colour, COLOR.rgb, COLOR.a * smoothstep(0.25, 0.9, UV.y + hair * 0.3));
	ALPHA = (1.0 - smoothstep(width - 0.18, width + 0.02, edge)) * smoothstep(dry - 0.35, dry, hair + 0.35) * COLOR.a;
	}
}
