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

const PROPS_LOCKED := ["PropBanquetL", "PropBanquetR"]   # in the locked cinematic frame
const PROPS_PULL := ["PropBanquetL", "PropBanquetR", "PropPalm"]   # full room view; stage + far dressing may poke in from the edges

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
	# Steve Dec 20 ~1:48 AM: rigs lean back into the camera depression
	var mid3: Vector3 = paabb.get_center()
	var to3: Vector3 = mid3 - cam.global_position
	var dep3: float = rad_to_deg(atan2(-to3.y, Vector2(to3.x, to3.z).length()))
	var want_x: float = -dep3 * scene.CHAR_PITCH_FACTOR
	if absf(scene.peter.rotation_degrees.x - want_x) < 4.0:
		print("PASS %s cast lean-back %.1f deg (want %.1f)" % [label, scene.peter.rotation_degrees.x, want_x])
	else:
		print("FAIL %s cast lean-back %.1f deg (want %.1f)" % [label, scene.peter.rotation_degrees.x, want_x]); fails += 1
	# Real room (Steve, Dec 21): the wall is fixed geometry at WALL_Z - no
	# glue, no tilt - and the frame must fit it at its own plane; the floor
	# is the lit parquet, no longer a shadow catcher; no band or section
	# magenta anywhere.
	var walln: MeshInstance3D = scene.get_node("Backdrop")
	var half_v2: float = tan(deg_to_rad(cam.fov) * 0.5)
	var cp2: Vector3 = cam.global_position
	var wmesh2 := walln.mesh as QuadMesh
	var pose_ok: bool = absf(walln.global_position.z - scene.WALL_Z) < 0.001 \
		and absf(walln.global_position.y - scene.WALL_H * 0.5) < 0.001 \
		and walln.global_transform.basis == Basis.IDENTITY \
		and wmesh2.size == Vector2(scene.WALL_W, scene.WALL_H)
	var dfloor: float = cp2.z - scene.WALL_Z
	var hw2: float = dfloor * half_v2 * scene.ASPECT
	var pitch2: float = rad_to_deg(asin(clampf(cam.global_transform.basis.z.y, -1.0, 1.0)))   # basis.z points behind a pitched-down cam
	var y_top: float = cp2.y - dfloor * tan(deg_to_rad(maxf(pitch2 - rad_to_deg(half_v2), 0.01)))
	var cover_ok: bool = hw2 <= scene.WALL_W * 0.5 + 0.001 and y_top <= scene.WALL_H + 0.001
	var floor_ok: bool = scene.get_node("Floor").material_override == null
	var no_sections: bool = scene.get_node_or_null("WallSection0") == null
	var no_band: bool = scene.get_node_or_null("WallBand") == null
	if pose_ok and cover_ok:
		print("PASS %s wall is fixed real geometry, frame fits it at its plane" % label)
	else:
		print("FAIL %s wall pose/coverage (pose %s, hw %.1f, top %.1f)" % [label, pose_ok, hw2, y_top]); fails += 1
	if floor_ok:
		print("PASS %s floor is the lit parquet (real room)" % label)
	else:
		print("FAIL %s floor is not the lit parquet" % label); fails += 1
	if label == "pull" and no_sections and no_band:
		print("PASS pull final frame carries no band or section magenta")
	elif label == "pull":
		print("FAIL pull final frame still has band/section nodes"); fails += 1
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
