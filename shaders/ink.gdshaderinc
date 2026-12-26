// Shared by every ink material: paper, distance fade and the noise texture (see art/make_textures.py).
uniform sampler2D ink_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 ink_colour : source_color = vec3(0.105, 0.098, 0.115);
uniform vec3 paper_colour : source_color = vec3(0.929, 0.902, 0.839);
uniform float grain = 0.10;
uniform vec2 fade_distance = vec2(17.0, 33.0);

// The paper stays still on the screen, as if the scene were painted on it.
vec3 on_paper(vec3 colour, vec2 pixel) {
	float fibre = texture(ink_noise, pixel / 640.0).r - 0.5;
	return colour * (1.0 + fibre * grain);
}

// 留白: far things dissolve into bare paper.
vec3 fade_out(vec3 colour, float distance_to_eye) {
	return mix(colour, paper_colour, smoothstep(fade_distance.x, fade_distance.y, distance_to_eye));
}
