shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float energy = 1.0;
uniform vec3 ring_color : source_color = vec3(0.7, 0.95, 1.0);
varying vec2 v_uv;

void vertex() { v_uv = UV; }

void fragment() {
	float r = length(v_uv - vec2(0.5)) * 2.0;
	float ring = smoothstep(0.72, 0.92, r) * (1.0 - smoothstep(0.92, 1.0, r));
	float inner = smoothstep(0.2, 0.9, r) * 0.18 * (1.0 - smoothstep(0.9, 1.0, r));
	float a = (ring + inner) * energy;
	EMISSION = mix(ring_color, vec3(1.0), ring * 0.6) * a * 1.25;
	ALBEDO = EMISSION; // Forward+ transparent pass ignores emission-only output; alpha scales it
	ALPHA = clamp(a, 0.0, 1.0);
}
