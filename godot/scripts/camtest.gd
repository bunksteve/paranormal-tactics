extends Node3D
# Phase 1 camera-fit test: the locked 35-degree rig, matched to the 2D slice's
# composition so the hybrid backdrop reads correctly behind the 3D cast.
# 2D slice constants: canvas 512x640, character baseline y=494 (0.772 from top).

const PITCH_DEG := 35.0      # Court-locked camera elevation
const FOV_DEG := 40.0
const FEET_FRAC := 494.0 / 640.0   # feet land where the 2D baseline sits
const HEIGHT_FRAC := 0.55         # buster on-screen height vs viewport height

var peter: Node3D
var slimer: Node3D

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
	var ap: AnimationPlayer = _find_anim(peter)
	if ap and ap.has_animation("Idle"):
		ap.play("Idle")
	var ap2: AnimationPlayer = _find_anim(slimer)
	if ap2 and ap2.has_animation("Idle"):
		ap2.play("Idle")

func _spawn_cast() -> void:
	peter = (load("res://models/peter.glb") as PackedScene).instantiate()
	add_child(peter)
	_ground(peter) # feet-at-zero discipline, measured not assumed
	slimer = (load("res://models/slimer.glb") as PackedScene).instantiate()
	slimer.position = Vector3(1.6, 0, -1.2)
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
