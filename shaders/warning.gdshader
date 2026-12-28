// Where an enemy is about to strike, painted on the ground and never hidden.
// INSTANCE_CUSTOM: shape (0 arc, 1 strip, 2 circle), half angle, half width or the safe middle, progress, size in dm + strength.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled;
#include "ink.gdshaderinc"

varying flat vec4 kind;
varying flat vec4 paint;
varying flat float wide;  // metres from the middle to the edge

void vertex() {
	kind = INSTANCE_CUSTOM;
	paint = COLOR;
	wide = floor(INSTANCE_CUSTOM.w) * 0.1;
	kind.w = fract(INSTANCE_CUSTOM.w);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;  // y points ahead
	float rough = (texture(ink_noise, UV * 0.7 + kind.y).g - 0.5) * 0.12;
	float far = length(at);
	float inside;  // positive within the shape, in shares of its size
	float along = far;
	if (kind.x < 0.5) {
		inside = min(1.0 - far, (kind.y - abs(atan(at.x, at.y))) * max(far, 0.05));
	} else if (kind.x < 1.5) {
		inside = min(min(1.0 - at.y, at.y + 0.02), kind.y - abs(at.x));
		along = at.y;
	} else {
		inside = 1.0 - far;
		if (kind.y > 0.01) {
			inside = min(inside, far - kind.y);  // a ring: its middle is safe
		}
	}
	float body = smoothstep(0.0, 0.02, inside + rough * 0.15);
	float edge = body * (1.0 - smoothstep(0.03, 0.10, (inside + rough * 0.25) * wide));
	float filled = body * (1.0 - smoothstep(-0.02, 0.02, along + rough - kind.z));
	float dry = 0.75 + 0.5 * texture(ink_noise, UV * vec2(2.2, 0.5)).b;
	ALBEDO = paint.rgb;
	ALPHA = clamp(edge * 0.85 + filled * 0.38 * dry + body * 0.10, 0.0, 0.9) * kind.w;
}
