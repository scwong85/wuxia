// The white cloth of a shadow play: two armies, and somebody in a mask who sits between them.
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "ink.gdshaderinc"

const float HALF_WIDTH = 3.1;
const float HEIGHT = 2.7;

varying vec2 spot;  // metres on the cloth, from the middle of its lower edge

void vertex() {
	spot = VERTEX.xy;
	float loose = 1.0 - VERTEX.y / HEIGHT;  // it hangs from above
	VERTEX.z += sin(TIME * 1.25 + VERTEX.x * 0.5) * 0.20 * loose + sin(TIME * 2.9 + VERTEX.x * 2.3) * 0.035 * loose;
}

// Inside below 0.
float line_to(vec2 p, vec2 a, vec2 b, float thick) {
	vec2 along = b - a;
	return length(p - a - along * clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0)) - thick;
}

float soldier(vec2 p, float which) {
	p.y -= 0.05 * abs(sin(TIME * 1.7 + which * 2.1));
	float body = line_to(p, vec2(0.0, 0.30), vec2(0.02, 0.85), 0.13 + 0.10 * smoothstep(0.8, 0.1, p.y));
	float head = length(p - vec2(0.03, 1.13)) - 0.11;
	float spear = line_to(p, vec2(0.10, 0.25), vec2(0.34, 1.95), 0.016);
	float point = line_to(p, vec2(0.34, 1.95), vec2(0.365, 2.12), 0.04);
	return min(min(body, head), min(spear, point));
}

void fragment() {
	float rough = texture(ink_noise, spot * 0.45).g - 0.5;
	float army = 9.0;
	float side = abs(spot.x);
	for (int i = 0; i < 4; i++) {
		army = min(army, soldier(vec2(2.75 - float(i) * 0.50 - side, spot.y), float(i) + step(spot.x, 0.0) * 5.0));
	}
	vec2 p = spot - vec2(0.0, 0.1);
	float sits = min(line_to(p, vec2(0.0, 0.25), vec2(0.0, 0.72), 0.19), min(line_to(p, vec2(-0.36, 0.10), vec2(0.36, 0.10), 0.13), length(p - vec2(0.0, 1.08)) - 0.17));
	float dark = smoothstep(0.03, -0.03, min(army, sits) + rough * 0.06);
	float mask = smoothstep(0.02, -0.02, length((p - vec2(0.0, 1.07)) * vec2(1.25, 1.0)) - 0.115);
	dark *= 1.0 - mask;
	// Bright behind the middle, and folds that run down.
	float fold = sin(spot.x * 7.0 + sin(TIME * 1.25 + spot.x * 0.5) * 1.5) * 0.03;
	vec3 cloth = vec3(0.97, 0.93, 0.82) * (1.0 - 0.16 * smoothstep(0.5, 3.3, length(spot - vec2(0.0, 1.1))) + fold + rough * 0.05);
	float edge = min(min(HALF_WIDTH - side, spot.y), HEIGHT - spot.y);
	vec3 paint = mix(cloth, ink_colour * 1.5, dark * 0.86);
	paint = mix(ink_colour, paint, smoothstep(0.015, 0.035, edge));
	ALBEDO = fade_out(on_paper(paint, FRAGCOORD.xy), length(VERTEX));
}
