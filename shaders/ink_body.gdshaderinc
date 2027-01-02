// Shared by ink.gdshader (people) and scenery.gdshader (what may hide them).
uniform vec3 light_from = vec3(-0.45, 0.8, 0.4);
uniform vec3 accent_colour : source_color = vec3(0.36, 0.62, 0.50);
uniform float pigment : hint_range(0.0, 1.0) = 1.0;  // 0 is plain ink
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;
instance uniform float glaze : hint_range(0.0, 1.0) = 0.0;  // frost

varying vec3 place;

#ifdef REEDS
uniform vec4 movers[12];  // x, z, how much the reeds shake there, and how far around
uniform int moving = 0;

void vertex() {
	place = VERTEX;
	vec3 foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float up = max(VERTEX.y - foot.y, 0.0) * 0.42;
	vec2 lean = vec2(0.24, 0.07) * (sin(TIME * 1.25 - foot.x * 0.17 - foot.z * 0.06) + 0.3 * sin(TIME * 2.9 + foot.x * 1.7 + foot.z * 2.3));
	for (int i = 0; i < moving; i++) {
		vec2 off = foot.xz - movers[i].xy;
		float near = 1.0 - smoothstep(0.1, movers[i].w, length(off));
		lean += (off / max(length(off), 0.05) * 1.25 + vec2(0.30, 0.18) * sin(TIME * 21.0 + foot.x * 5.0)) * near * movers[i].z;
	}
	lean *= up * up;
	VERTEX.xz += lean;
	VERTEX.y -= dot(lean, lean) * 0.30;
}
#elif defined(CANES)
instance uniform float wind = 0.0;  // 1 for what stands rooted

void vertex() {
	place = VERTEX;
	vec3 foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float up = max(VERTEX.y - foot.y, 0.0) * 0.14;
	vec2 lean = vec2(0.30, 0.10) * (sin(TIME * 0.9 - foot.x * 0.11 - foot.z * 0.05) + 0.25 * sin(TIME * 2.3 + foot.x * 1.3 + foot.z * 2.1));
	VERTEX.xz += lean * up * up * wind;
}
#else
void vertex() {
	place = VERTEX;
}
#endif

void fragment() {
#ifdef SEE_THROUGH
	if (hides_the_hero(VERTEX, FRAGCOORD.xy, (VIEW_MATRIX * vec4(hero_at, 1.0)).xyz)) discard;
#endif
#ifdef CANES  // nothing hangs before the eye of whoever looks down between the tops
	if (texture(ink_noise, FRAGCOORD.xy * vec2(0.0011, 0.011)).b > smoothstep(4.0, 9.5, -VERTEX.z) * 1.02) discard;
#endif
	vec3 light = normalize((VIEW_MATRIX * vec4(light_from, 0.0)).xyz);
	float lit = dot(normalize(NORMAL), light) * 0.5 + 0.5;
	// The blots push the edge between two tones back and forth, like a wet brush.
	lit += (texture(ink_noise, place.xy * 0.45 + place.z * 0.3).g - 0.5) * 0.22;
	float shade = 0.34 + 0.33 * smoothstep(0.36, 0.40, lit) + 0.33 * smoothstep(0.60, 0.64, lit);
#ifdef REEDS  // thin blades have no side in the shade, only a wash here and there
	shade = 0.80 + 0.20 * smoothstep(0.40, 0.55, texture(ink_noise, place.xz * 0.11).g);
#endif
	vec3 paint = pow(COLOR.rgb, vec3(1.6));
	paint = mix(paper_colour * dot(paint, vec3(0.3, 0.6, 0.1)) * 1.1, paint, pigment);
	vec3 colour = mix(ink_colour, paint, shade);
	colour = mix(colour, accent_colour * (0.45 + 0.75 * shade), UV.x);
	colour = fade_out(on_paper(colour, FRAGCOORD.xy), length(VERTEX));
	colour = mix(colour, mix(vec3(0.10, 0.24, 0.42), vec3(0.72, 0.86, 0.95), shade), glaze);
	ALBEDO = mix(colour, vec3(1.0), flash);
}
