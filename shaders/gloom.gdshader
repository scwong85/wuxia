// The night around a duel: dark ink from the edges, and a pool of lamplight around the hero.
shader_type canvas_item;

uniform sampler2D ink_noise : filter_linear_mipmap, repeat_enable;
uniform float depth = 0.0;
uniform vec2 centre = vec2(0.5);
uniform float aspect = 1.78;

void fragment() {
	vec2 way = (UV - centre) * vec2(aspect, 1.0);
	float rough = texture(ink_noise, UV * 0.8 + TIME * 0.006).g - 0.5;
	float dark = smoothstep(0.22, 0.75, length(way) + rough * 0.22);
	COLOR = vec4(0.06, 0.055, 0.09, dark * depth);
}
