shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mul, depth_draw_never;

// Scanline / refresh overlay multiplied over the phosphor PNG.
uniform sampler2D screen_tex : source_color, filter_linear;
uniform vec3 phosphor_tint = vec3(0.42, 0.78, 0.58);
uniform float brightness = 0.52;
uniform float anim_speed = 1.0;
uniform float scanline_strength = 0.22;
uniform float flicker_amt = 0.04;
uniform float roll_amt = 0.012;
uniform float glass_reflect = 0.07;
uniform float desat = 0.42;

void fragment() {
	float t = TIME * anim_speed;
	float scan = 0.5 + 0.5 * sin(UV.y * 520.0 + t * 8.0);
	float breath = 0.94 + 0.06 * sin(t * 1.7);
	float flick = 1.0 - flicker_amt * step(0.965, fract(sin(floor(t * 28.0) * 12.9898) * 43758.5453));
	float roll = 0.97 + 0.03 * sin((UV.y + t * roll_amt) * 40.0);
	float v = (1.0 - scanline_strength * scan) * breath * flick * roll;
	// Multiply pass: keep glass dark, let the PNG read through.
	ALBEDO = vec3(v);
	EMISSION = vec3(0.0);
	ALPHA = 1.0;
}
