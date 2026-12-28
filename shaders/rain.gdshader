// Needles of ink that fall, stand in the ground for a moment and run off. INSTANCE_CUSTOM: birth, seconds to fall, length, shape number.
// Shape numbers below 1 are rain. The others are pictures of the sheet, in the order of InkRain.KINDS, each with its own way to move.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;
#include "ink.gdshaderinc"

uniform float clock = 0.0;
uniform float stands = 0.42;
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;  // red: ink, blue: ink, colour, paper
const vec2 PICTURES = vec2(6.0, 4.0);
// From how high it falls, how it sways, how it spins, how high it hops up from the ground.
const vec4 MOVES[22] = {
	vec4(9.0, 0.0, 0.0, 0.0), vec4(4.6, 0.55, 1.0, 0.0), vec4(1.5, 0.55, 0.1, 0.0), vec4(0.0, 0.25, 0.1, 1.25), vec4(3.0, 0.22, 0.6, 0.0),
	vec4(0.0, 0.2, 1.0, 1.3), vec4(0.0, 0.3, 0.12, 0.35), vec4(3.2, 0.25, 0.3, 0.0), vec4(0.3, 0.5, 0.1, 0.8), vec4(2.4, 0.0, 0.2, 0.0),
	vec4(0.0, 0.15, 0.5, 1.7), vec4(0.0, 0.3, 1.0, 1.1), vec4(0.0, 0.15, 0.7, 0.9), vec4(0.0, 0.2, 0.08, 1.3), vec4(0.0, 0.25, 1.2, 1.2),
	vec4(4.4, 0.0, 0.0, 0.0), vec4(2.8, 0.7, 0.4, 0.0), vec4(3.2, 0.7, 0.9, 0.0), vec4(3.2, 0.9, 0.25, 0.0), vec4(0.0, 0.35, 0.2, 0.7),
	vec4(3.0, 0.0, 0.02, 0.0), vec4(3.0, 0.0, 0.02, 0.0)
};
// Metres that the wind carries it along x and z.
const vec2 SLANT[22] = {
	vec2(0.0), vec2(0.0), vec2(0.6, 0.0), vec2(0.0), vec2(3.4, 0.7), vec2(0.0), vec2(0.3, 0.0), vec2(1.6, 0.3), vec2(0.0), vec2(0.0),
	vec2(0.0), vec2(0.0), vec2(0.0), vec2(0.0), vec2(0.0), vec2(2.0, 0.0), vec2(1.2, 0.2), vec2(0.5, 0.1), vec2(0.7, 0.0), vec2(0.5, 0.0),
	vec2(0.0), vec2(0.0)
};
varying float left;
varying flat float number;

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
	if (number >= 1.0) {
		int what = int(number);
		vec4 moves = MOVES[what];
		float chance = fract(number);
		float phase = chance * 97.0;
		vec2 wind = SLANT[what] * (1.0 - fall);
		vec3 middle = ground + vec3(-wind.x, 0.0, -wind.y);
		middle += vec3(sin(time * 3.1 + phase), 0.0, cos(time * 2.3 + phase * 1.7)) * moves.y * (1.0 - fall * 0.7);
		middle.y += 0.10 + (1.0 - fall) * moves.x * (0.75 + 0.5 * chance) + moves.w * (0.5 + chance) * 4.0 * fall * (1.0 - fall);
		float spin = (time * (2.0 + 3.0 * chance) * (1.0 - after) + phase) * moves.z;
		vec2 corner = (UV - 0.5) * vec2(1.0, -1.0) * size;
		if (moves.z >= 0.8) {
			corner.y *= 0.6 + 0.4 * sin(spin * 1.3);
		} else if (moves.z == 0.0) {  // it points where it comes from
			spin = (VIEW_MATRIX * vec4(SLANT[what].x, 0.0, 0.0, 0.0)).x * -0.26;
		}
		corner = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * corner;
		VERTEX = (VIEW_MATRIX * vec4(middle, 1.0)).xyz + vec3(corner, 0.0);
	} else {
		vec3 place = foot + up * UV.y * size * (1.0 + 0.9 * (1.0 - fall)) + side * (UV.x - 0.5) * 0.17 * step(0.001, size);
		VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	}
}

void fragment() {
	if (number >= 1.0) {
		float what = floor(number) - 1.0;
		vec2 cell = vec2(mod(what, PICTURES.x), floor(what / PICTURES.x));
		vec3 picture = texture(sheet, (cell + UV) / PICTURES).rgb;
		ALBEDO = mix(mix(ink_colour, COLOR.rgb, min(picture.b * 2.0, 1.0)), paper_colour * 1.06, max(picture.b * 2.0 - 1.0, 0.0));
		ALPHA = picture.r * COLOR.a * smoothstep(0.0, 0.5, left);
	} else {
		float hair = texture(ink_noise, vec2(UV.x * 0.4 + number * 0.31, UV.y * 0.16 + number)).b;
		float edge = abs(UV.x * 2.0 - 1.0);
		float width = smoothstep(0.0, 0.16, UV.y) * (1.0 - 0.75 * UV.y);  // a point below, thin above
		float dry = smoothstep(0.35, 1.0, UV.y) * 0.75 + (1.0 - left) * 1.1;
		ALBEDO = mix(ink_colour, COLOR.rgb, COLOR.a * smoothstep(0.25, 0.9, UV.y + hair * 0.3));
		ALPHA = (1.0 - smoothstep(width - 0.18, width + 0.02, edge)) * smoothstep(dry - 0.35, dry, hair + 0.35) * COLOR.a;
	}
}
