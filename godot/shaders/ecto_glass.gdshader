shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;

uniform vec3 glass_tint = vec3(0.18, 0.55, 0.32);
uniform vec3 rim_color = vec3(0.22, 0.92, 0.48);
uniform float rim_power = 2.6;
uniform float rim_energy = 0.55;
uniform float alpha_base = 0.18;
uniform float pulse = 0.0;

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	ALBEDO = glass_tint * 0.35;
	EMISSION = rim_color * fres * rim_energy * (0.85 + 0.15 * pulse);
	ALPHA = clamp(alpha_base + fres * 0.55, 0.0, 0.72);
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
