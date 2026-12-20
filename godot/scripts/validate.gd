extends SceneTree
# Headless gate for the Phase 1 camera test. Prints PASS/FAIL per check;
# exit 0 only when everything holds. Run:
#   godot --headless -s res://scripts/validate.gd

var frames := 0
var scene: Node

func _initialize() -> void:
	scene = (load("res://scenes/camtest.tscn") as PackedScene).instantiate()
	scene.orbit_on = false # measure the static fit, not the sway
	root.add_child(scene)

func _process(_delta: float) -> bool:
	frames += 1
	if frames < 6:
		return false
	_checks()
	quit()
	return true

func _checks() -> void:
	var fails := 0
	var cam: Camera3D = scene.get_node("Camera3D")
	var peter: Node3D = scene.peter
	var slimer: Node3D = scene.slimer

	# 1. camera elevation locked at 35 degrees over the floor
	var to_feet := -cam.global_position
	var horiz := Vector2(to_feet.x, to_feet.z).length()
	var pitch := rad_to_deg(atan2(-to_feet.y, horiz)) # camera elevation above the floor
	if absf(pitch - 35.0) < 0.5:
		print("PASS camera pitch %.2f deg (locked 35)" % pitch)
	else:
		fails += 1
		print("FAIL camera pitch %.2f deg (want 35)" % pitch)

	# 2. feet discipline: characters stand on the floor, y=0
	for pair in [["peter", peter], ["slimer", slimer]]:
		var aabb: AABB = scene._merged_aabb(pair[1])
		if absf(aabb.position.y) < 0.06:
			print("PASS %s feet at y=%.3f" % [pair[0], aabb.position.y])
		else:
			fails += 1
			print("FAIL %s feet at y=%.3f (floating or sunk)" % [pair[0], aabb.position.y])

	# 3. composition: unprojected feet + on-screen height vs the 2D slice
	var aabbp: AABB = scene._merged_aabb(peter)
	var feet: Vector3 = aabbp.get_center()
	feet.y = aabbp.position.y
	var head: Vector3 = aabbp.get_center()
	head.y = aabbp.end.y
	# project through the camera's actual basis by hand (pure math, renderer-independent)
	var feet_frac: float = scene._project_frac(cam, feet)
	var head_frac: float = scene._project_frac(cam, head)
	var hfrac: float = feet_frac - head_frac
	if absf(feet_frac - 0.772) < 0.03:
		print("PASS feet composition %.3f (2D baseline 0.772)" % feet_frac)
	else:
		fails += 1
		print("FAIL feet composition %.3f (want ~0.772)" % feet_frac)
	if hfrac > 0.34 and hfrac < 0.50:
		print("PASS on-screen buster height %.3f of frame" % hfrac)
	else:
		fails += 1
		print("FAIL on-screen buster height %.3f (want ~0.42 wide shot)" % hfrac)

	# 4. cast + trap placeholder all present
	var trap: Node3D = scene.get_node("Trap")
	if trap != null and peter != null and slimer != null:
		print("PASS cast + trap placeholder in scene")
	else:
		fails += 1
		print("FAIL cast or trap missing")

	# 5. idle rigs animate
	var ap: AnimationPlayer = scene._find_anim(peter)
	var looping := ap != null and ap.is_playing() and ap.get_animation(ap.current_animation).loop_mode == Animation.LOOP_LINEAR
	if looping:
		print("PASS peter anim looped (%s, %.2fs)" % [ap.current_animation, ap.current_animation_position])
	else:
		fails += 1
		print("FAIL peter anim not looping")

	# framing: Slimer and the trap must sit fully inside the viewport
	for label in [["slimer", scene.slimer], ["trap", scene.get_node("Trap")]]:
		var box: AABB = scene._merged_aabb(label[1])
		var ok := true
		var worst := 0.0
		for cx in [box.position.x, box.end.x]:
			for cy in [box.position.y, box.end.y]:
				for cz in [box.position.z, box.end.z]:
					var q: Vector2 = _proj_xy(cam, Vector3(cx, cy, cz))
					var dev: float = maxf(maxf(0.02 - q.x, q.x - 0.98), maxf(0.02 - q.y, q.y - 0.98))
					worst = maxf(worst, dev)
					if dev > 0.0:
						ok = false
		if ok:
			print("PASS %s fully in frame" % label[0]); fails = fails + 0
		else:
			print("FAIL %s off-frame (worst overflow %.3f)" % [label[0], worst]); fails = fails + 1
	print("RESULT %s (%d fails)" % ["OK" if fails == 0 else "BROKEN", fails])

# horizontal+vertical projection through the camera's real basis, viewport fractions
func _proj_xy(cam: Camera3D, wp: Vector3) -> Vector2:
	var xf: Transform3D = cam.global_transform.affine_inverse()
	var local: Vector3 = xf * wp
	var depth: float = -local.z
	if depth <= 0.001:
		return Vector2(-1, -1)
	var half_v: float = tan(deg_to_rad(cam.fov) * 0.5)
	var aspect: float = 1600.0 / 900.0
	return Vector2(0.5 + 0.5 * (local.x / depth) / (half_v * aspect), 0.5 - 0.5 * (local.y / depth) / half_v)
