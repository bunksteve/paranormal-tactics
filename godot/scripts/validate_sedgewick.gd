extends SceneTree
# Headless gate for the Sedgewick 3D transition test. Same discipline as
# validate.gd: pure-math projection through the camera's real basis, so the
# checks hold without a rasterizer. The look itself needs human eyes.

var frames := 0
var scene: Node

func _initialize() -> void:
	scene = (load("res://scenes/sedgewick3d.tscn") as PackedScene).instantiate()
	root.add_child(scene)

func _process(_d: float) -> bool:
	frames += 1
	if frames < 75:
		return false
	var fails := 0
	var cam: Camera3D = scene.get_node("Camera3D")
	var peter: Node3D = scene.peter
	var slimer: Node3D = scene.slimer
	var paabb: AABB = scene._merged_aabb(peter)
	var saabb: AABB = scene._merged_aabb(slimer)

	var to_feet := -cam.global_position
	var horiz := Vector2(to_feet.x, to_feet.z).length()
	var pitch := rad_to_deg(atan2(-to_feet.y, horiz))
	if absf(pitch - 35.0) < 0.5:
		print("PASS camera pitch %.2f deg (locked 35)" % pitch)
	else:
		print("FAIL camera pitch %.2f deg (want 35)" % pitch); fails += 1

	if absf(paabb.position.y) < 0.06:
		print("PASS peter feet at y=%.3f" % paabb.position.y)
	else:
		print("FAIL peter feet at y=%.3f (floating or sunk)" % paabb.position.y); fails += 1
	if absf(saabb.position.y - scene.SLIMER_HOVER) < 0.04:
		print("PASS slimer hover at y=%.3f" % saabb.position.y)
	else:
		print("FAIL slimer hover at y=%.3f (floating or sunk)" % saabb.position.y); fails += 1

	for prop_name in ["PropBanquetL", "PropBanquetR", "PropPalm"]:
		var prop: Sprite3D = scene.get_node(prop_name)
		var pbottom: float = prop.position.y + prop.get_aabb().position.y
		if absf(pbottom) < 0.01:
			print("PASS %s grounded at y=%.3f" % [prop_name, pbottom])
		else:
			print("FAIL %s base at y=%.3f (floating or sunk)" % [prop_name, pbottom]); fails += 1
	var feet := paabb.get_center(); feet.y = paabb.position.y
	var head := paabb.get_center(); head.y = paabb.end.y
	var feet_frac: float = scene._project_frac(cam, feet)
	var head_frac: float = scene._project_frac(cam, head)
	var hfrac: float = feet_frac - head_frac
	if absf(feet_frac - 0.772) < 0.03:
		print("PASS feet composition %.3f (2D baseline 0.772)" % feet_frac)
	else:
		print("FAIL feet composition %.3f (want ~0.772)" % feet_frac); fails += 1
	if hfrac > 0.34 and hfrac < 0.50:
		print("PASS on-screen buster height %.3f of frame" % hfrac)
	else:
		print("FAIL on-screen buster height %.3f (want ~0.42 wide shot)" % hfrac); fails += 1

	var ap: AnimationPlayer = scene._find_anim(peter)
	var looping := ap != null and ap.is_playing() and ap.get_animation(ap.current_animation).loop_mode == Animation.LOOP_LINEAR
	if looping:
		print("PASS peter anim looped (%s)" % ap.current_animation)
	else:
		print("FAIL peter anim not looping"); fails += 1

	for label in [["slimer", scene._aabb_inside(cam, saabb)], ["trap", scene._aabb_inside(cam, scene._merged_aabb(scene.get_node("Trap")))], ["peter", scene._aabb_inside(cam, paabb)]]:
		if label[1]:
			print("PASS %s fully in frame" % label[0])
		else:
			print("FAIL %s off-frame" % label[0]); fails += 1

	# painted backdrop must cover the frame top and leave parquet visible below
	var bd: MeshInstance3D = scene.get_node("Backdrop")
	var bb: AABB = scene._merged_aabb(bd)
	var top_covered := true
	for cx in [bb.position.x, bb.end.x]:
		var q: Vector2 = scene._project_xy(cam, Vector3(cx, bb.end.y, bb.get_center().z))
		if q.y > 0.05:
			top_covered = false
	var bottom_frac: float = scene._project_frac(cam, Vector3(bb.get_center().x, bb.position.y, bb.get_center().z))
	if top_covered and bottom_frac > 0.12 and bottom_frac < 0.5:
		print("PASS backdrop covers frame top, floor line at %.2f" % bottom_frac)
	else:
		print("FAIL backdrop framing (top_covered=%s bottom=%.2f)" % [str(top_covered), bottom_frac]); fails += 1

	for prop_name in ["PropBanquetL", "PropBanquetR", "PropPalm"]:
		var spr: Sprite3D = scene.get_node(prop_name)
		var laabb: AABB = spr.get_aabb()
		var pbox := AABB(spr.global_position + laabb.position, laabb.size)
		if scene._aabb_inside(cam, pbox):
			print("PASS %s fully in frame" % prop_name)
		else:
			print("FAIL %s off-frame" % prop_name); fails += 1

	print("RESULT %s (%d fails)" % ["OK" if fails == 0 else "BROKEN", fails])
	quit()
	return true
