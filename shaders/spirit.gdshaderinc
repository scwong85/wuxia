// A creature of ink (art/blender/build_spirits.py), bent along the way it flew. Its mesh lies along -x, nose at 0.
const int BONES = 48;  // must match Spirit.BONES
uniform vec3 spine[BONES];  // points on the way it flew, SPACING apart, the nose first
uniform float spacing = 0.25;
uniform float size = 1.0;
uniform float grown = 100.0;  // metres of it that have left the weapon
uniform float gone = 0.0;  // 0..1: dissolving, from the tail to the head
uniform float clock = 0.0;
uniform float flap = 0.0;  // how far wings and fins beat
uniform float beat = 11.0;

vec3 spine_at(float s) {
	float at = clamp(s / spacing, 0.0, float(BONES) - 1.001);
	int i = int(at);
	return mix(spine[i], spine[i + 1], at - float(i));
}

void bend(inout vec3 vertex, inout vec3 normal, float mane) {
	float wing = max(abs(vertex.z) - 0.12, 0.0);
	vertex.y += flap * wing * sin(clock * beat - wing * 1.2);
	vertex.z *= 1.0 - 0.12 * flap * step(0.001, wing);
	vertex *= size;
	float s = -vertex.x;
	// The head stays in one piece, so it looks where it goes and does not fold.
	float held = max(s, 0.75 * size);
	vec3 centre = spine_at(held);
	vec3 way = normalize(spine_at(held - 0.45) - spine_at(held + 0.45) + vec3(0.0, 0.0, 1e-5));
	centre += way * (held - s);
	vec3 side = normalize(cross(way, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, way);
	// Manes and whiskers wave, the body does not.
	float loose = mane * smoothstep(0.0, 1.6, s) * 0.10;
	vec2 across = vertex.zy + loose * vec2(sin(s * 3.1 - clock * 11.0), cos(s * 2.6 - clock * 9.0));
	// It pours out of the weapon as a thin line of ink.
	across *= smoothstep(-0.1, 1.8, grown - s);
	vertex = centre + side * across.x + up * across.y;
	normal = normalize(way * normal.x + side * normal.z + up * normal.y);
}

// True where the ink has not come yet, or has already gone. `edge` is near 1 at the border.
bool missing(vec3 rest, out float edge) {
	float blot = texture(ink_noise, rest.xy * vec2(0.22, 0.5) + rest.z * 0.31).g;
	float s = -rest.x;
	// The brush runs dry towards the tail: the body breaks into hairs.
	float hair = texture(ink_noise, vec2(s * 0.045 - clock * 0.03, atan(rest.z, rest.y) * 0.21)).b;
	float dry = smoothstep(5.0, 10.5, s) * 0.62;
	float left = (1.0 - gone) * 1.5 - 0.25 - (s / 11.0) * 0.35 + 0.1;
	float young = smoothstep(0.0, 2.2, grown - s * size);
	float keep = min(min(left, young * 1.3 - 0.1) - blot, (hair * 0.75 + blot * 0.25 + 0.10 - dry) * 1.6);
	edge = 1.0 - smoothstep(0.0, 0.16, keep);
	return keep < 0.0;
}
