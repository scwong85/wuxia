// A tongue of fire, painted with vermilion that runs out into ochre.
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords;
#include "ink.gdshaderinc"

varying float up;

void vertex() {
	vec3 foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	up = COLOR.r;
	float beat = TIME * 7.0 + foot.x * 3.7 + foot.z * 2.1;
	VERTEX.x += (sin(beat) * 0.22 + 0.10 * sin(beat * 2.3)) * up * up;
	VERTEX.z += (0.35 + cos(beat * 1.3) * 0.18) * up * up;
	VERTEX.y += sin(beat * 1.7) * 0.28 * up;
}

void fragment() {
	float rough = texture(ink_noise, FRAGCOORD.xy / 190.0 - vec2(0.0, TIME * 0.35)).g;
	if (rough < up * 0.72 - 0.1) discard;
	vec3 colour = mix(vec3(0.62, 0.10, 0.05), vec3(0.93, 0.55, 0.16), smoothstep(0.15, 0.8, up + rough * 0.3 - 0.2));
	ALBEDO = fade_out(on_paper(colour, FRAGCOORD.xy), length(VERTEX));
}
