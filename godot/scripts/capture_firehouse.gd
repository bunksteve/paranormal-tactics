extends SceneTree
# Capture overview + floor stills for lighting review.
# godot --path godot -s res://scripts/capture_firehouse.gd

var frames := 0
var scene: Node
var shots := ["overview", "4f", "3f", "2f", "1f", "1f_admin", "b1"]
var shot_i := 0
var wait := 0
var out_dir := "/tmp/firehouse_hq_shots"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	scene = (load("res://scenes/firehouse_hq.tscn") as PackedScene).instantiate()
	root.add_child(scene)

func _process(_d: float) -> bool:
	frames += 1
	if frames < 12:
		return false
	if wait > 0:
		wait -= 1
		if wait == 0:
			_save_shot()
			shot_i += 1
		return false
	if shot_i >= shots.size():
		print("CAPTURE done")
		quit()
		return true
	if scene.has_method("_apply_focus"):
		scene.call("_apply_focus", shots[shot_i], true)
	wait = 4
	return false

func _save_shot() -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	var path := "%s/%02d_%s.png" % [out_dir, shot_i, shots[shot_i]]
	img.save_png(path)
	print("WROTE ", path)
