extends Node3D
# Sedgewick 3D transition test: the locked 35-degree camera rig with the
# painterly ballroom backdrop behind a 3D parquet floor and the 3D cast on it.
# The camera rig is the shared twin of camtest.gd (same self-calibrating fit).
# 2D slice constants: canvas 512x640, character baseline y=494 (0.772 from top).

const PITCH_DEG := 35.0      # Court-locked camera elevation
const FOV_DEG := 40.0
const FEET_FRAC := 494.0 / 640.0
const HEIGHT_FRAC := 0.42   # Steve Dec 20: pull the wide shot back; characters smaller in frame
const SLIMER_SCALE := 0.74   # +17.5% bigger Slimer per Steve's playtest polish (was 0.63)
var CHAR_PITCH_FACTOR := 0.8  # lean-back fraction of the camera depression so faces and packs read, not crowns (Steve Dec 20 ~1:48 AM); T cycles it live for the second-opinion session
const SLIMER_HOVER := 0.22   # Steve: Slimer hovers cleanly off the parquet
const PULL_PITCH_DEG := 55.0   # reveal target: XCOM-style back-iso (Steve's Dec 20 ref shot)
const UalRetarget := preload("res://scripts/ual_retarget.gd")
const UAL_PACKS := ["res://animation/UAL1_Standard.glb", "res://animation/UAL2_Standard.glb"]
const PULL_HEIGHT_FRAC := 0.125  # Steve Dec 20 ~1:48 AM: "scale could come up a touch" (was 0.10)  # busters ~10% of frame, per the ref
const PULL_FEET_FRAC := 0.64   # seats the composition low so the wall props stay framed
const PULL_HOLD_FRAMES := 25   # hold the locked shot ~0.4s before pulling
const PULL_FRAMES := 270       # ~4.5s ease at 60fps
var _backdrop_prints := true
const BACKDROP_Z := 3.0      # painted wall stands this far behind Peter
# 3D slice runs 16:9 landscape (Steve's call, Dec 20): the portrait canvas was
# inherited from the 2D slice and never fit a real screen. The vertical
# composition: feet 0.772 carries over; on-screen height re-aimed ~0.42 (wide shot) per Steve.
const ASPECT := 1600.0 / 900.0
# Steve's Dec 20 ~1:44 AM ruling: "backdrop as hero, floor invisible except
# shadows, scale matched to the painting, magenta nowhere near the final
# frame." Dunc's painting is a camera-facing hero screen covering the whole
# frustum behind the cast; the 3D floor is an invisible shadow catcher.
const BACKDROP_TEX := "res://assets/ballroom/ballroom-backdrop-v1.jpg"
# The painting displays at native aspect on the camera-facing screen, windowed
# to trim its vignette edges (u 5..95%) and centered on the wall/floor
# junction (v 5.6..94.4%: stage, windows, tables and painted floor all in).
const PAINTING_U0 := 0.05
const PAINTING_U1 := 0.95
const PAINTING_V0 := 0.056
const PAINTING_V1 := 0.944
const SCREEN_SETBACK := 2.0      # screen sits this far behind the cast's mid
const SCREEN_MARGIN := 1.05      # screen covers the frustum plus this margin

var peter: Node3D
var peter_shadow: MeshInstance3D
var slimer: Node3D
var slimer_shadow: MeshInstance3D
var framing_anchor: Node3D   # node the camera fit and backdrop park behind (the play slice re-aims it at the active buster)

func _ready() -> void:
	_spawn_cast()
	# Opening bump (Steve, Dec 22): the showcase staging below (tight shot,
	# Peter + Slimer posed centre-frame, ~60 settle frames) used to render for
	# about a second before the playable slice moved everyone to the tactical
	# start. When the play slice is going to take over, keep the showcase cast
	# and trap hidden until begin_play() has placed the squad, so the game
	# opens straight into the starting tactical state. Headless gate runs
	# never start play, so they keep the showcase exactly as before.
	var play_node: Node = get_node_or_null("Play")
	var play_takes_over: bool = play_node != null and DisplayServer.get_name() != "headless"
	if play_takes_over:
		peter.visible = false
		if peter_shadow:
			peter_shadow.visible = false
		slimer.visible = false
		get_node("Trap").visible = false
	# Dunc's painting carried the furniture and the Atlas mesh carries it now,
	# baked into the room itself; the sprite props stay retired.
	for prop_name in ["PropBanquetL", "PropBanquetR", "PropPalm"]:
		get_node(prop_name).visible = false
	# Atlas room (Steve, Dec 21): the ballroom is a true 3D mesh built from
	# the Atlas posed RGBD - real depth, real scale (x0.5 to game units),
	# floor at y=0 - so the camera moves honestly against it. The flat
	# painting and the invisible shadow-catcher floor are both retired.
	_build_room()
	apply_lighting_preset("moody")
	var key: DirectionalLight3D = $KeyLight
	key.rotation_degrees = Vector3(-52, -24, 0)
	var fill: DirectionalLight3D = $FillLight
	fill.rotation_degrees = Vector3(-34, 155, 0)   # cold moon raking in through the north windows
	await get_tree().process_frame
	await get_tree().process_frame
	_fit_camera()
	_place_backdrop($Camera3D)   # first pass leans the cast into the aim
	_fit_camera()                # re-solve framing on the leaned geometry
	_place_backdrop($Camera3D)
	var pap: AnimationPlayer = _find_anim(peter)
	if pap and pap.has_animation("Idle") and pap.has_animation("Walk"):
		pap.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		pap.play("Idle")
	elif pap and not peter.has_meta("sedgewick_ual_wired"):
		var pwired: Dictionary = UalRetarget.retarget(peter, UAL_PACKS, {"Idle_Loop": true}, {"legs_rest": true})
		if pwired.get("added", 0) > 0:
			peter.set_meta("sedgewick_ual_wired", true)
			pap.play("ual/Idle_Loop")
		else:
			_play_looped(pap)
	else:
		_play_looped(pap)
	var ap2: AnimationPlayer = _find_anim(slimer)
	if ap2 and ap2.has_animation("Idle"):
		ap2.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		ap2.speed_scale = 1.0
		ap2.play("Idle")
	else:
		if ap2:
			ap2.speed_scale = 0.5
		_play_looped(ap2)

	# Hover settling: the walk clip drops the rig root the frame it starts, so
	# let the pose settle, then lift Slimer until his lowest point holds
	# SLIMER_HOVER clear of the parquet at every phase of the cycle.
	for i in range(60):
		await get_tree().process_frame
		var wmin: float = _merged_aabb(slimer).position.y
		if wmin < SLIMER_HOVER:
			slimer.position.y += SLIMER_HOVER - wmin
	print("[sedgewick3d] hover: y=%.3f min=%.3f" % [slimer.position.y, _merged_aabb(slimer).position.y])

	# Opening pullback cut per Steve (Dec 21): the zoom is gone. The scene
	# opens on the locked tight shot and holds it; the playable slice takes
	# over from here. (The PULL_* consts stay for the gate's framing math.)
	var cam: Camera3D = $Camera3D
	_backdrop_prints = false
	_place_supports(cam)
	# Hand the scene to the playable slice (never headless: the gates own that run)
	var play: Node = get_node_or_null("Play")
	if play and DisplayServer.get_name() != "headless":
		play.call("begin_play", self)
		# reveal Peter only once the tactical start is staged (Slimer stays
		# hidden until the hunt reveals him)
		peter.visible = true
		if peter_shadow:
			peter_shadow.visible = true
	# The walk clip keeps owning the inner rig root, so keep the outer hover
	# honest for the scene's whole life, not just the opening settle.
	while is_inside_tree():
		await get_tree().process_frame
		var wmin: float = _merged_aabb(slimer).position.y
		if wmin < SLIMER_HOVER:
			slimer.position.y += SLIMER_HOVER - wmin

func _spawn_cast() -> void:
	peter = (load("res://models/peter.glb") as PackedScene).instantiate()
	add_child(peter)
	peter.rotation_order = EULER_ORDER_XYZ  # lean-back composes in world space, after yaw
	_ground(peter)
	# The shadow-catcher floor can't receive the shadow-map pass (transparent
	# surfaces take no shadows in the compatibility renderer), so Peter grounds
	# with the same soft contact blob Slimer carries (Steve's Dec 20 ~2 AM note).
	peter_shadow = _add_contact_shadow(peter.position + Vector3(0, 0, 0.12), 1.0, 0.7)
	slimer = (load("res://models/slimer.glb") as PackedScene).instantiate()
	slimer.rotation_order = EULER_ORDER_XYZ
	slimer.scale = Vector3.ONE * SLIMER_SCALE
	slimer.position = Vector3(0.8, 0, -1.3)
	add_child(slimer)
	_apply_slimer_ectoplasm(slimer)
	_ground(slimer, SLIMER_HOVER)
	# Keep slimer_shadow node for API compatibility, but hide it: a glowing translucent ghost
	# shouldn't cast a solid black floor blob (and leaving it visible caused the orphan floor shadow!).
	slimer_shadow = _add_contact_shadow(slimer.position + Vector3(0, 0, 0.16), 1.25, 0.9)
	slimer_shadow.visible = false
	framing_anchor = peter

func _apply_slimer_ectoplasm(n: Node3D) -> void:
	# Translucent + glowing radioactive ectoplasm shader preserving Slimer's original texture detail
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform bool has_tex = false;
uniform vec4 ecto_tint : source_color = vec4(0.45, 1.0, 0.48, 1.0);
uniform vec4 rim_color : source_color = vec4(0.32, 1.0, 0.44, 1.0);
uniform float core_alpha : hint_range(0.2, 1.0) = 0.70;
uniform float rim_alpha : hint_range(0.2, 1.0) = 0.94;
uniform float rim_power : hint_range(0.5, 6.0) = 2.1;
uniform float core_emission : hint_range(0.0, 4.0) = 0.95;
uniform float rim_emission : hint_range(0.0, 6.0) = 1.85;

void fragment() {
	vec3 base = ecto_tint.rgb;
	if (has_tex) {
		vec3 t = texture(albedo_tex, UV).rgb;
		base = mix(t, t * ecto_tint.rgb * 1.28, 0.55);
	}
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	ALBEDO = base;
	ROUGHNESS = 0.28;
	METALLIC = 0.0;
	EMISSION = base * core_emission + rim_color.rgb * (fresnel * rim_emission);
	ALPHA = clamp(mix(core_alpha, rim_alpha, fresnel), 0.0, 1.0);
}
"""
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var orig_mat: Material = mi.get_active_material(0)
			var smat := ShaderMaterial.new()
			smat.shader = sh
			if orig_mat is StandardMaterial3D and (orig_mat as StandardMaterial3D).albedo_texture != null:
				smat.set_shader_parameter("albedo_tex", (orig_mat as StandardMaterial3D).albedo_texture)
				smat.set_shader_parameter("has_tex", true)
			mi.material_override = smat
		for k in cur.get_children():
			stack.append(k)
	# Soft green ectoplasmic OmniLight3D carried by Slimer (auto-hides when slimer.visible = false)
	if n.get_node_or_null("EctoGlow") == null:
		var glow := OmniLight3D.new()
		glow.name = "EctoGlow"
		glow.light_color = Color(0.30, 1.0, 0.42)
		glow.light_energy = 1.45
		glow.omni_range = 4.2
		glow.omni_attenuation = 1.5
		glow.shadow_enabled = false
		glow.position = Vector3(0.0, 0.35, 0.0)
		n.add_child(glow)

func _ground(n: Node3D, lift := 0.0) -> void:
	n.position.y = -_merged_aabb(n).position.y + lift

# Flat billboards (Dunc's element PNGs) ground by their own quad AABB; a soft
# contact-shadow blob sits under each so nothing reads as floating.
func _ground_sprite(s: Sprite3D) -> void:
	s.position.y = -s.get_aabb().position.y

func _add_contact_shadow(pos: Vector3, w: float, d: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	m.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = load("res://assets/ballroom/contact-shadow.png")
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(pos.x, 0.004, pos.z)
	add_child(m)
	return m

func _fit_camera() -> void:
	var cam: Camera3D = $Camera3D
	cam.fov = FOV_DEG
	_solve_fit(cam, PITCH_DEG, HEIGHT_FRAC, FEET_FRAC)
	_place_supports(cam)
	var fff := _project_frac(cam, _aim_point(peter, false))
	var hff := _project_frac(cam, _aim_point(peter, true))
	print("[sedgewick3d] fit: slant=%.3f aim=%.2fdeg feet_frac=%.3f hfrac=%.3f" % [get_meta("cam_slant", 0.0), rad_to_deg(get_meta("cam_aim_deg", 0.0)), fff, fff - hff])

# Self-calibrating solve for any pitch/height/feet targets; the camera pull
# drives these per frame during the reveal.
func _solve_fit(cam: Camera3D, pitch_deg: float, height_frac: float, feet_frac: float, target: Node3D = null) -> void:
	var tgt: Node3D = target if target != null else framing_anchor
	var aabb := _merged_aabb(tgt)
	var h: float = maxf(aabb.size.y, 0.1)
	var p := deg_to_rad(pitch_deg)
	var T := tan(deg_to_rad(cam.fov) * 0.5)
	var s: float = h / (height_frac * 2.0 * T)
	var t: float = p - atan((feet_frac - 0.5) * 2.0 * T)
	for i in range(10):
		_apply_cam(cam, s, t, p)
		var ff := _project_frac(cam, _aim_point(tgt, false))
		var hf := _project_frac(cam, _aim_point(tgt, true))
		var e_f: float = ff - feet_frac
		var e_h: float = (ff - hf) - height_frac
		if absf(e_f) < 0.002 and absf(e_h) < 0.004:
			break
		s *= (ff - hf) / height_frac
		t += e_f * 2.0 * T * cos(p - t) * cos(p - t)
	_apply_cam(cam, s, t, p)
	set_meta("cam_slant", s)
	set_meta("cam_aim_deg", rad_to_deg(t))
	set_meta("cam_pitch", pitch_deg)

# Whole-box tactical fit (play slice): solve slant+aim at a fixed pitch so
# every corner of the box lands inside the frame with margins. Deterministic:
# fixed start, fixed growth rule, no easing - the play view must be identical
# every run (Steve's Dec 21 screenshots: the inherited intro fit left the
# board and cast out of frame and could even tip the aim up).
func _solve_fit_box(cam: Camera3D, pitch_deg: float, box: AABB, mx: float, my_top: float, my_bot: float) -> void:
	var p := deg_to_rad(pitch_deg)
	var T := tan(deg_to_rad(cam.fov) * 0.5)
	var aspect: float = cam.get_viewport().get_visible_rect().size.aspect()
	var corners: PackedVector3Array = []
	for cx in [box.position.x, box.end.x]:
		for cy in [box.position.y, box.end.y]:
			for cz in [box.position.z, box.end.z]:
				corners.append(Vector3(cx, cy, cz))
	var center: Vector3 = box.get_center()
	# Aim bias: point the solve deeper than the board's center so the board sits
	# lower in frame and the room behind it (far wall, windows) reads instead of
# foreground parquet. Steve Dec 21: floor tiles were covering most of the ballroom.
	center.z -= 1.8
	var s: float = 6.0
	var t: float = p
	for i in range(80):
		_apply_cam(cam, s, t, p)
		var d := center - cam.global_position
		if absf(d.z) > 0.001:
			t = atan(d.y / d.z)
		_apply_cam(cam, s, t, p)
		var worst := -1.0
		for c in corners:
			var dd := c - cam.global_position
			var depth := -(dd.y * sin(t) + dd.z * cos(t))
			if depth < 0.05:
				worst = 1.0
				continue
			var fy: float = 0.5 - 0.5 * (dd.y * cos(t) - dd.z * sin(t)) / depth / T
			var fx: float = 0.5 + 0.5 * (dd.x / depth) / (T * aspect)
			var e: float = maxf(absf(fx - 0.5) - (0.5 - mx), maxf(my_top - fy, fy - (1.0 - my_bot)))
			worst = maxf(worst, e)
		if worst <= 0.0:
			break
		s *= 1.0 + clampf(worst, 0.05, 0.5)
	_apply_cam(cam, s, t, p)
	set_meta("cam_slant", s)
	set_meta("cam_aim_deg", rad_to_deg(t))
	set_meta("cam_pitch", pitch_deg)

func _apply_cam(cam: Camera3D, s: float, t: float, p: float) -> void:
	cam.global_position = Vector3(0, s * sin(p), s * cos(p))
	cam.look_at(cam.global_position + Vector3(0, -sin(t), -cos(t)), Vector3.UP)

# Dunc's painting is the frame: a camera-facing screen at native aspect,
# sized to cover the whole frustum plus margin, parked just behind the cast.
# No wall band, no sections, no magenta anywhere near the final frame.
# Steve Dec 20 PM: the locked 35-degree framing still read as the cast
# towering over a dollhouse room. The painting now STARTS zoomed in at cast
# scale (the central wall: stage edge, windows, tables, the wall/floor line)
# and breathes out to the full room as the camera pulls back - the zoom-out
# IS the pull (painted content shrinks ~2.9x across it, the cast ~3.4x).
const LOCKED_U0 := 0.315
const LOCKED_U1 := 0.685
const LOCKED_V0 := 0.28
const LOCKED_V1 := 0.62

func _place_backdrop(cam: Camera3D) -> void:
	# The Atlas room is fixed geometry, so there is no per-frame backdrop
	# work; this keeps only the cast lean that used to ride along (the play
	# slice still calls it every frame, and the hold loop keeps its calls).
	_apply_cast_pitch(cam)

# The real ballroom (Steve's modeled environment, Dec 21): a true 3D room with
# modeled wall panels, columns, the stage with grand piano and drums, arched
# windows onto the night city, and a full parquet floor already at y=0.
# Replaces the Atlas depth-bake bridge entirely.
const ROOM_SCENE := "res://assets/ballroom_v2/ballroom_map.glb"
const TABLE_SET_SCENE := "res://assets/ballroom_v2/banquet_table_set.glb"
# The model ships rough placeholder materials (the team's texture pass is in
# flight), so the dance floor keeps Dunc's parquet tile, world-triplanar and
# tinted the way the slice already read, until that pass lands.
const CARPET_TILE_TEX := "res://assets/ballroom/ballroom-parquet-floor-tile-1024.png"
const CARPET_UV_SCALE := 0.75   # parquet repeats per unit; the plank-size knob
const FLOOR_OVERRIDE := false   # Dunc's tile stopgap; off while the model ships textured
const SCONCE_ENERGY := 2.4      # amber sconce pool strength for the moody pass

# Lighting presets (Steve's Dec 21 ask: more drama, plus knobs he can play
# with himself). L in the play slice cycles; the dict below is the tuning
# surface — edit a row, F5, see it. "moody" is the boot default.
const LIGHT_PRESET_ORDER := ["moody", "noir", "ember", "worklight"]
const LIGHT_PRESETS := {
	"moody": {
		"ambient_color": Color(0.11, 0.14, 0.22), "ambient_energy": 0.12,
		"key_energy": 0.72, "key_color": Color(1.0, 0.78, 0.52),
		"fill_energy": 0.22, "fill_color": Color(0.48, 0.66, 1.0),
		"sconce_energy": 2.8, "pool_energy": 1.6,
		"stage_energy": 5.5, "moon_energy": 3.2, "candle_energy": 1.4, "rim_energy": 1.4,
		"fog_density": 0.012, "fog_color": Color(0.045, 0.055, 0.085),
		"vfog_enabled": true, "vfog_density": 0.018, "vfog_albedo": Color(0.32, 0.36, 0.48),
		"glow_intensity": 0.55, "exposure": 1.05,
	},
	"noir": {
		"ambient_color": Color(0.05, 0.07, 0.14), "ambient_energy": 0.05,
		"key_energy": 0.45, "key_color": Color(0.75, 0.86, 1.0),
		"fill_energy": 0.16, "fill_color": Color(0.38, 0.58, 1.0),
		"sconce_energy": 1.1, "pool_energy": 0.9,
		"stage_energy": 3.0, "moon_energy": 5.2, "candle_energy": 0.8, "rim_energy": 2.2,
		"fog_density": 0.022, "fog_color": Color(0.02, 0.03, 0.06),
		"vfog_enabled": true, "vfog_density": 0.030, "vfog_albedo": Color(0.22, 0.30, 0.52),
		"glow_intensity": 0.68, "exposure": 1.0,
	},
	"ember": {
		"ambient_color": Color(0.18, 0.11, 0.08), "ambient_energy": 0.18,
		"key_energy": 0.95, "key_color": Color(1.0, 0.70, 0.38),
		"fill_energy": 0.14, "fill_color": Color(0.62, 0.56, 0.78),
		"sconce_energy": 3.8, "pool_energy": 2.0,
		"stage_energy": 6.8, "moon_energy": 1.4, "candle_energy": 2.2, "rim_energy": 1.2,
		"fog_density": 0.010, "fog_color": Color(0.07, 0.04, 0.025),
		"vfog_enabled": true, "vfog_density": 0.014, "vfog_albedo": Color(0.45, 0.32, 0.22),
		"glow_intensity": 0.62, "exposure": 1.08,
	},
	"worklight": {
		"ambient_color": Color(0.85, 0.85, 0.85), "ambient_energy": 0.85,
		"key_energy": 1.2, "key_color": Color(1, 1, 1),
		"fill_energy": 0.6, "fill_color": Color(0.9, 0.92, 1.0),
		"sconce_energy": 1.8, "pool_energy": 2.2,
		"stage_energy": 3.0, "moon_energy": 0.0, "candle_energy": 0.6, "rim_energy": 0.4,
		"fog_density": 0.0, "fog_color": Color(0.055, 0.042, 0.04),
		"vfog_enabled": false, "vfog_density": 0.0, "vfog_albedo": Color(0.4, 0.4, 0.4),
		"glow_intensity": 0.15, "exposure": 1.0,
	},
}
var light_preset_idx := 0
var sconce_lights: Array = []
var stage_spots: Array = []
var moon_spots: Array = []
var candle_lights: Array = []
var rim_light: SpotLight3D
var pool_light: OmniLight3D
var sconce_energy_now := SCONCE_ENERGY

func apply_lighting_preset(pname: String = "") -> String:
	# "" cycles to the next preset; a name applies that one. Returns the name.
	if pname != "":
		var fi := LIGHT_PRESET_ORDER.find(pname)
		if fi >= 0:
			light_preset_idx = fi
	else:
		light_preset_idx = (light_preset_idx + 1) % LIGHT_PRESET_ORDER.size()
	var nm: String = LIGHT_PRESET_ORDER[light_preset_idx]
	var pr: Dictionary = LIGHT_PRESETS[nm]
	var env: Environment = ($WorldEnv.environment as Environment)
	env.ambient_light_color = pr.ambient_color
	env.ambient_light_energy = pr.ambient_energy
	env.fog_density = pr.fog_density
	env.fog_light_color = pr.fog_color
	env.volumetric_fog_enabled = pr.vfog_enabled
	env.volumetric_fog_density = pr.vfog_density
	env.volumetric_fog_albedo = pr.vfog_albedo
	env.glow_intensity = pr.glow_intensity
	env.tonemap_exposure = pr.exposure
	var keyl: DirectionalLight3D = $KeyLight
	keyl.light_energy = pr.key_energy
	keyl.light_color = pr.key_color
	var fill: DirectionalLight3D = $FillLight
	fill.light_energy = pr.fill_energy
	fill.light_color = pr.fill_color
	for omni in sconce_lights:
		(omni as OmniLight3D).light_energy = pr.sconce_energy
	for sp in stage_spots:
		(sp as SpotLight3D).light_energy = pr.stage_energy
	for ms in moon_spots:
		(ms as SpotLight3D).light_energy = pr.moon_energy
	for cl in candle_lights:
		(cl as OmniLight3D).light_energy = pr.candle_energy
	if rim_light and is_instance_valid(rim_light):
		rim_light.light_energy = pr.rim_energy
	if pool_light and is_instance_valid(pool_light):
		pool_light.light_energy = pr.pool_energy
	sconce_energy_now = pr.sconce_energy
	return nm
const CARPET_TINT := Color(1.44, 1.6, 1.95)

# Forward+ art-directed ballroom lighting: deep cool ambient, warm practical
# sconce & candelabra pools, theatrical stage spots with soft shadows, cool
# moonlight shafts raking through the arched windows, and a subtle rim on the
# tactical cast so they pop cleanly off the dark herringbone parquet.
var flicker_light: OmniLight3D
var flicker_t := 0.0

func _process(dt: float) -> void:
	if flicker_light and is_instance_valid(flicker_light):
		flicker_t += dt
		var w := 0.5 + 0.5 * sin(flicker_t * 1.7) * sin(flicker_t * 0.53 + 1.3)
		flicker_light.light_energy = sconce_energy_now * (0.86 + 0.14 * w)

func _add_aimed_spot(nm: String, pos: Vector3, target: Vector3, col: Color, energy: float, rng_m: float, angle_deg: float, cast_shadows: bool) -> SpotLight3D:
	var sp := SpotLight3D.new()
	sp.name = nm
	sp.light_color = col
	sp.light_energy = energy
	sp.spot_range = rng_m
	sp.spot_angle = angle_deg
	sp.spot_angle_attenuation = 1.6
	sp.spot_attenuation = 1.3
	sp.shadow_enabled = cast_shadows
	if cast_shadows:
		sp.shadow_blur = 2.0
		sp.shadow_bias = 0.04
	add_child(sp)
	sp.global_position = pos
	sp.look_at(target, Vector3.UP)
	return sp

func _light_the_room(room: Node3D) -> void:
	var sconces: Array = []
	_collect_sconces(room, sconces)
	for i in range(sconces.size()):
		var omni := OmniLight3D.new()
		omni.name = "SconceLight%d" % (i + 1)
		omni.light_color = Color(1.0, 0.60, 0.30)
		omni.light_energy = SCONCE_ENERGY
		omni.omni_range = 6.5
		omni.omni_attenuation = 1.6
		omni.shadow_enabled = false
		omni.position = (sconces[i] as Node3D).global_position + Vector3(0.0, 0.25, 0.0)
		add_child(omni)
		sconce_lights.append(omni)
		if String((sconces[i] as Node3D).name) == "WallSconce.011":
			flicker_light = omni   # the west-wall mid sconce breathes, deniable
	# Theatrical warm stage spotlights (proscenium, grand piano, drum kit, crimson drapes)
	stage_spots.append(_add_aimed_spot("StageSpot1", Vector3(-3.8, 5.2, -3.2), Vector3(-7.4, 0.9, -4.6), Color(1.0, 0.78, 0.46), 5.5, 13.0, 38.0, true))
	stage_spots.append(_add_aimed_spot("StageSpot2", Vector3(-4.0, 4.8, -6.2), Vector3(-7.3, 1.0, -2.6), Color(1.0, 0.64, 0.38), 3.8, 12.0, 34.0, true))
	# Cool moonlight shafts raking in through the arched back windows onto the dance floor
	moon_spots.append(_add_aimed_spot("MoonSpot1", Vector3(-2.8, 4.9, -8.1), Vector3(-1.2, 0.0, 0.8), Color(0.46, 0.68, 1.0), 3.2, 16.0, 42.0, true))
	moon_spots.append(_add_aimed_spot("MoonSpot2", Vector3(1.2, 4.9, -8.1), Vector3(2.4, 0.0, 1.2), Color(0.46, 0.68, 1.0), 3.2, 16.0, 42.0, true))
	# Intimate warm candelabra pools over each banquet table (shadowless for crisp performance)
	var table_spots: Array = [
		Vector3(-3.0, 1.48, -7.3), Vector3(1.0, 1.48, -7.3), Vector3(5.0, 1.48, -7.3),
		Vector3(6.9, 1.48, -4.8), Vector3(6.9, 1.48, -1.2), Vector3(6.9, 1.48, 2.4),
		Vector3(-6.9, 1.48, 2.0), Vector3(-6.9, 1.48, 5.2),
	]
	for ti in range(table_spots.size()):
		var cl := OmniLight3D.new()
		cl.name = "CandleLight%d" % (ti + 1)
		cl.light_color = Color(1.0, 0.64, 0.28)
		cl.light_energy = 1.4
		cl.omni_range = 2.8
		cl.omni_attenuation = 2.0
		cl.shadow_enabled = false
		cl.position = table_spots[ti]
		add_child(cl)
		candle_lights.append(cl)
	# Focused overhead chandelier pool over the tactical dance floor
	var pool := OmniLight3D.new()
	pool.name = "BoardPool"
	pool.light_color = Color(1.0, 0.86, 0.68)
	pool.light_energy = 1.6
	pool.omni_range = 9.0
	pool.omni_attenuation = 1.8
	pool.shadow_enabled = false
	pool.position = Vector3(0.0, 5.2, -0.4)
	add_child(pool)
	pool_light = pool
	# Subtle cool-silver rim light behind the board so Ghostbusters & Slimer separate cleanly
	rim_light = _add_aimed_spot("CastRimLight", Vector3(0.0, 3.6, -5.8), Vector3(0.0, 0.9, 0.6), Color(0.70, 0.82, 1.0), 1.4, 14.0, 52.0, false)

func _collect_sconces(node: Node, out: Array) -> void:
	# Only the eight outer sconce nodes carry a translation; the model nests
	# a plate-holder node (also named WallSconce*) inside each one at local
	# origin, so accepting any name match lights the same wall twice.
	if node is Node3D and String((node as Node3D).name).begins_with("WallSconce"):
		var par: Node = node.get_parent()
		if par == null or not String(par.name).begins_with("WallSconce"):
			out.append(node)
	for c in node.get_children():
		_collect_sconces(c, out)

func _build_room() -> void:
	$Backdrop.queue_free()
	$Floor.queue_free()
	var room: Node3D = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.name = "AtlasRoom"   # the gate keys on this node name
	add_child(room)
	# Dunc's tile stopgap is LIFTED (Dec 21): the team's texture pass landed
	# (4d496cf) and the model's own Parquet_Honey_Oak now ships textured, so
	# the override would sit on top of the real floor. Flip the flag to true
	# to fall back to the tile if a re-export drops the texture again.
	if FLOOR_OVERRIDE:
		_apply_parquet(room)
	_place_tables()
	_light_the_room(room)

func _apply_parquet(room: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(CARPET_TILE_TEX)
	mat.albedo_color = CARPET_TINT
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * CARPET_UV_SCALE
	mat.roughness = 0.9
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	for node in room.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		for s in range(mi.mesh.get_surface_count()):
			var sm := mi.mesh.surface_get_material(s)
			if sm and sm.resource_name == "Parquet_Honey_Oak":
				mi.set_surface_override_material(s, mat)

# Tables ring the dance floor, per the model's measured layout: along the back
# windows wall, down the east wall, and along the west wall south of the stage
# (the stage block runs x -9.0..-4.7, z -8.0..-0.55).
func _place_tables() -> void:
	var set_scene: PackedScene = load(TABLE_SET_SCENE)
	var spots: Array = [
		[Vector3(-3.0, 0, -7.3), 0.0],
		[Vector3(1.0, 0, -7.3), PI],
		[Vector3(5.0, 0, -7.3), 0.0],
		[Vector3(6.9, 0, -4.8), PI * 0.5],
		[Vector3(6.9, 0, -1.2), -PI * 0.5],
		[Vector3(6.9, 0, 2.4), PI * 0.5],
		[Vector3(-6.9, 0, 2.0), -PI * 0.5],
		[Vector3(-6.9, 0, 5.2), PI * 0.5],
	]
	for i in range(spots.size()):
		var t: Node3D = set_scene.instantiate()
		t.name = "BanquetTable%d" % (i + 1)
		t.position = spots[i][0]
		t.rotation.y = spots[i][1]
		add_child(t)

# Lean override: <0 rides CHAR_PITCH_FACTOR (the locked card lean); the play
# slice sets 0.0 so the 3D cast stands upright on the floor, XCOM-style
# (Steve, Dec 21: "the angle of the GBs are now off in the 3D space").
var lean_override := -1.0

func _apply_cast_pitch(cam: Camera3D) -> void:
	for node: Node3D in _cast_nodes():

		var mid: Vector3 = _merged_aabb(node).get_center()
		var to_mid: Vector3 = mid - cam.global_position
		var dep: float = rad_to_deg(atan2(-to_mid.y, Vector2(to_mid.x, to_mid.z).length()))
		var yaw: float = node.rotation.y
		var target: float = SLIMER_HOVER if node == slimer else 0.0
		var factor := lean_override if lean_override >= 0.0 else CHAR_PITCH_FACTOR
		node.rotation = Vector3(-deg_to_rad(dep * factor), yaw, 0.0)
		# relative re-seat: the lean swings the rig's lowest point, so land it
		# back on the target from the measured world AABB (never _ground, which
		# assumes a fresh spawn at y=0 and drifts when re-applied)
		node.position.y += target - _merged_aabb(node).position.y

# The lean pass covers the play slice's extra busters too, so Ray, Egon and
# Winston lean with Peter and Slimer instead of popping out of the cast.
func _cast_nodes() -> Array:
	var out: Array = [peter, slimer]
	var play: Node = get_node_or_null("Play")
	if play and play.has_method("cast_nodes"):
		for n: Node3D in play.call("cast_nodes"):
			if not out.has(n):
				out.append(n)
	return out

# Park Slimer and the trap inside the fitted frustum; placement survives any
# rig scale because the frame half-width is computed at each support's depth.
func _place_supports(cam: Camera3D) -> void:
	# The play slice owns Slimer and the trap tiles once it begins; scene
	# placement would fight the grid positions, so it stands down.
	if get_meta("play_owned", false):
		return
	var half_v := tan(deg_to_rad(cam.fov) * 0.5)
	var aspect := 1600.0 / 900.0
	var depth_at := func(z: float) -> float:
		var local: Vector3 = cam.global_transform.affine_inverse() * Vector3(0, 0, z)
		return -local.z
	var sz := -0.35
	var sw: float = _merged_aabb(slimer).size.x * 0.5
	var sx := 0.0
	for f in [0.58, 0.45, 0.3, 0.15, 0.0]:
		sx = clampf(f * (depth_at.call(sz) * half_v * aspect - sw), 0.0, 99.0)
		slimer.position = Vector3(sx, slimer.position.y, sz)
		_ground(slimer, SLIMER_HOVER)
		if _aabb_inside(cam, _merged_aabb(slimer)):
			break
	for step in range(3):
		if _aabb_inside(cam, _merged_aabb(slimer)):
			break
		sz -= 0.35
		sx = clampf(0.3 * (depth_at.call(sz) * half_v * aspect - sw), 0.0, 99.0)
		slimer.position = Vector3(sx, slimer.position.y, sz)
		_ground(slimer, SLIMER_HOVER)
	slimer_shadow.position = Vector3(slimer.position.x, 0.004, slimer.position.z + 0.16)
	var tz := 0.30
	var d2: float = depth_at.call(tz)
	var hw2: float = d2 * half_v * aspect
	var tx: float = -clampf(0.5 * (hw2 - 0.26), 0.0, hw2)
	get_node("Trap").position = Vector3(tx, 0.06, tz)

func _play_looped(ap: AnimationPlayer) -> void:
	if ap == null:
		return
	var names := ap.get_animation_list()
	if names.is_empty():
		return
	var pick: String = "Idle" if names.has("Idle") else names[0]
	ap.get_animation(pick).loop_mode = Animation.LOOP_LINEAR
	ap.play(pick)

func _aim_point(n: Node3D, head: bool) -> Vector3:
	var aabb := _merged_aabb(n)
	var out: Vector3 = aabb.get_center()
	out.y = aabb.end.y if head else aabb.position.y
	return out

func _project_frac(cam: Camera3D, wp: Vector3) -> float:
	var local: Vector3 = cam.global_transform.affine_inverse() * wp
	var depth: float = -local.z
	if depth <= 0.001:
		return -1.0
	var y_ndc: float = (local.y / depth) / tan(deg_to_rad(cam.fov) * 0.5)
	return 0.5 - 0.5 * y_ndc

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

func _merged_aabb(n: Node) -> AABB:
	# The v2 cast rigs (Dunc's Dec 22 delivery) bind their skinned meshes in the
	# skeleton's own unit space while the node chain carries a corrective scale
	# (~0.0059), so MeshInstance.get_aabb() * global_transform under-measures a
	# rigged character by ~100x. Measure the skeleton's bone rests instead; a
	# mesh's static bounds are only trusted when it has no skeleton above it
	# (props like the trap placeholder).
	var out := AABB()
	var first := true
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur != n and cur is Node3D and (cur as Node3D).top_level:
			continue
		if cur is Skeleton3D:
			var sk := cur as Skeleton3D
			for bi in range(sk.get_bone_count()):
				var bp: Vector3 = (sk.global_transform * sk.get_bone_global_rest(bi)).origin
				var pad := AABB(bp - Vector3(0.14, 0.14, 0.14), Vector3(0.28, 0.28, 0.28))
				out = pad if first else out.merge(pad)
				first = false
			continue
		if cur is MeshInstance3D:
			var skinned := false
			var up: Node = cur.get_parent()
			while up != null:
				if up is Skeleton3D or (up is MeshInstance3D and (up as MeshInstance3D).skin != null):
					skinned = true
					break
				up = up.get_parent()
			if not skinned:
				var mi := cur as MeshInstance3D
				var box: AABB = mi.global_transform * mi.get_aabb()
				out = box if first else out.merge(box)
				first = false
		for c in cur.get_children():
			stack.append(c)
	return out

func _find_anim(n: Node) -> AnimationPlayer:
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur != n and cur is Node3D and (cur as Node3D).top_level:
			continue
		if cur is AnimationPlayer:
			return cur
		for c in cur.get_children():
			stack.append(c)
	return null
