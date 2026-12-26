// A brush stroke. UV: metres along, 0..1 across. UV2: birth time, 0..1 from tail to head.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "ink.gdshaderinc"

uniform vec3 accent_colour : source_color = vec3(0.36, 0.62, 0.50);
uniform float clock = 0.0;
uniform float life = 0.4;
uniform float strength = 1.0;

void fragment() {
	float age = clamp((clock - UV2.x) / life, 0.0, 1.0);
	float edge = 1.0 - abs(UV.y * 2.0 - 1.0);
	float hair = texture(ink_noise, vec2(UV.x * 0.09, UV.y * 0.33)).b;
	float blot = texture(ink_noise, vec2(UV.x * 0.35, UV.y * 0.6)).g;
	// The brush runs dry towards the tail, and the whole stroke breaks up as it ages.
	float dryness = mix(0.62, 0.02, smoothstep(0.0, 0.75, UV2.y)) + age * age * 1.15;
	float wet = smoothstep(dryness - 0.10, dryness + 0.10, hair * 0.75 + blot * 0.25 + 0.06);
	float body = wet * smoothstep(0.0, 0.16, edge + (blot - 0.5) * 0.22);
	float rim = smoothstep(0.62, 0.95, UV.y);
	ALBEDO = mix(ink_colour, accent_colour, rim * 0.75 + (1.0 - wet) * 0.2);
	ALPHA = body * (1.0 - age * age) * strength;
}
