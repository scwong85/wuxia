// A creature made of ink, let loose by a form.
shader_type spatial;
render_mode unshaded, cull_back;
#include "ink.gdshaderinc"
#include "spirit.gdshaderinc"

uniform vec3 light_from = vec3(-0.45, 0.8, 0.4);
uniform float soak = 1.0;  // how much black runs into the colour
uniform vec3 body_colour : source_color = vec3(0.16, 0.15, 0.18);
uniform vec3 mane_colour : source_color = vec3(0.36, 0.62, 0.50);
uniform vec3 scale_colour : source_color = vec3(0.60, 0.58, 0.55);

varying vec3 rest;

void vertex() {
	rest = VERTEX;
	bend(VERTEX, NORMAL, UV.x);
}

void fragment() {
	float edge;
	if (missing(rest, edge)) discard;
	vec3 light = normalize((VIEW_MATRIX * vec4(light_from, 0.0)).xyz);
	float lit = dot(normalize(NORMAL), light) * 0.5 + 0.5;
	float s = -rest.x;
	// The ink still runs through it.
	float flow = texture(ink_noise, vec2(s * 0.16 + clock * 0.55, rest.y * 0.35 + rest.z * 0.35)).g;
	lit += (flow - 0.5) * 0.42;
	float shade = 0.34 + 0.33 * smoothstep(0.36, 0.40, lit) + 0.33 * smoothstep(0.60, 0.64, lit);
	float hide = 1.0 - smoothstep(0.24, 0.36, COLOR.r);
	vec3 paint = mix(pow(COLOR.rgb, vec3(1.6)), body_colour, hide);
	paint = mix(paint, mane_colour, UV.x);
	// Rows of scales, each a small arc, drawn with a drier brush.
	float around = atan(rest.z, rest.y) / 6.2832 * 14.0;
	vec2 cell = vec2(s * 5.2, around);
	cell.y += 0.5 * mod(floor(cell.x), 2.0);
	vec2 in_cell = fract(cell) - vec2(0.0, 0.5);
	float arc = smoothstep(0.13, 0.05, abs(length(in_cell * vec2(1.0, 1.1)) - 0.62));
	paint = mix(paint, scale_colour, arc * hide * step(1.35, s) * (0.35 + 0.65 * flow) * 0.85);
	// Wet ink pools in some places and bleeds out of others, and the colour sinks into black towards the tail.
	float pool = texture(ink_noise, vec2(s * 0.07 - clock * 0.12, rest.y * 0.22 + rest.z * 0.22 + 0.4)).g;
	paint = mix(paint, ink_colour, clamp(smoothstep(0.50, 0.74, pool) * 0.75 * soak + smoothstep(5.0, 11.0, s) * 0.55 * soak, 0.0, 0.88) * max(hide, UV.x * 0.5));
	paint = mix(paint, paper_colour, smoothstep(0.40, 0.24, pool) * 0.30 * hide);
	vec3 colour = mix(ink_colour, paint, shade);
	colour = mix(colour, mix(mane_colour, vec3(1.0), 0.25), edge * edge);
	ALBEDO = mix(on_paper(colour, FRAGCOORD.xy), paper_colour, 0.6 * smoothstep(fade_distance.x, fade_distance.y, length(VERTEX)));
}
