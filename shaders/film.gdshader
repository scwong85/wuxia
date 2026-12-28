// One painted layer of a film, see FilmPanel. Ink spreads over the paper, cloth and hair move, and the line is never quite still.
shader_type canvas_item;

uniform sampler2D ink_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D when : filter_linear;  // for writing: when each spot was laid, 0 to 1
uniform float reveal = 1.0;  // 0 is bare paper, 1 the whole picture
uniform int way = 0;  // 0 spreads from the middle, 1 to 4 run right, left, up, down, 5 follows `when`
uniform vec2 shape = vec2(1.0);  // how wide and tall the picture is, so that a blot is round
uniform float sway = 0.0;  // part of the width
uniform float pinned = 0.0;  // 0 the top stays where it is, 1 the bottom
uniform float clock = 0.0;
uniform float still = 0.0;  // 1: the line does not tremble
uniform float grain = 0.0;  // only for the paper itself

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 at = UV;
	float free = abs(at.y - pinned);
	at.x += sin(clock * 1.25 + at.y * 3.4) * sway * free * free + sin(clock * 2.3 + at.y * 7.0) * sway * 0.3 * free;
	float beat = floor(clock * 7.0);
	vec2 tremble = texture(ink_noise, UV * shape * 0.0012 + vec2(beat * 0.37, beat * 0.61)).rg - 0.5;
	at += tremble * (1.0 - still) * 4.0 * TEXTURE_PIXEL_SIZE;
	vec4 ink = texture(TEXTURE, at) * tint;
	if (grain > 0.0) {
		ink = tint;
		ink.rgb *= 1.0 + (texture(ink_noise, UV * shape / 620.0).r - 0.5) * grain;
	}
	if (reveal < 1.0) {
		float cloud = texture(ink_noise, UV * shape / 900.0).g * 0.6 + texture(ink_noise, UV * shape / 240.0).g * 0.4;
		float order;
		if (way == 5) {
			order = texture(when, UV).r;
			ink.a *= step(order, reveal);
		} else {
			vec2 from = (UV - 0.5) * shape / max(shape.x, shape.y);
			order = way == 0 ? length(from) * 1.5 : way == 1 ? UV.x : way == 2 ? 1.0 - UV.x : way == 3 ? 1.0 - UV.y : UV.y;
			order = order * 0.72 + cloud * 0.42 - 0.08;
			float wet = smoothstep(order, order + 0.10, reveal * 1.16);
			// Where the water has just arrived the pigment is darker.
			ink.rgb = mix(ink.rgb * 0.55, ink.rgb, grain > 0.0 ? 1.0 : smoothstep(0.5, 1.0, wet));
			ink.a *= wet;
		}
	}
	COLOR = ink;
}
