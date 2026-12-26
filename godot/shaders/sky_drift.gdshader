shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D sky_tex : source_color, filter_linear_mipmap;
uniform float drift = 0.004;
uniform float cloud_band_top = 0.62;
uniform float cloud_band_bot = 0.18;

void fragment() {
	vec2 uv = UV;
	// Drift only the cloud/sky band; keep the moon and skyline planted.
	float band = smoothstep(cloud_band_bot, cloud_band_bot + 0.08, uv.y)
		* (1.0 - smoothstep(cloud_band_top, cloud_band_top + 0.1, uv.y));
	uv.x = fract(uv.x + TIME * drift * band);
	vec3 col = texture(sky_tex, uv).rgb;
	ALBEDO = col;
	EMISSION = col * 0.85;
}
