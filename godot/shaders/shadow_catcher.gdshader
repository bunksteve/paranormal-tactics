// Invisible floor that shows only the cast's shadows: Dunc's painting is the
// visible room, so the 3D floor renders nothing but the shadow it catches
// (Steve, Dec 20 ~1:44 AM: "floor invisible except shadows").
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadow_to_opacity;

void fragment() {
	ALBEDO = vec3(0.0, 0.0, 0.0);
	ALPHA = 1.0;
}
