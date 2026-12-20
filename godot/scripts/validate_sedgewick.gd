extends SceneTree
# Headless gate for the Sedgewick 3D transition test: two phases.
# LOCKED (frame 75): the settled locked tight shot, the composition checks.
# PULL (frame 385): the camera pull reveal's end state (pitch 55 iso-ish wide).

var frames := 0
var scene: Node
var fails_total := 0

func _initialize() -> void:
	scene = (load("res://scenes/sedgewick3d.tscn") as PackedScene).instantiate()
	root.add_child(scene)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 75:
		fails_total += _locked_checks()
		return false
	if frames < 385:
		return false
	fails_total += _pull_checks()
	print("RESULT %s (%d fails total)" % ["OK" if fails_total == 0 else "BROKEN", fails_total])
	quit()
	return true

func _pitch(cam: Camera3D) -> float:
	var to_feet := -cam.global_position
	return rad_to_deg(atan2(-to_feet.y, Vector2(to_feet.x, to_feet.z).length()))

const PROPS_LOCKED := []   # 3D props retired: Dunc's painting carries the furniture
const PROPS_PULL := []

func _grounded_checks(fails: int, label: String, props: Array) -> int:
	var peter: Node3D = scene.peter
	var slimer: Node3D = scene.slimer
	var paabb: AABB = scene._merged_aabb(peter)
	var saabb: AABB = scene._merged_aabb(slimer)
	if absf(paabb.position.y) < 0.06:
		print("PASS peter feet at y=%.3f" % paabb.position.y)
	else:
		print("FAIL peter feet at y=%.3f (floating or sunk)" % paabb.position.y); fails += 1
	if absf(saabb.position.y - scene.SLIMER_HOVER) < 0.04:
		print("PASS slimer hover at y=%.3f" % saabb.position.y)
	else:
		print("FAIL slimer hover at y=%.3f" % saabb.position.y); fails += 1
	for prop_name in props:
		var prop: Sprite3D = scene.get_node(prop_name)
		var pbottom: float = prop.position.y + prop.get_aabb().position.y
		if absf(pbottom) < 0.01:
			print("PASS %s grounded at y=%.3f" % [prop_name, pbottom])
		else:
			print("FAIL %s base at y=%.3f (floating or sunk)" % [prop_name, pbottom]); fails += 1
	return fails

func _framing_checks(fails: int, label: String, want_feet: float, want_height: float, tol: float, pitch_want: float, pitch_tol: float, props: Array) -> int:
	var cam: Camera3D = scene.get_node("Camera3D")
	var pitch := _pitch(cam)
	if absf(pitch - pitch_want) < pitch_tol:
		print("PASS %s camera pitch %.2f deg (want %.0f)" % [label, pitch, pitch_want])
	else:
		print("FAIL %s camera pitch %.2f deg (want %.0f)" % [label, pitch, pitch_want]); fails += 1
	var peter: Node3D = scene.peter
	var paabb: AABB = scene._merged_aabb(peter)
	var feet: Vector3 = paabb.get_center(); feet.y = paabb.position.y
	var head: Vector3 = paabb.get_center(); head.y = paabb.end.y
	var feet_frac: float = scene._project_frac(cam, feet)
	var hfrac: float = feet_frac - scene._project_frac(cam, head)
	if absf(feet_frac - want_feet) < tol:
		print("PASS %s feet composition %.3f (want %.3f)" % [label, feet_frac, want_feet])
	else:
		print("FAIL %s feet composition %.3f (want %.3f)" % [label, feet_frac, want_feet]); fails += 1
	if absf(hfrac - want_height) < tol:
		print("PASS %s on-screen buster height %.3f" % [label, hfrac])
	else:
		print("FAIL %s on-screen buster height %.3f (want %.2f)" % [label, hfrac, want_height]); fails += 1
	# Composite back wall (painting + window sections; the band alone at the
	# locked state) must cover the frame at the wall plane.
	var bd: MeshInstance3D = scene.get_node("Backdrop")
	var half_v2: float = tan(deg_to_rad(cam.fov) * 0.5)
	var cp2: Vector3 = cam.global_position
	var top_dir2: Vector3 = cam.global_transform.basis * Vector3(0, half_v2, -1.0)
	var side_dir2: Vector3 = cam.global_transform.basis * Vector3(half_v2 * scene.ASPECT, 0, -1.0)
	var tz2: float = -scene.BACKDROP_Z
	var hw2: float = absf(side_dir2.x * ((tz2 - cp2.z) / side_dir2.z))
	var pm: QuadMesh = bd.mesh
	var bandn: MeshInstance3D = scene.get_node("WallBand")
	var balpha: float = bandn.material_override.albedo_color.a
	var spans: Array = [[bd.global_position.x - pm.size.x * 0.5, bd.global_position.x + pm.size.x * 0.5]]
	if bandn.visible:
		var bm: QuadMesh = bandn.mesh
		spans.append([bandn.global_position.x - bm.size.x * 0.5, bandn.global_position.x + bm.size.x * 0.5])
	var nsec := 0
	for i in range(8):
		var secn: MeshInstance3D = scene.get_node_or_null("WallSection%d" % i)
		if secn != null and secn.visible:
			nsec += 1
			var sm: QuadMesh = secn.mesh
			spans.append([secn.global_position.x - sm.size.x * 0.5, secn.global_position.x + sm.size.x * 0.5])
	var cover_ok := true
	for fx in [-0.98, -0.5, 0.0, 0.5, 0.98]:
		var xs: float = fx * hw2
		var hit := false
		for sp in spans:
			if xs >= sp[0] and xs <= sp[1]:
				hit = true
				break
		cover_ok = cover_ok and hit
	var top_reach: bool = scene._project_frac(cam, bd.global_position + Vector3(0, pm.size.y * 0.5, 0)) <= 0.02
	if cover_ok and top_reach:
		print("PASS %s composite wall covers the frame (painting + %d sections, band alpha %.2f)" % [label, nsec, balpha])
	else:
		print("FAIL %s composite wall coverage gap (painting + %d sections, band alpha %.2f)" % [label, nsec, balpha]); fails += 1
	if label == "locked":
		if bandn.visible and balpha >= 0.99:
			print("PASS locked wall band present for the tight shot")
		else:
			print("FAIL locked wall band missing (alpha %.2f)" % balpha); fails += 1
	else:
		if balpha <= 0.02:
			print("PASS pull dissolves the wall band into the full ballroom")
		else:
			print("FAIL pull band still visible (alpha %.2f)" % balpha); fails += 1
	var in_frame: Array = [["peter", paabb], ["slimer", scene._merged_aabb(scene.slimer)]]
	var trap: Node = scene.get_node_or_null("Trap")
	if trap:
		in_frame.append(["trap", scene._merged_aabb(trap)])
	for prop_name in props:
		var spr: Sprite3D = scene.get_node(prop_name)
		var laabb: AABB = spr.get_aabb()
		in_frame.append([prop_name, AABB(spr.global_position + laabb.position, laabb.size)])
	for it in in_frame:
		if scene._aabb_inside(cam, it[1]):
			print("PASS %s fully in frame (%s)" % [it[0], label])
		else:
			print("FAIL %s off-frame (%s)" % [it[0], label]); fails += 1
	return fails

func _locked_checks() -> int:
	var fails := 0
	fails = _grounded_checks(fails, "locked", PROPS_LOCKED)
	var ap: AnimationPlayer = scene._find_anim(scene.peter)
	if ap and ap.current_animation == "walk_loop_quaternius" and ap.get_animation(ap.current_animation).loop_mode == Animation.LOOP_LINEAR:
		print("PASS peter anim looped (%s)" % ap.current_animation)
	else:
		print("FAIL peter anim looped (current: %s)" % (ap.current_animation if ap else "none")); fails += 1
	fails = _framing_checks(fails, "locked", 0.772, 0.42, 0.03, 35.0, 0.5, PROPS_LOCKED)
	print("RESULT LOCKED %s (%d fails)" % ["OK" if fails == 0 else "BROKEN", fails])
	return fails

func _pull_checks() -> int:
	var fails := 0
	fails = _grounded_checks(fails, "pull", PROPS_PULL)
	fails = _framing_checks(fails, "pull", scene.PULL_FEET_FRAC, scene.PULL_HEIGHT_FRAC, 0.03, scene.PULL_PITCH_DEG, 1.0, PROPS_PULL)
	print("RESULT PULL %s (%d fails)" % ["OK" if fails == 0 else "BROKEN", fails])
	return fails
