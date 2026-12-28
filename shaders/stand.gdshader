// Upright pictures of ink that stand up for a moment. INSTANCE_CUSTOM: birth, life, size (negative: mirrored), picture + 32 * way to appear.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;
#include "ink.gdshaderinc"

uniform float clock = 0.0;
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;  // red: ink, blue: ink, colour, paper
const vec2 PICTURES = vec2(6.0, 5.0);
varying flat float picture;
varying float gone;
varying float strength;

void vertex() {
	float time = clock - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	float number = floor(INSTANCE_CUSTOM.w + 0.25);
	picture = mod(number, 32.0);
	int how = int(number / 32.0);
	float size = INSTANCE_CUSTOM.z * step(0.0, time) * step(time, life);
	float come = clamp(time / 0.17, 0.0, 1.0);
	float eased = 1.0 - (1.0 - come) * (1.0 - come);
	gone = smoothstep(0.6, 1.0, time / life);
	strength = smoothstep(0.0, 0.35, come);
	vec2 grow = vec2(1.0);
	float lift = 0.0;
	if (how == 0) {  // rises out of the ground
		grow = vec2(0.7 + 0.3 * eased, eased * (1.0 + 0.22 * sin(clamp((time - 0.10) / 0.22, 0.0, 1.0) * PI)));
	} else if (how == 1) {  // comes down from above
		lift = (1.0 - come * come) * 5.0;
		grow.x = 1.0 + 0.22 * exp(-max(time - 0.17, 0.0) * 14.0) * step(1.0, come);
		grow.y = 2.0 - grow.x;
	} else if (how == 2) {  // closes from outside
		grow = vec2(1.0 + 1.5 * (1.0 - eased));
	} else if (how == 3) {  // opens from the middle
		float open = 1.0 - pow(1.0 - clamp(time / 0.30, 0.0, 1.0), 3.0);
		grow = vec2(0.12 + 0.88 * open);
	} else {  // drifts
		lift = 0.07 * sin(time * 3.0 + picture);
		strength = come * come;
	}
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) + (INV_VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz * 0.6);
	vec3 side = normalize((INV_VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	vec3 place = MODEL_MATRIX[3].xyz + side * (UV.x - 0.5) * size * grow.x + up * ((1.0 - UV.y) * abs(size) * grow.y + lift);
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	if (how > 0) VERTEX.z += 0.8;  // before whoever stands there, not inside
}

void fragment() {
	vec2 cell = vec2(mod(picture, PICTURES.x), floor(picture / PICTURES.x));
	vec3 paint = texture(sheet, (cell + UV) / PICTURES).rgb;
	float hair = texture(ink_noise, UV * 0.45 + picture * 0.13).g;
	ALBEDO = mix(mix(ink_colour, COLOR.rgb, min(paint.b * 2.0, 1.0)), paper_colour * 1.06, max(paint.b * 2.0 - 1.0, 0.0));
	ALPHA = paint.r * COLOR.a * strength * smoothstep(gone * 1.2 - 0.25, gone * 1.2, hair + 0.02);
}
