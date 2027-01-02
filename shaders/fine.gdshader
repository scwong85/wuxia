// The finely modelled heroes: the pigment of each role, soft brush tones, and over them what art/fine/paint.py has painted.
// Vertex colour: the pigment (sRGB). UV: accent and outline, as in ink.gdshader. UV2: place in the painted atlas.
shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D painted : filter_linear_mipmap_anisotropic, source_color;
uniform float painted_on = 0.0;  // how bright the cloth was that the picture was painted for; 0 keeps its colours
uniform sampler2D ink_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 light_from = vec3(-0.45, 0.62, 0.65);
varying vec3 place;
void vertex() { place = VERTEX; }
void fragment() {
	vec3 light = normalize((VIEW_MATRIX * vec4(light_from, 0.0)).xyz);
	float lit = dot(normalize(NORMAL), light) * 0.5 + 0.5;
	lit += (texture(ink_noise, place.xy * 0.9 + place.z * 0.6).g - 0.5) * 0.10;
	vec3 tone = COLOR.rgb;
	// Two washes, each with a soft wet edge. A wash deepens the pigment instead of only blackening it.
	float first = 1.0 - smoothstep(mix(0.40, 0.30, UV.x), 0.50, lit);
	float second = 1.0 - smoothstep(0.19, 0.27, lit);
	vec3 wash = tone * mix(vec3(0.80, 0.76, 0.78), tone / max(max(tone.r, max(tone.g, tone.b)), 0.02), 0.45);
	vec3 colour = mix(tone, wash, first * mix(0.62, 0.36, UV.x));
	colour = mix(colour, wash * 0.62, second * 0.60);
	vec4 brush = texture(painted, UV2);
	// Cloth of another dye: the brush only deepens or lightens it, so no blue stays on yellow.
	if (painted_on > 0.0) brush.rgb = tone * min(dot(brush.rgb, vec3(0.3, 0.59, 0.11)) / painted_on, 1.15);
	colour = mix(colour, brush.rgb * mix(1.0, 0.86, first), brush.a);
	float fibre = texture(ink_noise, FRAGCOORD.xy / 640.0).r - 0.5;
	ALBEDO = colour * (1.0 + fibre * 0.04);
}
