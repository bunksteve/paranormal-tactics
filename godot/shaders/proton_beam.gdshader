shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Proton stream ribbon. Mesh runs along local +Z (length L, centered), local X/Y across.
// UV.x = 0..1 along the beam, UV.y = 0..1 across the ribbon.
uniform float beam_len = 3.0;
uniform float turbulence = 1.0;
uniform float intensity = 3.0;
uniform float seed = 0.0;
uniform float layer = 0.0; // 0 = white-gold core, 1 = orange sheath, 2 = cyan crackle arc
uniform float speed = 1.0;

varying float v_along;
varying float v_across;

float hash1(float n) { return fract(sin(n * 127.1 + seed * 31.7) * 43758.5453); }
float noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash1(i), hash1(i + 1.0), f);
}

void vertex() {
	v_along = UV.x;
	v_across = UV.y;
	float pin = sin(clamp(UV.x, 0.0, 1.0) * PI);
	pin = pow(pin, 0.65);
	float s = UV.x * beam_len; // meters along the beam
	float t = TIME * speed;
	float wx = 0.0;
	float wy = 0.0;
	if (layer < 1.5) {
		wx = sin(s * 9.0 - t * 11.0 + seed) * 0.030 + (noise1(s * 5.0 - t * 6.0) - 0.5) * 0.050;
		wy = cos(s * 7.5 - t * 9.0 + seed * 1.7) * 0.028 + (noise1(s * 4.0 + t * 5.0 + 7.0) - 0.5) * 0.050;
		if (layer > 0.5) { wx *= 1.35; wy *= 1.35; }
	} else {
		float seg = floor(s * 7.0 + t * 14.0);
		wx = (hash1(seg) - 0.5) * 0.30 + sin(s * 21.0 - t * 30.0) * 0.035;
		wy = (hash1(seg + 57.0) - 0.5) * 0.30 + cos(s * 17.0 + t * 26.0) * 0.035;
		wx += sin(s * 3.0 + t * 4.0 + seed) * 0.045;
		wy += cos(s * 2.6 - t * 3.5 + seed) * 0.045;
	}
	wx *= pin * turbulence;
	wy *= pin * turbulence;
	VERTEX.x += wx;
	VERTEX.y += wy;
}

void fragment() {
	float across = abs(v_across - 0.5) * 2.0;
	float t = TIME * speed;
	vec3 col;
	float a;
	if (layer < 0.5) {
		float core = pow(1.0 - across, 1.6);
		col = mix(vec3(1.0, 0.55, 0.12), vec3(1.0, 0.97, 0.82), pow(core, 1.4));
		float flick = 0.88 + 0.12 * sin(t * 47.0 + v_along * 30.0 + seed);
		a = core * flick;
	} else if (layer < 1.5) {
		float body = pow(1.0 - across, 1.1);
		float plasma = 0.75 + 0.25 * sin(v_along * beam_len * 14.0 - t * 18.0 + seed);
		col = mix(vec3(1.0, 0.18, 0.03), vec3(1.0, 0.62, 0.15), body);
		a = body * plasma * 0.85;
	} else {
		float line = pow(1.0 - across, 3.0);
		float crack = step(0.35, hash1(floor(v_along * beam_len * 7.0 + t * 14.0) + 3.0));
		col = mix(vec3(0.15, 0.45, 1.0), vec3(0.65, 0.95, 1.0), line);
		a = line * (0.35 + 0.65 * crack);
	}
	float ends = smoothstep(0.0, 0.03, v_along) * smoothstep(0.0, 0.03, 1.0 - v_along) * 0.6 + 0.4;
	EMISSION = col * intensity * a * ends;
	ALBEDO = EMISSION; // Forward+ transparent pass ignores emission-only output; alpha scales it
	ALPHA = clamp(a * ends, 0.0, 1.0);
}
