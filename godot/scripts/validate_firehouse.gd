extends SceneTree
# Headless gate for the Firehouse HQ interactive scene.
# godot --headless --path godot -s res://scripts/validate_firehouse.gd

var frames := 0
var scene: Node
var fails := 0

func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/firehouse_hq.tscn")
	if packed == null:
		print("FAIL scene missing")
		quit()
		return
	scene = packed.instantiate()
	root.add_child(scene)

func _process(_d: float) -> bool:
	frames += 1
	if frames < 8:
		return false
	fails += _checks()
	print("RESULT %s (%d fails)" % ["OK" if fails == 0 else "BROKEN", fails])
	quit()
	return true

func _fail(msg: String) -> int:
	print("FAIL ", msg)
	return 1

func _checks() -> int:
	var n := 0
	if scene == null:
		return _fail("scene null")
	if not scene.has_method("get_validation_report"):
		return _fail("no validation report")
	var r: Dictionary = scene.get_validation_report()
	print("REPORT ", r)
	if not r.get("hq", false):
		n += _fail("HQ GLB not instanced")
	if int(r.get("markers", 0)) != 29:
		n += _fail("expected 29 markers, got %s missing=%s" % [str(r.get("markers")), str(r.get("missing"))])
	if int(r.get("screens", 0)) < 8:
		n += _fail("CRT screens wired %s" % str(r.get("screens")))
	if int(r.get("zones", 0)) < 12:
		n += _fail("zones %s" % str(r.get("zones")))
	if int(r.get("tanks", 0)) != 3:
		n += _fail("lab tanks %s" % str(r.get("tanks")))
	if not r.get("cam", false):
		n += _fail("camera missing")
	if not r.get("map", false):
		n += _fail("admin SubViewport missing")
	if scene.get_node_or_null("NightBackdrop") == null:
		n += _fail("backdrop missing")
	if scene.get_node_or_null("EarthSeal") == null:
		n += _fail("earth seal missing")
	if scene.get_node_or_null("WorldEnv") == null:
		n += _fail("WorldEnvironment missing")
	if scene.get_node_or_null("JanineLamp") == null:
		n += _fail("Janine lamp light missing")
	# Lab ecto nodes from the v8 GLB.
	var hq: Node = scene.get_node_or_null("HQ")
	if hq:
		for nm in ["lab_tank1_ecto_core", "lab_tank2_ecto_core", "lab_tank3_ecto_core",
				"lab_tank3_ecto_impression_palm", "v7_Screen_AdminMap", "v7_Screen_LabMain",
				"b1_console_upper_screen", "marker_janine_desk"]:
			if hq.find_child(nm, true, false) == null:
				n += _fail("GLB node missing: %s" % nm)
	# Ballroom scene must still load.
	if load("res://scenes/sedgewick3d.tscn") == null:
		n += _fail("ballroom scene missing")
	return n
