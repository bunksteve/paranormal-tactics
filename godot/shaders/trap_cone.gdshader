shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Upward ghost-trap capture cone. CylinderMesh: UV.y 0 at top, 1 at bottom.
uniform float energy = 1.0;
uniform vec3 base_color : source_color = vec3(0.55, 0.95, 1.0);
uniform vec3 streak_color : source_color = vec3(1.0, 0.78, 0.35);

varying vec3 v_local;
varying float v_h;

void vertex() {
	v_local = VERTEX;
	v_h = 1.0 - UV.y; // 0 at bottom (trap), 1 at top
}

void fragment() {
	// soft edges: faces seen edge-on (silhouette) fade out, faces toward camera stay soft
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float soft = 0.25 + 0.75 * pow(ndv, 1.1);
	float vert = pow(1.0 - clamp(v_h, 0.0, 1.0), 1.25);
	float ang = atan(v_local.x, v_local.z);
	float streak = pow(0.5 + 0.5 * sin(ang * 7.0 + TIME * 2.2), 5.0);
	float streak2 = pow(0.5 + 0.5 * sin(ang * 13.0 - TIME * 3.1 + 1.7), 8.0);
	float rise = 0.5 + 0.5 * sin(v_h * 26.0 - TIME * 7.0 + ang * 2.0);
	float wisp = streak * (0.45 + 0.55 * rise) + streak2 * 0.6;
	float scan = 0.85 + 0.15 * sin(v_h * 60.0 - TIME * 9.0);
	vec3 col = mix(base_color, streak_color, clamp(wisp * 0.7, 0.0, 1.0));
	float a = soft * vert * (0.62 + 0.8 * wisp) * scan * energy * 2.2;
	// fade the very bottom rim slightly so it seats into the trap mouth
	a *= smoothstep(0.0, 0.06, v_h) * 0.85 + 0.15;
	EMISSION = col * a * 1.5;
	ALBEDO = EMISSION; // Forward+ transparent pass ignores emission-only output; alpha scales it
	ALPHA = clamp(a, 0.0, 1.0);
}
