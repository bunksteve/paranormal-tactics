extends SceneTree
var frames := 0
var scene: Node
func _initialize() -> void:
	scene = (load("res://scenes/camtest.tscn") as PackedScene).instantiate()
	root.add_child(scene)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 6: return false
	var cam: Camera3D = scene.get_node("Camera3D")
	var peter: Node3D = scene.peter
	var aabb: AABB = scene._merged_aabb(peter)
	print("meta slant=", scene.get_meta("cam_slant"), " aim_deg=", scene.get_meta("cam_aim_deg"))
	print("cam.pos=", cam.global_position)
	print("cam.basis.z (=-fwd)=", cam.global_transform.basis.z)
	print("aabb=", aabb)
	var feet: Vector3 = aabb.get_center(); feet.y = aabb.position.y
	var head: Vector3 = aabb.get_center(); head.y = aabb.end.y
	print("feet=", feet, " head=", head)
	var s: float = float(scene.get_meta("cam_slant"))
	var t: float = deg_to_rad(float(scene.get_meta("cam_aim_deg")))
	var p: float = deg_to_rad(35.0)
	var T: float = tan(deg_to_rad(40.0) * 0.5)
	var ff: float = scene._frac_feet_analytic(s, t, p, T)
	print("analytic feet frac=", ff)
	print("measured feet frac=", scene._project_frac(cam, feet))
	print("measured head frac=", scene._project_frac(cam, head))
	quit()
	return true
