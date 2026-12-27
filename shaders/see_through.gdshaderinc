// Leaves only loose brush hairs of whatever stands between the camera and the hero.
uniform vec3 hero_at = vec3(0.0, -1000.0, 0.0);

bool hides_the_hero(vec3 place, vec2 pixel, vec3 hero) {
	if (place.z < hero.z + 0.9) return false;
	vec2 off = (place.xy / -place.z - hero.xy / -hero.z) * -hero.z;
	float rough = texture(ink_noise, pixel / 300.0).g - 0.5;
	float open = 1.0 - smoothstep(1.5, 2.3, length(off * vec2(1.0, 0.85)) + rough * 1.2);
	float hair = texture(ink_noise, pixel * vec2(0.0011, 0.011)).b;
	return open > 0.02 && hair < 0.35 + open * 0.55;
}
