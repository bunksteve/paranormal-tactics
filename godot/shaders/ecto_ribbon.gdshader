shader_type spatial;
render_mode blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Ribbon meshes are authored in world space with the node at the origin.
// Swirl around the tank axis instead of rotating the node.
uniform vec3 tank_center = vec3(0.0, 9.8, -4.9);
uniform vec3 ecto_color = vec3(0.18, 0.92, 0.42);
uniform float swirl_speed = 0.7;
uniform float pulse = 1.0;
uniform float energy = 0.85;
uniform float anim_speed = 1.0;

void vertex() {
	vec3 p = VERTEX - tank_center;
	float a = TIME * swirl_speed * anim_speed;
	float s = sin(a);
	float c = cos(a);
	p = vec3(p.x * c - p.z * s, p.y + sin(TIME * 1.3 * anim_speed + p.y * 2.0) * 0.015, p.x * s + p.z * c);
	VERTEX = p + tank_center;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	vec3 col = ecto_color * (0.55 + 0.45 * fres) * pulse;
	ALBEDO = col * 0.2;
	EMISSION = col * energy;
	ALPHA = 0.72;
}
