extends Node3D
# Playable Firehouse HQ cutaway. Stages gb_hq_painterly_v8.glb against the
# locked v8 Cycles lighting: tight overhead pools, per-floor bounce, dark
# glass CRTs, wet streetlamp pavement, NYC night backdrop above street only.

const HQ_GLB := "res://models/gb_hq_painterly_v8.glb"
const BACKDROP_TEX := "res://assets/firehouse/nyc_night_backdrop.png"
const UI_DIR := "res://assets/ui/"
const CRT_SHADER := preload("res://shaders/crt_phosphor.gdshader")
const GLASS_SHADER := preload("res://shaders/ecto_glass.gdshader")
const SKY_SHADER := preload("res://shaders/sky_drift.gdshader")
const RIBBON_SHADER := preload("res://shaders/ecto_ribbon.gdshader")
const MAP_SCRIPT := preload("res://scripts/firehouse_map.gd")
const BALLROOM_SCENE := "res://scenes/sedgewick3d.tscn"

const COL_GOLD := Color("#F2C230")
const COL_PLAIN := Color("#EEF2F2")
const COL_MUTED := Color("#9AA7AD")
const COL_CYAN := Color("#38D6E8")
const COL_INK := Color("#0B0E11")

# Floor keys 1-5 match the HUD bar, top of house to basement.
const FLOOR_ORDER := ["4f", "3f", "2f", "1f", "b1"]

var hq: Node3D
var cam: Camera3D
var env: Environment
var hud_layer: CanvasLayer
var ui: Control
var inspect_panel: Panel
var inspect_title: Label
var inspect_body: RichTextLabel
var inspect_actions: HBoxContainer
var hover_label: Label
var floor_btns: Dictionary = {}
var overview_btn: Button

var focus_id := "overview"
var tweening := false
var hover_zone := ""
var selected_zone := ""
var parallax := Vector2.ZERO
var _time := 0.0
var _impression_cd := 6.0
var _impression_left := 0.0
var _cam_tween: Tween

var zones: Dictionary = {}          # id -> Dictionary
var zone_areas: Dictionary = {}     # id -> Area3D
var highlight_meshes: Dictionary = {}
var screen_mats: Dictionary = {}    # node name -> ShaderMaterial
var screen_floor: Dictionary = {}   # node name -> floor id
var map_viewport: SubViewport
var map_ctrl: Control
var lab_nodes: Dictionary = {}      # tank idx -> Dictionary of arrays
var glass_mats: Array = []
var practical_lights: Array = []
var street_spots: Array = []
var janine_light: OmniLight3D
var containment_light: OmniLight3D
var neighbor_flicker: MeshInstance3D
var neighbor_base_energy := 1.0
var backdrop: MeshInstance3D
var marker_count := 0
var missing_markers: PackedStringArray = PackedStringArray()

const MARKER_NAMES := [
	"marker_click_1F_admin", "marker_click_1F_dispatch", "marker_click_2F_workshop",
	"marker_click_3F_research", "marker_click_4F_barracks", "marker_click_B1_containment",
	"marker_click_roof_comms", "marker_containment_console", "marker_containment_unit",
	"marker_dispatch_ecto", "marker_idle_1F_lineup", "marker_idle_2F_bench",
	"marker_idle_2F_testrange", "marker_idle_3F_lab", "marker_idle_4F_bunks",
	"marker_idle_4F_rec", "marker_idle_B1_console", "marker_janine_desk",
	"marker_pack_rack_1", "marker_pack_rack_2", "marker_pack_rack_3", "marker_pack_rack_4",
	"marker_sign_1f_dispatch", "marker_sign_1f_recruiting", "marker_sign_2f_workshop",
	"marker_sign_3f_research", "marker_sign_4f_barracks", "marker_sign_b1_containment",
	"marker_sign_roof_comms",
]

func _ready() -> void:
	_build_world()
	_load_hq()
	_build_backdrop()
	_seal_below_street()
	_build_lighting()
	_dress_materials()
	_wire_screens()
	_place_ecto1()
	_wire_lab()
	_wire_zones()
	_build_camera()
	_build_hud()
	_apply_focus("overview", true)
	print("[firehouse_hq] ready markers=%d/%d missing=%s" % [marker_count, MARKER_NAMES.size(), str(missing_markers)])

func _build_world() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.018, 0.032, 1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.10, 0.13, 0.20, 1)
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.98
	env.tonemap_white = 5.5
	env.ssao_enabled = true
	env.ssao_radius = 0.55
	env.ssao_intensity = 1.15
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.38
	env.glow_strength = 0.72
	env.glow_bloom = 0.08
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_hdr_threshold = 1.25
	env.glow_hdr_scale = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.04, 0.055, 0.09, 1)
	env.fog_density = 0.008
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.name = "WorldEnv"
	we.environment = env
	add_child(we)

func _load_hq() -> void:
	var packed: PackedScene = load(HQ_GLB)
	if packed == null:
		push_error("Firehouse HQ GLB missing: %s" % HQ_GLB)
		return
	hq = packed.instantiate()
	hq.name = "HQ"
	add_child(hq)
	for n in MARKER_NAMES:
		if _find(n) != null:
			marker_count += 1
		else:
			missing_markers.append(n)

func _find(nm: String) -> Node:
	if hq == null:
		return null
	var n := hq.find_child(nm, true, false)
	if n:
		return n
	# Godot sometimes sanitizes dots; try a walk as fallback.
	return _walk_name(hq, nm)

func _walk_name(node: Node, nm: String) -> Node:
	if node.name == nm:
		return node
	for c in node.get_children():
		var hit := _walk_name(c, nm)
		if hit:
			return hit
	return null

func _marker_pos(nm: String) -> Vector3:
	var n := _find(nm)
	if n is Node3D:
		return (n as Node3D).global_position
	return Vector3.ZERO

func _build_backdrop() -> void:
	var tex: Texture2D = load(BACKDROP_TEX)
	var mat := ShaderMaterial.new()
	mat.shader = SKY_SHADER
	mat.set_shader_parameter("sky_tex", tex)
	mat.set_shader_parameter("drift", 0.0035)
	var quad := QuadMesh.new()
	# Wide painted sky behind the HQ. Bottom of the quad sits at street level
	# so the painting never shows under the pavement.
	quad.size = Vector2(96.0, 42.0)
	backdrop = MeshInstance3D.new()
	backdrop.name = "NightBackdrop"
	backdrop.mesh = quad
	backdrop.material_override = mat
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Front of HQ is +Z; camera looks toward -Z. Backdrop sits behind the rooms.
	# Bottom of the 42m quad sits at y = -4.5, sealed further by EarthSeal.
	backdrop.position = Vector3(0.0, 16.5, -24.0)
	add_child(backdrop)

func _seal_below_street() -> void:
	# Extra dark earth under the street so angled/overview cameras never catch sky.
	var mesh := BoxMesh.new()
	mesh.size = Vector3(220.0, 10.0, 90.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.035, 0.032, 0.03, 1)
	mat.roughness = 0.95
	mat.metallic = 0.0
	var mi := MeshInstance3D.new()
	mi.name = "EarthSeal"
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = Vector3(0.0, -6.4, 8.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_lighting() -> void:
	var moon := DirectionalLight3D.new()
	moon.name = "MoonKey"
	moon.light_color = Color(0.62, 0.72, 0.95, 1)
	moon.light_energy = 0.38
	moon.shadow_enabled = true
	moon.shadow_blur = 1.6
	moon.rotation_degrees = Vector3(-42.0, 38.0, 0.0)
	add_child(moon)

	var fill := DirectionalLight3D.new()
	fill.name = "StreetFill"
	fill.light_color = Color(0.35, 0.42, 0.58, 1)
	fill.light_energy = 0.18
	fill.rotation_degrees = Vector3(-18.0, 200.0, 0.0)
	add_child(fill)

	# Tight overhead pools per floor, matching the v8 Cycles pools.
	_add_spot("Pool4F_L", Vector3(-5.2, 15.55, -3.2), Vector3(-5.2, 12.2, -3.2), Color(1.0, 0.82, 0.58), 4.6, 30.0, "4f")
	_add_spot("Pool4F_R", Vector3(3.6, 15.55, -3.2), Vector3(3.6, 12.2, -3.2), Color(1.0, 0.80, 0.55), 4.0, 30.0, "4f")
	_add_spot("Pool3F_Tanks", Vector3(-5.4, 11.55, -4.4), Vector3(-5.4, 8.2, -4.6), Color(0.35, 1.0, 0.55), 5.2, 28.0, "3f")
	_add_spot("Pool3F_Lab", Vector3(1.4, 11.55, -3.4), Vector3(1.4, 8.2, -3.6), Color(0.45, 0.95, 0.62), 3.6, 32.0, "3f")
	_add_spot("Pool2F_Bench", Vector3(-4.6, 7.45, -3.4), Vector3(-4.6, 4.15, -3.5), Color(0.62, 0.78, 0.95), 4.4, 30.0, "2f")
	_add_spot("Pool2F_Range", Vector3(4.4, 7.45, -3.2), Vector3(4.4, 4.15, -3.3), Color(0.70, 0.82, 1.0), 3.8, 30.0, "2f")
	_add_spot("Pool1F_Bay", Vector3(-5.4, 3.45, -2.6), Vector3(-5.4, 0.1, -2.7), Color(0.85, 0.88, 0.95), 4.8, 34.0, "1f")
	_add_spot("Pool1F_Admin", Vector3(3.0, 3.45, -2.8), Vector3(2.8, 0.2, -3.0), Color(1.0, 0.82, 0.55), 2.2, 32.0, "1f")
	_add_spot("PoolB1", Vector3(-1.2, -0.55, -2.2), Vector3(-1.2, -4.2, -2.4), Color(1.0, 0.42, 0.18), 5.0, 32.0, "b1")

	# Motivated bounce.
	_add_omni("Bounce4F", Vector3(-1.0, 13.6, -3.4), Color(1.0, 0.78, 0.52), 1.05, 8.0, "4f")
	_add_omni("Bounce3F", Vector3(-3.2, 9.6, -4.2), Color(0.25, 0.95, 0.48), 1.35, 7.5, "3f")
	_add_omni("Bounce2F", Vector3(-1.0, 5.5, -3.4), Color(0.45, 0.62, 0.88), 1.05, 8.0, "2f")
	_add_omni("Bounce1FBay", Vector3(-5.4, 1.6, -2.8), Color(0.7, 0.74, 0.82), 0.95, 7.0, "1f")
	_add_omni("Bounce1FAdmin", Vector3(3.2, 1.7, -3.0), Color(1.0, 0.76, 0.42), 0.7, 5.5, "1f")
	_add_omni("BounceB1", Vector3(0.4, -3.2, -2.4), Color(1.0, 0.38, 0.16), 1.25, 7.0, "b1")

	janine_light = _add_omni("JanineLamp", Vector3(3.35, 1.52, -2.35), Color(1.0, 0.78, 0.42), 3.4, 4.6, "1f")
	janine_light.omni_attenuation = 1.6
	containment_light = _add_omni("ContainmentWarn", Vector3(-1.13, -2.4, -1.1), Color(1.0, 0.28, 0.12), 2.2, 5.2, "b1")

	_place_street_lamps()

func _add_spot(nm: String, from: Vector3, to: Vector3, col: Color, energy: float, angle: float, floor_id: String) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.name = nm
	s.light_color = col
	s.light_energy = energy
	s.spot_range = 8.5
	s.spot_angle = angle
	s.spot_attenuation = 1.35
	s.shadow_enabled = true
	s.shadow_blur = 1.2
	s.position = from
	add_child(s)
	var up := Vector3.UP
	if absf((to - from).normalized().dot(Vector3.UP)) > 0.98:
		up = Vector3.FORWARD
	s.look_at(to, up)
	s.set_meta("floor", floor_id)
	s.set_meta("base_energy", energy)
	practical_lights.append(s)
	return s

func _add_omni(nm: String, pos: Vector3, col: Color, energy: float, rng: float, floor_id: String) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.name = nm
	o.light_color = col
	o.light_energy = energy
	o.omni_range = rng
	o.omni_attenuation = 1.25
	o.shadow_enabled = false
	o.position = pos
	add_child(o)
	o.set_meta("floor", floor_id)
	o.set_meta("base_energy", energy)
	practical_lights.append(o)
	return o

func _place_street_lamps() -> void:
	if hq == null:
		return
	var housings: Array = []
	_collect_named(hq, "Lamp housing", housings)
	var i := 0
	for h in housings:
		if not (h is Node3D):
			continue
		var hp: Vector3 = (h as Node3D).global_position
		var spot := SpotLight3D.new()
		spot.name = "StreetLamp_%d" % i
		spot.light_color = Color(1.0, 0.78, 0.48, 1)
		spot.light_energy = 4.6
		spot.spot_range = 9.0
		spot.spot_angle = 42.0
		spot.spot_attenuation = 1.1
		spot.shadow_enabled = true
		spot.position = hp + Vector3(0.0, -0.05, 0.15)
		add_child(spot)
		spot.look_at(Vector3(hp.x, 0.02, hp.z + 1.4), Vector3.UP)
		spot.set_meta("floor", "street")
		spot.set_meta("base_energy", 4.6)
		street_spots.append(spot)
		practical_lights.append(spot)
		i += 1
	if street_spots.is_empty():
		# Fallback pools under the known gooseneck lamps from the v8 blockout.
		for p in [Vector3(-12.25, 4.3, 0.0), Vector3(9.6, 4.3, -4.1)]:
			var spot := SpotLight3D.new()
			spot.light_color = Color(1.0, 0.78, 0.48, 1)
			spot.light_energy = 4.4
			spot.spot_range = 9.0
			spot.spot_angle = 44.0
			spot.position = p
			add_child(spot)
			spot.look_at(Vector3(p.x, 0.02, p.z + 1.2), Vector3.UP)
			spot.set_meta("base_energy", 4.4)
			street_spots.append(spot)
			practical_lights.append(spot)

func _collect_named(node: Node, needle: String, out: Array) -> void:
	if str(node.name).begins_with(needle):
		out.append(node)
	for c in node.get_children():
		_collect_named(c, needle, out)

func _dress_materials() -> void:
	if hq == null:
		return
	_walk_meshes(hq, _dress_mesh)

func _walk_meshes(node: Node, cb: Callable) -> void:
	if node is MeshInstance3D:
		cb.call(node)
	for c in node.get_children():
		_walk_meshes(c, cb)

func _dress_mesh(mi: MeshInstance3D) -> void:
	var nm := str(mi.name)
	var low := nm.to_lower()
	# Wet pavement specular under the streetlamps.
	if low.contains("asphalt") or low.contains("pavement") or low.contains("sidewalk") or low.contains("street center") or low.contains("street section") or low.contains("v8_street"):
		_wet_mesh(mi)
	if nm.begins_with("Mesh_314"):
		_apply_glass(mi)
	if nm.begins_with("Neighbor_LitWindow"):
		if neighbor_flicker == null and nm.ends_with("L_1"):
			neighbor_flicker = mi
	# Keep foundation earth dark and unshiny.
	if nm.begins_with("v8_foundation") or nm.begins_with("v8_street"):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _wet_mesh(mi: MeshInstance3D) -> void:
	var mat := mi.get_active_material(0)
	if mat is StandardMaterial3D:
		var wet: StandardMaterial3D = (mat as StandardMaterial3D).duplicate()
		wet.roughness = minf(wet.roughness, 0.28)
		wet.metallic = maxf(wet.metallic, 0.12)
		wet.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
		mi.material_override = wet
	elif mat is BaseMaterial3D:
		var wet2: BaseMaterial3D = (mat as BaseMaterial3D).duplicate()
		wet2.roughness = 0.26
		mi.material_override = wet2

func _apply_glass(mi: MeshInstance3D) -> void:
	var sm := ShaderMaterial.new()
	sm.shader = GLASS_SHADER
	mi.material_override = sm
	glass_mats.append(sm)

func _wire_screens() -> void:
	_bind_crt("v7_Screen_LabMain", "res://assets/firehouse/screens/lab_vitals.png", Color(0.38, 0.82, 0.58), "3f", 0.50)
	_bind_crt("v7_Screen_LabSide", "res://assets/firehouse/screens/lab_vitals.png", Color(0.38, 0.82, 0.58), "3f", 0.62)
	_bind_crt("v7_Screen_WkGauge_0", "res://assets/firehouse/screens/workshop_charge.png", Color(0.78, 0.62, 0.32), "2f", 0.48)
	_bind_crt("v7_Screen_WkGauge_1", "res://assets/firehouse/screens/workshop_charge.png", Color(0.78, 0.62, 0.32), "2f", 0.48)
	_bind_crt("v7_Screen_WkGauge_2", "res://assets/firehouse/screens/workshop_charge.png", Color(0.78, 0.62, 0.32), "2f", 0.48)
	_bind_crt("v7_Screen_BenchScope", "res://assets/firehouse/screens/workshop_charge.png", Color(0.78, 0.62, 0.32), "2f", 0.44)
	_bind_crt("b1_console_upper_screen", "res://assets/firehouse/screens/containment_status.png", Color(0.40, 0.78, 0.62), "b1", 0.50)
	_bind_crt("b1_console_lower_screen", "res://assets/firehouse/screens/containment_status.png", Color(0.40, 0.78, 0.62), "b1", 0.46)
	_bind_admin_map()

func _place_ecto1() -> void:
	# The approved v8 GLB ships the bay, chocks, and contact shadow; the car
	# mesh itself was not in the export. Stage a readable Ecto-1 so 1F matches
	# the locked front still.
	var root := Node3D.new()
	root.name = "Ecto1"
	var mark := _marker_pos("marker_dispatch_ecto")
	root.position = Vector3(mark.x, 0.0, mark.z)
	root.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	add_child(root)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.86, 0.86, 0.84)
	body_mat.roughness = 0.42
	body_mat.metallic = 0.08
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.72, 0.12, 0.10)
	red.roughness = 0.4
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12, 0.16, 0.2, 0.85)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	glass.metallic = 0.2
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.08, 0.09)
	dark.roughness = 0.55
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.7, 0.72, 0.74)
	chrome.metallic = 0.85
	chrome.roughness = 0.25

	_ecto_box(root, "Body", Vector3(0, 0.62, 0), Vector3(4.6, 0.85, 1.85), body_mat)
	_ecto_box(root, "Cabin", Vector3(-0.35, 1.28, 0), Vector3(2.5, 0.7, 1.72), body_mat)
	_ecto_box(root, "Stripe", Vector3(0, 0.72, 0), Vector3(4.62, 0.12, 1.87), red)
	_ecto_box(root, "Windshield", Vector3(0.85, 1.28, 0), Vector3(0.08, 0.52, 1.5), glass)
	_ecto_box(root, "RearGlass", Vector3(-1.5, 1.28, 0), Vector3(0.08, 0.48, 1.5), glass)
	_ecto_box(root, "BumperF", Vector3(2.35, 0.38, 0), Vector3(0.18, 0.22, 1.9), chrome)
	_ecto_box(root, "BumperR", Vector3(-2.35, 0.38, 0), Vector3(0.18, 0.22, 1.9), chrome)
	_ecto_box(root, "RoofRack", Vector3(-0.2, 1.72, 0), Vector3(2.2, 0.08, 1.4), dark)
	_ecto_box(root, "PackA", Vector3(-0.7, 1.88, 0.28), Vector3(0.7, 0.22, 0.28), dark)
	_ecto_box(root, "PackB", Vector3(0.2, 1.88, -0.28), Vector3(0.7, 0.22, 0.28), dark)
	for xz in [Vector2(1.45, 0.82), Vector2(1.45, -0.82), Vector2(-1.45, 0.82), Vector2(-1.45, -0.82)]:
		var wheel := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.32
		cyl.bottom_radius = 0.32
		cyl.height = 0.22
		wheel.mesh = cyl
		wheel.material_override = dark
		wheel.rotation_degrees = Vector3(0, 0, 90)
		wheel.position = Vector3(xz.x, 0.32, xz.y)
		root.add_child(wheel)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.92, 0.75)
	lamp.light_energy = 0.55
	lamp.omni_range = 3.2
	lamp.position = Vector3(2.2, 0.7, 0)
	root.add_child(lamp)

func _ecto_box(parent: Node3D, nm: String, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

func _bind_crt(node_name: String, tex_path: String, tint: Color, floor_id: String, bright: float) -> void:
	_bind_crt_tex(node_name, load(tex_path), tint, floor_id, bright, 0.42)

func _bind_crt_tex(node_name: String, tex: Texture2D, tint: Color, floor_id: String, bright: float, desat: float) -> void:
	var n := _find(node_name)
	if n == null or not (n is MeshInstance3D):
		push_warning("CRT screen missing: %s" % node_name)
		return
	var mi := n as MeshInstance3D
	# Darken the authored glass so the overlay CRT is the readable face.
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = Color(0.015, 0.018, 0.02, 1)
	mi.material_override = glass
	# Authored screen meshes are 1x1 XZ planes; node scale.x/z is width/height.
	var quad := QuadMesh.new()
	quad.size = Vector2(maxf(mi.scale.x, 0.2), maxf(mi.scale.z, 0.12))
	var overlay := MeshInstance3D.new()
	overlay.name = "CRT_%s" % node_name
	overlay.mesh = quad
	# Textured dark-glass base so the phosphor PNG stays readable, then a CRT
	# shader pass for scanlines / refresh roll / flicker.
	var base := StandardMaterial3D.new()
	base.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	base.albedo_texture = tex
	base.albedo_color = Color(tint.r * 0.55, tint.g * 0.55, tint.b * 0.55, 1)
	base.emission_enabled = true
	base.emission_texture = tex
	base.emission = tint
	base.emission_energy_multiplier = bright * 0.85
	overlay.material_override = base
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(overlay)
	overlay.global_position = mi.global_position + Vector3(0.0, 0.0, 0.025)

	var scan := MeshInstance3D.new()
	scan.name = "CRTScan_%s" % node_name
	scan.mesh = quad
	var sm := ShaderMaterial.new()
	sm.shader = CRT_SHADER
	sm.set_shader_parameter("screen_tex", tex)
	sm.set_shader_parameter("phosphor_tint", Vector3(tint.r, tint.g, tint.b))
	sm.set_shader_parameter("brightness", bright * 0.55)
	sm.set_shader_parameter("anim_speed", 0.35)
	sm.set_shader_parameter("desat", desat)
	scan.material_override = sm
	scan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(scan)
	scan.global_position = mi.global_position + Vector3(0.0, 0.0, 0.04)
	screen_mats[node_name] = sm
	screen_floor[node_name] = floor_id
	overlay.set_meta("crt_base", base)
	overlay.set_meta("crt_energy", bright * 0.85)

func _bind_admin_map() -> void:
	map_viewport = SubViewport.new()
	map_viewport.name = "AdminMapViewport"
	map_viewport.size = Vector2i(768, 384)
	map_viewport.transparent_bg = false
	map_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	map_viewport.handle_input_locally = true
	map_viewport.gui_disable_input = false
	add_child(map_viewport)
	map_ctrl = Control.new()
	map_ctrl.set_script(MAP_SCRIPT)
	map_ctrl.size = Vector2(768, 384)
	map_viewport.add_child(map_ctrl)
	if map_ctrl.has_signal("pin_clicked"):
		map_ctrl.pin_clicked.connect(_on_map_pin)

	# Dimmed so Janine's warm lamp pool stays the visual center of 1F Admin.
	_bind_crt_tex("v7_Screen_AdminMap", map_viewport.get_texture(), Color(0.42, 0.68, 0.82), "1f", 0.58, 0.48)

func _on_map_pin(pin_id: String) -> void:
	_select_zone("janine")
	if pin_id == "sedgwick":
		inspect_body.text = _zone_body("janine") + "\n\n[color=#F2C230]SEDGWICK HOTEL[/color] — ballroom job is live. Ecto-1 route locked."
	else:
		inspect_body.text = _zone_body("janine") + "\n\nDispatch pin [color=#38D6E8]%s[/color] acknowledged." % pin_id.to_upper()

func _wire_lab() -> void:
	for t in [1, 2, 3]:
		var pack := {
			"ribbons": [],
			"bubbles": [],
			"particles": [],
			"cores": [],
			"liquid": null,
			"impressions": [],
			"bubble_base": [],
			"particle_base": [],
		}
		_collect_prefix(hq, "lab_tank%d_ecto_ribbon" % t, pack.ribbons)
		_collect_prefix(hq, "lab_tank%d_ecto_wisp" % t, pack.ribbons)
		_collect_prefix(hq, "lab_tank%d_ecto_bubble" % t, pack.bubbles)
		_collect_prefix(hq, "lab_tank%d_ecto_particle" % t, pack.particles)
		_collect_prefix(hq, "lab_tank%d_ecto_core" % t, pack.cores)
		_collect_prefix(hq, "lab_tank%d_ecto_impression" % t, pack.impressions)
		var liq := _find("lab_tank%d_ecto_liquid" % t)
		pack.liquid = liq
		for b in pack.bubbles:
			if b is Node3D:
				pack.bubble_base.append((b as Node3D).position)
		for p in pack.particles:
			if p is Node3D:
				pack.particle_base.append((p as Node3D).position)
		for imp in pack.impressions:
			if imp is Node3D:
				(imp as Node3D).visible = false
		lab_nodes[t] = pack
		_dress_ribbons(t, pack)
		print("[firehouse_hq] tank%d ribbons=%d bubbles=%d particles=%d cores=%d impressions=%d" % [
			t, pack.ribbons.size(), pack.bubbles.size(), pack.particles.size(), pack.cores.size(), pack.impressions.size()
		])

func _dress_ribbons(tank: int, pack: Dictionary) -> void:
	var centers := {
		1: Vector3(-7.28, 9.62, -4.99),
		2: Vector3(-5.39, 9.81, -4.79),
		3: Vector3(-3.39, 9.80, -4.99),
	}
	var cols := {
		1: Vector3(0.20, 0.95, 0.40),
		2: Vector3(0.18, 0.90, 0.48),
		3: Vector3(0.16, 0.88, 0.55),
	}
	var speeds := {1: 0.55, 2: -0.85, 3: 0.38}
	for r in pack.ribbons:
		if not (r is MeshInstance3D):
			continue
		var sm := ShaderMaterial.new()
		sm.shader = RIBBON_SHADER
		sm.set_shader_parameter("tank_center", centers[tank])
		sm.set_shader_parameter("ecto_color", cols[tank])
		sm.set_shader_parameter("swirl_speed", speeds[tank])
		sm.set_shader_parameter("energy", 0.78)
		(r as MeshInstance3D).material_override = sm
		if not pack.has("ribbon_mats"):
			pack["ribbon_mats"] = []
		pack.ribbon_mats.append(sm)

func _collect_prefix(node: Node, prefix: String, out: Array) -> void:
	if node == null:
		return
	if str(node.name).begins_with(prefix):
		out.append(node)
	for c in node.get_children():
		_collect_prefix(c, prefix, out)

func _wire_zones() -> void:
	_add_zone("barracks", "4F — Barracks", "4f", "marker_click_4F_barracks", Vector3(8.5, 2.4, 3.2),
		"Bunks made, gym quiet. Winston's already claimed the good pillow.")
	_add_zone("bunks", "4F — Bunk Room", "4f", "marker_idle_4F_bunks", Vector3(3.4, 2.2, 2.6),
		"Four bunks, one fire pole, zero chance anyone sleeps through a 3 a.m. call.")
	_add_zone("gym", "4F — Rec / Gym", "4f", "marker_idle_4F_rec", Vector3(3.4, 2.2, 2.6),
		"The heavy bag has seen things. Mostly Ray practicing his swing.")
	_add_zone("lab", "3F — Paranormal Lab", "3f", "marker_click_3F_research", Vector3(8.5, 2.4, 3.2),
		"Specimen vitals nominal. PKE flux 4.82 mG. Egon left a note: do not tap the glass.")
	_add_zone("tanks", "3F — Specimen Tanks", "3f", "marker_idle_3F_lab", Vector3(5.2, 2.6, 2.4),
		"Three active specimens. Slimer-class, Banshee, Imp-orb. Glass is holding. For now.")
	_add_zone("lab_console", "3F — Lab Vitals Console", "3f", "marker_idle_3F_lab", Vector3(2.4, 1.8, 1.8),
		"LAB-03 telemetry live. Containment nominal. Sync 60.0 Hz.")
	_add_zone("workshop", "2F — Workshop & Gear Bay", "2f", "marker_click_2F_workshop", Vector3(8.5, 2.4, 3.2),
		"Packs on the rack. Cyclotron sync 99.4%. Bench unit 04 in service mode.")
	_add_zone("workbench", "2F — Proton Pack Workbench", "2f", "marker_idle_2F_bench", Vector3(3.6, 2.0, 2.4),
		"PACK-01 96% · PACK-02 88% · PACK-03 64% · PACK-04 32%. Somebody skipped charging duty.")
	_add_zone("packs", "2F — Pack Charge Rack", "2f", "marker_pack_rack_1", Vector3(3.8, 1.8, 1.6),
		"Four proton packs seated. Charge bars match the workshop CRT.")
	_add_zone("testrange", "2F — Test Range", "2f", "marker_idle_2F_testrange", Vector3(3.2, 2.0, 2.4),
		"Neutrona stream stable. Vent OK. Please stand behind the line.")
	_add_zone("bay", "1F — Ecto-1 Garage", "1f", "marker_click_1F_dispatch", Vector3(5.0, 2.6, 3.4),
		"Ecto-1 fueled, roof gear strapped, siren sulking. Ready on Janine's word.")
	_add_zone("ecto", "1F — Ecto-1", "1f", "marker_dispatch_ecto", Vector3(3.6, 1.8, 2.8),
		"The car that started it all. Still beat-up. Still faster than the paperwork.")
	_add_zone("admin", "1F — Admin / Recruiting", "1f", "marker_click_1F_admin", Vector3(4.6, 2.6, 3.2),
		"Janine's floor. Invoices, applicants, and the city map that never really sleeps.")
	_add_zone("janine", "1F — Janine's Dispatch Desk", "1f", "marker_janine_desk", Vector3(2.4, 1.6, 2.0),
		"Active calls: 03. Sedgwick Hotel ballroom is waiting. She already printed the invoice.")
	_add_zone("containment", "B1 — Containment Unit", "b1", "marker_click_B1_containment", Vector3(8.5, 2.6, 3.4),
		"Grid pressure 84%. Muon trap seal 96%. WARN: do not lean on the red lever.")
	_add_zone("cu_unit", "B1 — Containment Chamber", "b1", "marker_containment_unit", Vector3(3.2, 2.4, 2.6),
		"Entities: 047. Temp 142 K. Lock engaged. Purge on standby.")
	_add_zone("cu_console", "B1 — Containment Console", "b1", "marker_containment_console", Vector3(2.8, 2.0, 2.2),
		"Laser grid monitor live. Seal holding. Janine wants the monthly reading by Friday.")
	_add_zone("roof", "Roof — Comms", "roof", "marker_click_roof_comms", Vector3(6.0, 2.0, 3.0),
		"Twin dishes tracking PKE weather over Manhattan. The moon is not a ghost. Probably.")

	# Floor click volumes so tapping a storey focuses it.
	_add_floor_click("4f", "marker_click_4F_barracks", Vector3(16.0, 3.4, 6.5))
	_add_floor_click("3f", "marker_click_3F_research", Vector3(16.0, 3.4, 6.5))
	_add_floor_click("2f", "marker_click_2F_workshop", Vector3(16.0, 3.4, 6.5))
	_add_floor_click("1f", "marker_click_1F_admin", Vector3(16.0, 3.4, 6.5))
	_add_floor_click("b1", "marker_click_B1_containment", Vector3(16.0, 3.6, 6.5))

func _add_zone(id: String, title: String, floor_id: String, marker: String, size: Vector3, flavor: String) -> void:
	var pos := _marker_pos(marker)
	zones[id] = {
		"id": id, "title": title, "floor": floor_id, "marker": marker,
		"pos": pos, "size": size, "flavor": flavor,
	}
	var area := Area3D.new()
	area.name = "Zone_%s" % id
	area.position = pos
	area.monitoring = true
	area.monitorable = true
	area.input_ray_pickable = true
	area.collision_layer = 2
	area.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	area.add_child(cs)
	area.set_meta("zone_id", id)
	area.set_meta("floor", floor_id)
	add_child(area)
	zone_areas[id] = area

	var hi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size * 0.98
	hi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.95, 0.78, 0.28, 0.0)
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.78, 0.28)
	mat.emission_energy_multiplier = 0.0
	hi.material_override = mat
	hi.position = pos
	hi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hi)
	highlight_meshes[id] = hi

func _add_floor_click(floor_id: String, marker: String, size: Vector3) -> void:
	var pos := _marker_pos(marker)
	var area := Area3D.new()
	area.name = "FloorClick_%s" % floor_id
	area.position = pos
	area.collision_layer = 4
	area.collision_mask = 0
	area.input_ray_pickable = true
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	area.add_child(cs)
	area.set_meta("floor_click", floor_id)
	add_child(area)

func _build_camera() -> void:
	cam = Camera3D.new()
	cam.name = "Camera3D"
	cam.fov = 36.0
	cam.near = 0.08
	cam.far = 180.0
	cam.current = true
	add_child(cam)
	_snap_camera(_shot("overview"))

func _shot(id: String) -> Dictionary:
	# Front cutaway: camera on +Z looking toward the open face.
	match id:
		"overview":
			# ~15% tighter than a wide establishing frame of the v8 front still.
			return {"pos": Vector3(0.4, 7.8, 34.5), "look": Vector3(0.0, 6.2, -2.4), "fov": 38.0}
		"4f":
			return {"pos": Vector3(0.2, 14.15, 13.4), "look": Vector3(-0.4, 13.55, -3.0), "fov": 36.0}
		"3f":
			return {"pos": Vector3(-1.6, 10.15, 12.8), "look": Vector3(-2.6, 9.55, -4.0), "fov": 36.0}
		"2f":
			return {"pos": Vector3(-0.4, 6.15, 13.0), "look": Vector3(-1.2, 5.55, -3.4), "fov": 36.0}
		"1f":
			return {"pos": Vector3(-0.2, 2.35, 13.6), "look": Vector3(-0.4, 1.55, -2.6), "fov": 36.0}
		"1f_bay":
			return {"pos": Vector3(-5.3, 1.95, 10.2), "look": Vector3(-5.4, 1.25, -2.6), "fov": 36.0}
		"1f_admin":
			return {"pos": Vector3(3.1, 2.05, 9.6), "look": Vector3(2.8, 1.45, -3.0), "fov": 36.0}
		"b1":
			return {"pos": Vector3(0.3, -1.55, 12.4), "look": Vector3(-0.2, -2.85, -2.3), "fov": 36.0}
		"roof":
			return {"pos": Vector3(0.4, 18.4, 12.5), "look": Vector3(0.0, 17.4, -2.4), "fov": 36.0}
		_:
			return _shot("overview")

func _snap_camera(shot: Dictionary) -> void:
	cam.fov = shot.fov
	cam.global_position = shot.pos
	cam.look_at(shot.look, Vector3.UP)

func _apply_focus(id: String, instant := false) -> void:
	focus_id = id
	_refresh_floor_buttons()
	_update_screen_cadence()
	var shot := _shot(id)
	if instant:
		_snap_camera(shot)
		tweening = false
		return
	tweening = true
	if _cam_tween:
		_cam_tween.kill()
	var from_pos := cam.global_position
	var from_fov := cam.fov
	var from_look := from_pos - cam.global_transform.basis.z * 8.0
	_cam_tween = create_tween()
	_cam_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_method(func(t: float) -> void:
		var p: Vector3 = from_pos.lerp(shot.pos, t)
		var lk: Vector3 = from_look.lerp(shot.look, t)
		cam.global_position = p
		cam.look_at(lk, Vector3.UP)
		cam.fov = lerpf(from_fov, shot.fov, t)
	, 0.0, 1.0, 0.85)
	_cam_tween.finished.connect(func() -> void:
		tweening = false
		_snap_camera(shot)
	)

func _update_screen_cadence() -> void:
	var focused_floor := _floor_of_focus(focus_id)
	for nm in screen_mats.keys():
		var sm: ShaderMaterial = screen_mats[nm]
		var fl: String = str(screen_floor.get(nm, ""))
		var speed := 0.28
		if focused_floor == "":
			speed = 0.32
		elif fl == focused_floor:
			speed = 1.0
		else:
			speed = 0.06
		sm.set_shader_parameter("anim_speed", speed)
	if map_ctrl and map_ctrl.has_method("set_cadence"):
		var mc := 0.35
		if focused_floor == "1f":
			mc = 1.0
		elif focused_floor != "":
			mc = 0.08
		map_ctrl.set_cadence(mc)
	if map_viewport:
		map_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if (focused_floor == "" or focused_floor == "1f") else SubViewport.UPDATE_ONCE

func _floor_of_focus(id: String) -> String:
	if id == "overview":
		return ""
	if id.begins_with("1f"):
		return "1f"
	if zones.has(id):
		return str(zones[id].floor)
	return id

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "HUD"
	add_child(hud_layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(ui)

	var top := _mk_panel(Vector2(16, 12), Vector2(520, 44))
	var title := _mk_label("HOOK & LADDER NO. 8  ·  FIREHOUSE HQ", 13, COL_INK)
	title.position = Vector2(16, 8)
	title.size = Vector2(488, 28)
	var tape := TextureRect.new()
	tape.texture = load(UI_DIR + "label_tape_blank.png")
	tape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tape.stretch_mode = TextureRect.STRETCH_SCALE
	tape.position = Vector2(10, 7)
	tape.size = Vector2(500, 30)
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(tape)
	top.add_child(title)

	var hint := _mk_label("1–5 floors   Esc overview   click a room", 11, COL_MUTED)
	hint.position = Vector2(560, 22)
	hint.size = Vector2(420, 22)
	ui.add_child(hint)

	# Bottom floor bar.
	var bar := _mk_panel(Vector2(16, 836), Vector2(980, 52))
	# Viewport is 1600x900; pin bar to bottom via anchors.
	bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bar.offset_left = 16
	bar.offset_top = -64
	bar.offset_right = 996
	bar.offset_bottom = -12
	overview_btn = _mk_btn("OVERVIEW", Vector2(10, 8), Vector2(110, 36), func() -> void: _apply_focus("overview"))
	bar.add_child(overview_btn)
	var labels := {"4f": "4F BARRACKS", "3f": "3F LAB", "2f": "2F WORKSHOP", "1f": "1F BAY / ADMIN", "b1": "B1 CONTAINMENT"}
	var x := 128.0
	for fid in FLOOR_ORDER:
		var captured: String = fid
		var b := _mk_btn(labels[fid], Vector2(x, 8), Vector2(160, 36), func() -> void: _apply_focus(captured))
		bar.add_child(b)
		floor_btns[fid] = b
		x += 168.0

	inspect_panel = _mk_panel(Vector2(0, 0), Vector2(340, 420), "panel_normal.png")
	inspect_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	inspect_panel.offset_left = -360
	inspect_panel.offset_top = -180
	inspect_panel.offset_right = -16
	inspect_panel.offset_bottom = 240
	inspect_panel.visible = false
	inspect_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	inspect_title = _mk_label("ZONE", 15, COL_GOLD)
	inspect_title.position = Vector2(18, 16)
	inspect_title.size = Vector2(304, 28)
	inspect_panel.add_child(inspect_title)
	inspect_body = RichTextLabel.new()
	inspect_body.bbcode_enabled = true
	inspect_body.position = Vector2(18, 50)
	inspect_body.size = Vector2(304, 250)
	inspect_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inspect_body.add_theme_color_override("default_color", COL_PLAIN)
	inspect_body.add_theme_font_size_override("normal_font_size", 13)
	inspect_panel.add_child(inspect_body)
	inspect_actions = HBoxContainer.new()
	inspect_actions.position = Vector2(18, 318)
	inspect_actions.size = Vector2(304, 80)
	inspect_panel.add_child(inspect_actions)

	hover_label = _mk_label("", 12, COL_GOLD)
	hover_label.visible = false
	hover_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hover_label)

func _mk_panel(pos: Vector2, size: Vector2, style_file: String = "panel_normal.png") -> Panel:
	var pnl := Panel.new()
	var sb := StyleBoxTexture.new()
	sb.texture = load(UI_DIR + style_file)
	sb.texture_margin_left = 18
	sb.texture_margin_top = 18
	sb.texture_margin_right = 18
	sb.texture_margin_bottom = 18
	pnl.add_theme_stylebox_override("panel", sb)
	pnl.position = pos
	pnl.size = size
	pnl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(pnl)
	return pnl

func _mk_label(txt: String, px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	var ls := LabelSettings.new()
	ls.font_size = px
	ls.font_color = col
	l.label_settings = ls
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _mk_btn(txt: String, pos: Vector2, size: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = pos
	b.size = size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 11)
	var n := StyleBoxTexture.new()
	n.texture = load(UI_DIR + "button_normal_sm.png")
	n.texture_margin_left = 12
	n.texture_margin_top = 12
	n.texture_margin_right = 12
	n.texture_margin_bottom = 14
	var h := n.duplicate()
	h.texture = load(UI_DIR + "button_hover_sm.png")
	var p := n.duplicate()
	p.texture = load(UI_DIR + "button_selected_sm.png")
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_color_override("font_color", COL_PLAIN)
	b.add_theme_color_override("font_hover_color", COL_GOLD)
	b.pressed.connect(cb)
	return b

func _refresh_floor_buttons() -> void:
	var fl := _floor_of_focus(focus_id)
	if overview_btn:
		overview_btn.modulate = Color(1.15, 1.1, 0.85) if focus_id == "overview" else Color.WHITE
	for fid in floor_btns.keys():
		floor_btns[fid].modulate = Color(1.15, 1.1, 0.85) if fid == fl else Color.WHITE

func _zone_body(id: String) -> String:
	if not zones.has(id):
		return ""
	var z: Dictionary = zones[id]
	var extra := ""
	match id:
		"containment", "cu_unit", "cu_console":
			extra = "\n\n[color=#38D6E8]SEAL[/color]  96%    [color=#F2C230]GRID[/color]  84%    ENTITIES  047"
		"workbench", "packs", "workshop":
			extra = "\n\n[color=#38D6E8]PACK CHARGE[/color]  96 / 88 / 64 / 32%"
		"tanks", "lab", "lab_console":
			extra = "\n\n[color=#7ED957]ACTIVE SPECIMENS[/color]  03    PKE FLUX  4.82 mG"
		"janine", "admin":
			extra = "\n\n[color=#F2C230]DISPATCH[/color]  03 active calls  ·  Sedgwick ballroom queued"
		"bay", "ecto":
			extra = "\n\n[color=#F2C230]ECTO-1[/color]  ready  ·  route: HQ-01 → SEDGWICK"
		"barracks", "bunks", "gym":
			extra = "\n\n[color=#9AA7AD]ROSTER[/color]  Venkman · Stantz · Spengler · Zeddemore"
	return "[color=#9AA7AD]%s[/color]\n\n%s%s" % [str(z.floor).to_upper(), str(z.flavor), extra]

func _select_zone(id: String) -> void:
	if not zones.has(id):
		return
	selected_zone = id
	var z: Dictionary = zones[id]
	var fl: String = str(z.floor)
	if id == "bay" or id == "ecto":
		_apply_focus("1f_bay")
	elif id == "janine" or id == "admin":
		_apply_focus("1f_admin")
	elif fl != "roof":
		_apply_focus(fl)
	else:
		_apply_focus("roof")
	inspect_panel.visible = true
	inspect_title.text = str(z.title)
	inspect_body.text = _zone_body(id)
	for c in inspect_actions.get_children():
		c.queue_free()
	if id in ["janine", "admin", "bay", "ecto"]:
		var go := _mk_btn("LAUNCH MISSION / BALLROOM", Vector2.ZERO, Vector2(220, 36), _launch_ballroom)
		inspect_actions.add_child(go)
	var back := _mk_btn("BACK", Vector2.ZERO, Vector2(80, 36), func() -> void:
		inspect_panel.visible = false
		selected_zone = ""
		_apply_focus("overview")
	)
	inspect_actions.add_child(back)

func _launch_ballroom() -> void:
	get_tree().change_scene_to_file(BALLROOM_SCENE)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				inspect_panel.visible = false
				selected_zone = ""
				_apply_focus("overview")
			KEY_1:
				_apply_focus("4f")
			KEY_2:
				_apply_focus("3f")
			KEY_3:
				_apply_focus("2f")
			KEY_4:
				_apply_focus("1f")
			KEY_5:
				_apply_focus("b1")
			KEY_Q:
				_apply_focus("1f_bay")
			KEY_E:
				_apply_focus("1f_admin")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_click_world(event.position)

func _click_world(screen_pos: Vector2) -> void:
	var hit := _ray_pick(screen_pos)
	if hit.is_empty():
		return
	var col: Object = hit.get("collider")
	if col is Area3D:
		var area := col as Area3D
		if area.has_meta("zone_id"):
			_select_zone(str(area.get_meta("zone_id")))
			return
		if area.has_meta("floor_click"):
			inspect_panel.visible = false
			_apply_focus(str(area.get_meta("floor_click")))

func _ray_pick(screen_pos: Vector2) -> Dictionary:
	var from := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	var to := from + dir * 120.0
	var space := get_world_3d().direct_space_state
	# Prefer zone volumes (layer 2), then floor clicks (layer 4).
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.collision_mask = 2
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		q.collision_mask = 4
		hit = space.intersect_ray(q)
	return hit

func _process(delta: float) -> void:
	_time += delta
	_update_hover()
	_animate_lab(delta)
	_animate_ambient(delta)
	_update_parallax(delta)
	_pulse_highlights()

func _update_hover() -> void:
	if cam == null:
		return
	var mp := get_viewport().get_mouse_position()
	var hit := _ray_pick(mp)
	var zid := ""
	if not hit.is_empty() and hit.get("collider") is Area3D:
		var area := hit.collider as Area3D
		if area.has_meta("zone_id"):
			zid = str(area.get_meta("zone_id"))
	hover_zone = zid
	if zid != "" and zones.has(zid):
		hover_label.visible = true
		hover_label.text = str(zones[zid].title)
		hover_label.position = mp + Vector2(16, 18)
	else:
		hover_label.visible = false

func _pulse_highlights() -> void:
	for id in highlight_meshes.keys():
		var mi: MeshInstance3D = highlight_meshes[id]
		var mat: StandardMaterial3D = mi.material_override
		var on: bool = (str(id) == hover_zone) or (str(id) == selected_zone)
		var a: float = (0.10 + 0.05 * sin(_time * 3.0)) if on else 0.0
		mat.albedo_color.a = a
		mat.emission_energy_multiplier = 0.55 if on else 0.0

func _update_parallax(delta: float) -> void:
	if tweening or cam == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var mp := get_viewport().get_mouse_position()
	var target := Vector2.ZERO
	if focus_id == "overview" and vp.x > 1.0:
		target = Vector2((mp.x / vp.x) * 2.0 - 1.0, (mp.y / vp.y) * 2.0 - 1.0) * 0.35
	parallax = parallax.lerp(target, 1.0 - exp(-delta * 3.0))
	var shot := _shot(focus_id)
	var pos: Vector3 = shot.pos + Vector3(parallax.x * 0.55, -parallax.y * 0.22, 0.0)
	cam.global_position = pos
	cam.look_at(shot.look, Vector3.UP)
	cam.fov = shot.fov

func _animate_lab(delta: float) -> void:
	var lab_live := focus_id == "overview" or _floor_of_focus(focus_id) == "3f"
	var spd := 1.0 if lab_live else 0.12
	for t in lab_nodes.keys():
		var pack: Dictionary = lab_nodes[t]
		var pulse_r := 0.8 + 0.2 * sin(_time * (1.4 + 0.25 * float(t)) * spd)
		if pack.has("ribbon_mats"):
			for sm in pack.ribbon_mats:
				sm.set_shader_parameter("pulse", pulse_r)
				sm.set_shader_parameter("anim_speed", spd)
		var i := 0
		for b in pack.bubbles:
			if b is Node3D and i < pack.bubble_base.size():
				var base: Vector3 = pack.bubble_base[i]
				var y := base.y + fmod(_time * (0.18 + 0.04 * float(t)) * spd + float(i) * 0.11, 1.35)
				(b as Node3D).position = Vector3(base.x + sin(_time * 1.3 + float(i)) * 0.03, y, base.z)
			i += 1
		i = 0
		for p in pack.particles:
			if p is Node3D and i < pack.particle_base.size():
				var basep: Vector3 = pack.particle_base[i]
				(p as Node3D).position = basep + Vector3(
					sin(_time * 1.1 * spd + float(i)) * 0.025,
					cos(_time * 0.9 * spd + float(i) * 0.4) * 0.04,
					sin(_time * 0.7 * spd + float(i) * 0.7) * 0.025
				)
			i += 1
		var pulse := 0.75 + 0.25 * sin(_time * (1.6 + 0.3 * float(t)) * spd)
		for c in pack.cores:
			_pulse_emission(c, pulse)
		if pack.liquid is MeshInstance3D:
			_pulse_emission(pack.liquid, 0.85 + 0.15 * sin(_time * 1.2 * spd))
	for gm in glass_mats:
		gm.set_shader_parameter("pulse", 0.5 + 0.5 * sin(_time * 1.4))

	# Occasional spectral hand on tank 3.
	_impression_cd -= delta
	if _impression_left > 0.0:
		_impression_left -= delta
		var fade := 1.0
		if _impression_left > 1.5:
			fade = clampf((2.0 - _impression_left) / 0.4, 0.0, 1.0)
		elif _impression_left < 0.4:
			fade = clampf(_impression_left / 0.4, 0.0, 1.0)
		_set_impression_visible(true, fade)
		if _impression_left <= 0.0:
			_set_impression_visible(false, 0.0)
			_impression_cd = 7.5 + randf() * 6.0
	elif _impression_cd <= 0.0 and lab_live:
		_impression_left = 1.8
		_set_impression_visible(true, 0.0)

func _set_impression_visible(on: bool, fade: float) -> void:
	if not lab_nodes.has(3):
		return
	for imp in lab_nodes[3].impressions:
		if imp is Node3D:
			(imp as Node3D).visible = on
			_pulse_emission(imp, fade)

func _pulse_emission(node: Node, amount: float) -> void:
	if not (node is MeshInstance3D):
		return
	var mi := node as MeshInstance3D
	var mat := mi.material_override
	if mat == null:
		mat = mi.get_active_material(0)
		if mat:
			mat = mat.duplicate()
			mi.material_override = mat
	if mat is StandardMaterial3D:
		var sm := mat as StandardMaterial3D
		sm.emission_enabled = true
		sm.emission_energy_multiplier = clampf(amount, 0.0, 1.35)  # never clip white
	elif mat is BaseMaterial3D:
		(mat as BaseMaterial3D).emission_energy_multiplier = clampf(amount, 0.0, 1.35)

func _animate_ambient(delta: float) -> void:
	# Soft breathing on practicals.
	for l in practical_lights:
		if not is_instance_valid(l):
			continue
		var base := float(l.get_meta("base_energy", 1.0))
		var breath := 0.94 + 0.06 * sin(_time * 1.15 + float(l.get_instance_id() % 17))
		l.light_energy = base * breath
	if janine_light:
		janine_light.light_energy = 3.4 * (0.96 + 0.04 * sin(_time * 2.2))
	if containment_light:
		var warn: float = 0.7 + 0.3 * absf(sin(_time * 2.8))
		containment_light.light_energy = 2.2 * warn
	if neighbor_flicker:
		var flick := 1.0
		if fmod(_time, 5.7) < 0.12:
			flick = 0.25
		elif fmod(_time + 1.3, 8.9) < 0.08:
			flick = 0.55
		_pulse_emission(neighbor_flicker, flick)
	# Soft CRT brightness breathing on the textured glass.
	for child in get_children():
		if str(child.name).begins_with("CRT_") and child is MeshInstance3D:
			var base = (child as MeshInstance3D).get_meta("crt_base", null)
			if base is StandardMaterial3D:
				var fl := ""
				var key := str(child.name).trim_prefix("CRT_")
				fl = str(screen_floor.get(key, ""))
				var focused := _floor_of_focus(focus_id)
				var live := focused == "" or focused == fl
				var breath := 0.92 + 0.08 * sin(_time * (1.6 if live else 0.35))
				var energy := float((child as MeshInstance3D).get_meta("crt_energy", 0.42))
				(base as StandardMaterial3D).emission_energy_multiplier = energy * breath

func get_validation_report() -> Dictionary:
	return {
		"markers": marker_count,
		"missing": missing_markers,
		"screens": screen_mats.size(),
		"zones": zones.size(),
		"tanks": lab_nodes.size(),
		"hq": hq != null,
		"cam": cam != null,
		"map": map_viewport != null,
	}
