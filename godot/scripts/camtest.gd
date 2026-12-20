extends Node3D
# Phase 1 camera-fit test: the locked 35-degree rig, matched to the 2D slice's
# composition so the hybrid backdrop reads correctly behind the 3D cast.
# 2D slice constants: canvas 512x640, character baseline y=494 (0.772 from top).

const PITCH_DEG := 35.0      # Court-locked camera elevation
const FOV_DEG := 40.0
const FEET_FRAC := 494.0 / 640.0   # feet land where the 2D baseline sits
const HEIGHT_FRAC := 0.42         # buster on-screen height vs viewport height (wide shot, Steve Dec 20)
const SLIMER_SCALE := 0.8         # Steve: Slimer reads a touch big; tune here

var peter: Node3D
var slimer: Node3D
var orbit_on := true   # gentle sway; O toggles, R re-fits
var _clock := 0.0

func _ready() -> void:
	_spawn_cast()
	# chandelier-warm key from stage-left, cold ballroom fill from behind
	var key: DirectionalLight3D = $KeyLight
	key.rotation_degrees = Vector3(-55, -25, 0)
	var fill: DirectionalLight3D = $FillLight
	fill.rotation_degrees = Vector3(-45, 150, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	_fit_camera()
	_play_looped(_find_anim(peter))
	_play_looped(_find_anim(slimer))

func _spawn_cast() -> void:
	peter = (load("res://models/peter.glb") as PackedScene).instantiate()
	add_child(peter)
	_ground(peter) # feet-at-zero discipline, measured not assumed
	slimer = (load("res://models/slimer.glb") as PackedScene).instantiate()
	slimer.scale = Vector3.ONE * SLIMER_SCALE
	slimer.position = Vector3(0.8, 0, -1.3)
	add_child(slimer)
	_ground(slimer)

# Sink a character until its lowest mesh point rests on the floor. The 2D slice
# solved floating feet with anchor discipline; this is its 3D twin.
func _ground(n: Node3D) -> void:
	var aabb := _merged_aabb(n)
	n.position.y -= aabb.position.y

# Distance and aim solve: feet at the 2D baseline, character at HEIGHT_FRAC of
# the frame, elevation locked at PITCH_DEG. Pure math, no tuning.
# Distance and aim solve: feet on the 2D baseline (0.772 from frame top),
# character at HEIGHT_FRAC of frame, elevation locked at PITCH_DEG. Two unknowns
# (slant distance, aim pitch) solved by Newton iteration on the exact perspective
# projection, so foreshortening is honored instead of approximated away.
# Camera fit, self-calibrating: analytic seed, then measured corrections
# against the camera's true projection (no trust placed in the closed form).
func _fit_camera() -> void:
	var cam: Camera3D = $Camera3D
	cam.fov = FOV_DEG
	var aabb := _merged_aabb(peter)
	var h: float = maxf(aabb.size.y, 0.1)
	var p := deg_to_rad(PITCH_DEG)
	var T := tan(deg_to_rad(FOV_DEG) * 0.5)
	var s: float = h / (HEIGHT_FRAC * 2.0 * T)                 # slant distance
	var t: float = p - atan((FEET_FRAC - 0.5) * 2.0 * T)       # aim pitch
	for i in range(10):
		_apply_cam(cam, s, t, p)
		var ff := _project_frac(cam, _aim_point(peter, false))
		var hf := _project_frac(cam, _aim_point(peter, true))
		var e_f: float = ff - FEET_FRAC
		var e_h: float = (ff - hf) - HEIGHT_FRAC
		if absf(e_f) < 0.002 and absf(e_h) < 0.004:
			break
		s *= (ff - hf) / HEIGHT_FRAC                          # farther shrinks the figure
		t += e_f * 2.0 * T * cos(p - t) * cos(p - t)          # lower aim lifts the feet
	_apply_cam(cam, s, t, p)
	_place_supports(cam)
	var fff := _project_frac(cam, _aim_point(peter, false))
	var hff := _project_frac(cam, _aim_point(peter, true))
	set_meta("cam_slant", s)
	set_meta("cam_aim_deg", rad_to_deg(t))
	print("[camtest] fit: slant=%.3f aim=%.2fdeg feet_frac=%.3f hfrac=%.3f" % [s, rad_to_deg(t), fff, fff - hff])

func _apply_cam(cam: Camera3D, s: float, t: float, p: float) -> void:
	cam.global_position = Vector3(0, s * sin(p), s * cos(p))
	cam.look_at(cam.global_position + Vector3(0, -sin(t), -cos(t)), Vector3.UP)

# world-space feet or head point of the character mesh
func _aim_point(n: Node3D, head: bool) -> Vector3:
	var aabb := _merged_aabb(n)
	var out: Vector3 = aabb.get_center()
	out.y = aabb.end.y if head else aabb.position.y
	return out

# perspective projection through the camera's real basis; fraction of viewport
# height from the top. Pure math, renderer-independent.
func _project_frac(cam: Camera3D, wp: Vector3) -> float:
	var local: Vector3 = cam.global_transform.affine_inverse() * wp
	var depth: float = -local.z
	if depth <= 0.001:
		return -1.0
	var y_ndc: float = (local.y / depth) / tan(deg_to_rad(cam.fov) * 0.5)
	return 0.5 - 0.5 * y_ndc

func _merged_aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			var box: AABB = mi.global_transform * mi.get_aabb()
			if first:
				out = box
				first = false
			else:
				out = out.merge(box)
		for c in cur.get_children():
			stack.append(c)
	return out

func _find_anim(n: Node) -> AnimationPlayer:
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is AnimationPlayer:
			return cur
		for c in cur.get_children():
			stack.append(c)
	return null

# The GLBs carry a walk clip (walk_loop_quaternius), not an idle; play whatever
# exists and force it to loop so the rig never freezes mid-pose. Procedural idle
# comes later with the AnimationTree.
func _play_looped(ap: AnimationPlayer) -> void:
	if ap == null:
		return
	var names := ap.get_animation_list()
	if names.is_empty():
		return
	var pick: String = "Idle" if names.has("Idle") else names[0]
	ap.get_animation(pick).loop_mode = Animation.LOOP_LINEAR
	ap.play(pick)

func _process(delta: float) -> void:
	_clock += delta
	if not orbit_on or not has_meta("cam_slant"):
		return
	var ang := deg_to_rad(9.0) * sin(_clock * TAU / 14.0)
	var cam: Camera3D = $Camera3D
	var pivot: Vector3 = _aim_point(peter, false)
	var s: float = get_meta("cam_slant")
	var p := deg_to_rad(PITCH_DEG)
	var base := Vector3(0, s * sin(p), s * cos(p)) + Vector3(pivot.x, 0, pivot.z)
	var off := Vector3(base.x - pivot.x, 0, base.z - pivot.z).rotated(Vector3.UP, ang)
	cam.global_position = pivot + Vector3(off.x, s * sin(p) - pivot.y, off.z)
	cam.look_at(pivot + Vector3(0, 0.9, 0), Vector3.UP)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_O:
			orbit_on = not orbit_on
			if not orbit_on:
				_reset_cam()
		elif event.keycode == KEY_R:
			orbit_on = false
			_fit_camera()

func _reset_cam() -> void:
	_apply_cam($Camera3D, get_meta("cam_slant"), deg_to_rad(get_meta("cam_aim_deg")), deg_to_rad(PITCH_DEG))

# Park Slimer and the trap inside the fitted frustum: the frame half-width is
# computed at each support's own depth, so placement survives any rig scale.
func _place_supports(cam: Camera3D) -> void:
	var half_v := tan(deg_to_rad(cam.fov) * 0.5)
	var aspect := 1600.0 / 900.0
	var depth_at := func(z: float) -> float:
		var local: Vector3 = cam.global_transform.affine_inverse() * Vector3(0, 0, z)
		return -local.z
	var sz := -0.35
	var sw: float = _merged_aabb(slimer).size.x * 0.5
	# walk the offset inward until every corner of Slimer's box clears the frame
	var sx := 0.0
	for f in [0.58, 0.45, 0.3, 0.15, 0.0]:
		sx = clampf(f * (depth_at.call(sz) * half_v * aspect - sw), 0.0, 99.0)
		slimer.position = Vector3(sx, slimer.position.y, sz)
		_ground(slimer)
		if _aabb_inside(cam, _merged_aabb(slimer)):
			break
	# still crowded? step farther back, where the frustum is wider
	for step in range(3):
		if _aabb_inside(cam, _merged_aabb(slimer)):
			break
		sz -= 0.35
		sx = clampf(0.3 * (depth_at.call(sz) * half_v * aspect - sw), 0.0, 99.0)
		slimer.position = Vector3(sx, slimer.position.y, sz)
		_ground(slimer)
	print("[camtest] slimer placed at (%.2f, %.2f)" % [sx, sz])
	var tz := 0.30
	var d2: float = depth_at.call(tz)
	var hw2: float = d2 * half_v * aspect
	var tx: float = -clampf(0.5 * (hw2 - 0.26), 0.0, hw2)
	get_node("Trap").position = Vector3(tx, 0.06, tz)

# every corner of a world-space box inside the safe viewport area?
func _aabb_inside(cam: Camera3D, box: AABB) -> bool:
	for cx in [box.position.x, box.end.x]:
		for cy in [box.position.y, box.end.y]:
			for cz in [box.position.z, box.end.z]:
				var q := _project_xy(cam, Vector3(cx, cy, cz))
				if q.x < 0.02 or q.x > 0.98 or q.y < 0.02 or q.y > 0.98:
					return false
	return true

func _project_xy(cam: Camera3D, wp: Vector3) -> Vector2:
	var local: Vector3 = cam.global_transform.affine_inverse() * wp
	var depth: float = -local.z
	if depth <= 0.001:
		return Vector2(-1, -1)
	var half_v: float = tan(deg_to_rad(cam.fov) * 0.5)
	var aspect: float = 1600.0 / 900.0
	return Vector2(0.5 + 0.5 * (local.x / depth) / (half_v * aspect), 0.5 - 0.5 * (local.y / depth) / half_v)
