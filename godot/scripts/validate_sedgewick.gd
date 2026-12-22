extends SceneTree
# Headless gate for the Sedgewick 3D transition test: two phases.
# LOCKED (frame 75): the settled locked tight shot, the composition checks.
# HOLD (frame 385): Steve cut the opening pullback (Dec 21), so the scene must
# still hold the locked tight shot this late; any drift toward the old reveal
# targets is a regression.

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
	fails_total += _hold_checks()
	fails_total += _lighting_checks()
	fails_total += _camera_dressing_checks()
	if OS.get_environment("FO_FORCE_PLAY") == "1":
		scene.get_node("Play").begin_play(scene, true)
		fails_total += _play_framing_checks()
		fails_total += _anim_wiring_checks()
	print("RESULT %s (%d fails total)" % ["OK" if fails_total == 0 else "BROKEN", fails_total])
	quit()
	return true

func _pitch(cam: Camera3D) -> float:
	var to_feet := -cam.global_position
	return rad_to_deg(atan2(-to_feet.y, Vector2(to_feet.x, to_feet.z).length()))

const PROPS_LOCKED := []   # 3D props retired: Dunc's painting carries the furniture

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
	# Ballroom model (Steve, Dec 21): the room is a fixed 3D mesh with real
	# depth; the cast must stand on its floor and inside the parquet.
	var roomn: Node = scene.get_node_or_null("AtlasRoom")
	var room_ok: bool = roomn != null and (roomn as Node3D).find_children("*", "MeshInstance3D", true, false).size() > 0
	var paabb2: AABB = scene._merged_aabb(scene.peter)
	var ground_ok: bool = absf(paabb2.position.y) < 0.08 and paabb2.position.x > -5.2 and paabb2.position.x < 5.2 and paabb2.position.z > -6.0 and paabb2.position.z < 3.0
	var no_sections: bool = scene.get_node_or_null("WallSection0") == null
	var no_band: bool = scene.get_node_or_null("WallBand") == null
	if room_ok and ground_ok:
		print("PASS %s ballroom model fixed in scene, cast grounded on its floor" % label)
	else:
		print("FAIL %s ballroom model/cast placement (room %s, cast at %.2f %.2f %.2f)" % [label, room_ok, paabb2.position.x, paabb2.position.y, paabb2.position.z]); fails += 1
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
			var ab: AABB = it[1]
			var lo: Vector2 = cam.unproject_position(ab.position)
			var hi: Vector2 = cam.unproject_position(ab.end)
			print("FAIL %s off-frame (%s) aabb pos=%s size=%s ndc_lo=%s ndc_hi=%s" % [it[0], label, ab.position, ab.size, lo, hi]); fails += 1
	return fails

# Camera dressing (Steve, Dec 21): scroll zoom + Q/W orbit around the fit's
# aim pivot. The gate solves the real play fit, then drives zoom and orbit to
# their clamps and requires the camera to stay inside the set (never below
# the wall tops while outside the room footprint) with the board pivot still
# framed.
func _scene_fit_box() -> AABB:
	var box: AABB = scene._merged_aabb(scene.peter)
	box = box.merge(scene._merged_aabb(scene.slimer))
	var trap: Node = scene.get_node_or_null("Trap")
	if trap:
		box = box.merge(scene._merged_aabb(trap))
	return box

func _camera_dressing_checks() -> int:
	var fails := 0
	var play: Node = scene.get_node_or_null("Play")
	if play == null:
		print("FAIL camera dressing: no Play node"); return 1
	var cam: Camera3D = scene.get_node("Camera3D")
	var fit_box: AABB = _scene_fit_box()
	scene._solve_fit_box(cam, scene.PULL_PITCH_DEG, fit_box, 0.06, 0.10, 0.08)
	var fit_tf: Transform3D = cam.global_transform
	var pivot: Vector3 = fit_box.get_center()
	pivot.z -= 1.8
	play.cam_pivot = pivot
	play.cam_fit_tf = fit_tf
	play.cam_dressed = true
	for z in [0.45, 1.0, 1.6]:
		play.zoom_factor = z
		play.orbit_yaw = 0.0
		cam.global_transform = play._apply_camera_dressing(fit_tf)
		var o: Vector3 = cam.global_position
		var ok: bool = o.y > 0.5 and (o.y >= 6.6 or (absf(o.x) <= 7.5 and o.z > -8.6 and o.z < 7.1))
		var pf: float = scene._project_frac(cam, pivot)
		if ok and pf > 0.0 and pf < 1.0:
			print("PASS camera dressing zoom %.2f inside the set (cam %.1f %.1f %.1f)" % [z, o.x, o.y, o.z])
		else:
			print("FAIL camera dressing zoom %.2f (cam %.1f %.1f %.1f, pivot frac %.2f)" % [z, o.x, o.y, o.z, pf]); fails += 1
	play.zoom_factor = 1.6
	for sgn in [-1.0, 1.0]:
		play.orbit_yaw = sgn * play._max_yaw()
		cam.global_transform = play._apply_camera_dressing(fit_tf)
		var o2: Vector3 = cam.global_position
		var ok2: bool = o2.y > 0.5 and (o2.y >= 6.6 or (absf(o2.x) <= 7.5 and o2.z > -8.6 and o2.z < 7.1))
		var pf2: float = scene._project_frac(cam, pivot)
		if ok2 and pf2 > 0.0 and pf2 < 1.0:
			print("PASS camera dressing orbit %.0f deg inside the set (cam %.1f %.1f %.1f)" % [rad_to_deg(absf(play.orbit_yaw)), o2.x, o2.y, o2.z])
		else:
			print("FAIL camera dressing orbit (cam %.1f %.1f %.1f, pivot frac %.2f)" % [o2.x, o2.y, o2.z, pf2]); fails += 1
	play.zoom_factor = 1.0
	play.orbit_yaw = 0.0
	return fails

# Moody lighting pass (Steve, Dec 21 "warm but spooky"): the rig must be
# present and dim - eight sconce pools on the model's own sconces, the board
# pool for tactical readability, the key dimmed warm, ambient deep.
func _lighting_checks() -> int:
	var fails := 0
	var room: Node3D = scene.get_node_or_null("AtlasRoom")
	if room == null:
		print("FAIL lighting: no ballroom in scene"); return 1
	var sconce_n := 0
	for c in scene.get_children():
		if c is OmniLight3D and String((c as OmniLight3D).name).begins_with("SconceLight"):
			sconce_n += 1
	if sconce_n == 8:
		print("PASS lighting: 8 sconce pools placed (no nested doubles)" )
	else:
		print("FAIL lighting: %d sconce pools (want exactly 8)" % sconce_n); fails += 1
	var pool: Node = scene.get_node_or_null("BoardPool")
	if pool is OmniLight3D and (pool as OmniLight3D).light_energy > 0.0:
		print("PASS lighting: board pool in place (energy %.2f)" % (pool as OmniLight3D).light_energy)
	else:
		print("FAIL lighting: no board pool"); fails += 1
	var key: DirectionalLight3D = scene.get_node("KeyLight")
	var fill: DirectionalLight3D = scene.get_node("FillLight")
	# moody preset baseline (Dec 21 night): warm key pushed to 0.95 for drama
	if key.light_energy <= 1.15 and key.light_color.r >= 0.9 and key.light_color.g <= 0.85:
		print("PASS lighting: warm dim key (energy %.2f)" % key.light_energy)
	else:
		print("FAIL lighting: key not warm-dim (energy %.2f)" % key.light_energy); fails += 1
	if fill.light_energy <= 0.7 and fill.light_color.b >= fill.light_color.r:
		print("PASS lighting: cold moon fill (energy %.2f)" % fill.light_energy)
	else:
		print("FAIL lighting: fill not cold" ); fails += 1
	var env: Environment = (scene.get_node("WorldEnv") as WorldEnvironment).environment
	if scene.has_method("apply_lighting_preset") and scene.LIGHT_PRESET_ORDER.size() == 4:
		var back: String = scene.apply_lighting_preset("noir")
		var cold_ok: bool = env.ambient_light_energy < 0.2
		scene.apply_lighting_preset("moody")
		var warm_ok: bool = env.ambient_light_energy >= 0.15 and env.ambient_light_energy <= 0.45
		if back == "noir" and cold_ok and warm_ok:
			print("PASS lighting: presets cycle (noir->moody ambient %.2f)" % env.ambient_light_energy)
		else:
			print("FAIL lighting: preset cycle (noir cold=%s moody=%s)" % [cold_ok, warm_ok]); fails += 1
	if env.ambient_light_energy <= 0.45 and env.fog_enabled:
		print("PASS lighting: deep ambient %.2f + fog on" % env.ambient_light_energy)
	else:
		print("FAIL lighting: ambient %.2f fog %s" % [env.ambient_light_energy, env.fog_enabled]); fails += 1
	return fails

# Anim wiring (Steve, Dec 21 approval): the UAL packs retarget onto the Ludo
# rigs at spawn. The gate requires the pose set on every squad member, every
# track landing on a real bone of that rig, and an idle actually playing.
func _anim_wiring_checks() -> int:
	var fails := 0
	var play: Node = scene.get_node("Play")
	var nodes: Array = [scene.peter]
	for n in play.cast_nodes():
		if n != scene.peter and n != scene.slimer and not nodes.has(n):
			nodes.append(n)
	for n in nodes:
		var ap: AnimationPlayer = scene._find_anim(n)
		if ap == null:
			print("FAIL anim wiring: %s has no AnimationPlayer" % n.name); fails += 1
			continue
		var need: Array = ["ual/Pistol_Aim_Neutral", "ual/Yes", "ual/Interact", "ual/Idle_Torch_Loop", "ual/Fixing_Kneeling"]
		var want_idle: String = "ual/Idle_FoldArms_Loop" if n == scene.peter else "ual/Idle_Loop"
		var ok := true
		for c in need + [want_idle]:
			if not ap.has_animation(String(c)):
				print("FAIL anim wiring: %s missing %s" % [n.name, c]); ok = false; fails += 1
		if not ok:
			continue
		var skel: Skeleton3D = null
		var stack: Array = [n]
		while stack.size() > 0 and skel == null:
			var cur: Node = stack.pop_back()
			if cur is Skeleton3D:
				skel = cur
			else:
				for ch in cur.get_children():
					stack.append(ch)
		var dangling := 0
		var tracks := 0
		for c in need + [want_idle]:
			var a: Animation = ap.get_animation(String(c))
			tracks += a.get_track_count()
			for i in range(a.get_track_count()):
				var sub := String(a.track_get_path(i).get_subname(0))
				if skel != null and sub != "" and skel.find_bone(sub) < 0:
					dangling += 1
		if dangling == 0 and tracks > 0:
			print("PASS anim wiring: %s clips retargeted onto real bones (%d tracks)" % [n.name, tracks])
		else:
			print("FAIL anim wiring: %s dangling %d tracks of %d" % [n.name, dangling, tracks]); fails += 1
		if ap.current_animation.begins_with("ual/"):
			print("PASS anim wiring: %s idle playing (%s)" % [n.name, ap.current_animation])
		else:
			print("FAIL anim wiring: %s not in an idle (current %s)" % [n.name, ap.current_animation]); fails += 1
	return fails

func _locked_checks() -> int:
	var fails := 0
	fails = _grounded_checks(fails, "locked", PROPS_LOCKED)
	var ap: AnimationPlayer = scene._find_anim(scene.peter)
	if ap and String(ap.current_animation).begins_with("ual/") and ap.get_animation(ap.current_animation).loop_mode == Animation.LOOP_LINEAR:
		print("PASS peter anim looped (%s)" % ap.current_animation)
	else:
		print("FAIL peter anim looped (current: %s)" % (ap.current_animation if ap else "none")); fails += 1
	fails = _framing_checks(fails, "locked", 0.772, 0.42, 0.03, 35.0, 0.5, PROPS_LOCKED)
	print("RESULT LOCKED %s (%d fails)" % ["OK" if fails == 0 else "BROKEN", fails])
	return fails

func _hold_checks() -> int:
	# Steve cut the opening pullback (Dec 21): the scene opens on the locked
	# tight shot and holds it. The camera must still sit at the locked
	# framing this late; any drift toward the old reveal targets fails.
	var fails := 0
	fails = _grounded_checks(fails, "hold", PROPS_LOCKED)
	fails = _framing_checks(fails, "hold", 0.772, 0.42, 0.03, 35.0, 0.5, PROPS_LOCKED)
	print("RESULT HOLD %s (%d fails)" % ["OK" if fails == 0 else "BROKEN", fails])
	return fails

# Play framing (Dec 21): the play slice snaps to the pull destination around
# the mid-board proxy - the whole 12x10 board plus standing busters must sit
# inside the frame, and the fit must land on the pull targets.
func _play_framing_checks() -> int:
	var fails := 0
	var cam: Camera3D = scene.get_node("Camera3D")
	var pitch: float = _pitch(cam)
	if absf(pitch - scene.PULL_PITCH_DEG) < 2.0:
		print("PASS play camera pitch %.1f deg" % pitch)
	else:
		print("FAIL play camera pitch %.1f deg (want %.1f)" % [pitch, scene.PULL_PITCH_DEG]); fails += 1
	var vp := cam.get_viewport().get_visible_rect().size
	var box: AABB = _scene_fit_box()
	var corners: Array = []
	for cx in [box.position.x, box.end.x]:
		for cy in [box.position.y, box.end.y]:
			for cz in [box.position.z, box.end.z]:
				corners.append(Vector3(cx, cy, cz))
	var worst_x := 0.0
	var worst_y := 0.0
	for c in corners:
		var f: Vector2 = cam.unproject_position(c) / vp
		worst_x = maxf(worst_x, absf(f.x - 0.5))
		worst_y = maxf(worst_y, absf(f.y - 0.5))
	if worst_x < 0.46 and worst_y < 0.44:
		print("PASS play board corners in frame (x %.3f y %.3f from center)" % [worst_x, worst_y])
	else:
		print("FAIL play board corners out of frame (x %.3f y %.3f from center)" % [worst_x, worst_y]); fails += 1
	var lean_worst := 0.0
	for b in scene.get_node("Play").cast_nodes():
		lean_worst = maxf(lean_worst, absf(rad_to_deg(b.rotation.x)))
		var fp: float = (cam.unproject_position(b.global_position) / vp).y
	if lean_worst < 2.0:
		print("PASS play cast upright (worst lean %.2f deg)" % lean_worst)
	else:
		print("FAIL play cast leaning %.2f deg (want upright)" % lean_worst); fails += 1
	for b in scene.get_node("Play").cast_nodes():
		var fp: float = (cam.unproject_position(b.global_position) / vp).y
		if fp > 0.2 and fp < 0.95:
			print("PASS %s feet frac %.3f" % [b.name, fp])
		else:
			print("FAIL %s feet frac %.3f out of frame" % [b.name, fp]); fails += 1
	return fails

