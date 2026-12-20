extends Node3D
# Sedgewick 3D transition test: the locked 35-degree camera rig with the
# painterly ballroom backdrop behind a 3D parquet floor and the 3D cast on it.
# The camera rig is the shared twin of camtest.gd (same self-calibrating fit).
# 2D slice constants: canvas 512x640, character baseline y=494 (0.772 from top).

const PITCH_DEG := 35.0      # Court-locked camera elevation
const FOV_DEG := 40.0
const FEET_FRAC := 494.0 / 640.0
const HEIGHT_FRAC := 0.42   # Steve Dec 20: pull the wide shot back; characters smaller in frame
const SLIMER_SCALE := 0.8    # Steve: Slimer reads a touch big; tune here
const SLIMER_HOVER := 0.18   # Steve: Slimer hovers a little off the parquet
const PULL_PITCH_DEG := 55.0   # reveal target: XCOM-style back-iso (Steve's Dec 20 ref shot)
const PULL_HEIGHT_FRAC := 0.10  # busters ~10% of frame, per the ref
const PULL_FEET_FRAC := 0.64   # seats the composition low so the wall props stay framed
const PULL_HOLD_FRAMES := 25   # hold the locked shot ~0.4s before pulling
const PULL_FRAMES := 270       # ~4.5s ease at 60fps
var _backdrop_prints := true
const BACKDROP_Z := 3.0      # painted wall stands this far behind Peter
# 3D slice runs 16:9 landscape (Steve's call, Dec 20): the portrait canvas was
# inherited from the 2D slice and never fit a real screen. The vertical
# composition: feet 0.772 carries over; on-screen height re-aimed ~0.42 (wide shot) per Steve.
const ASPECT := 1600.0 / 900.0
# Steve's Dec 20 ~1:35 AM ruling: Dunc's painting IS the environment - the
# band round had reduced the ballroom to a floor tile and a wall strip. The
# painting is back as the room: uv-cropped to trim its vignette borders so
# the painted herringbone runs into the 3D parquet at the seam, window
# sections flank it at native aspect, and the near wall band fades out over
# the pull so the reveal opens into the full ballroom.
const WALL_BAND_H_OVER_W := 768.0 / 1792.0
const BACKDROP_TEX := "res://assets/ballroom/ballroom-backdrop-v1.jpg"
const PAINTING_CROP_U0 := 0.05   # painted vignette trim: left 5%
const PAINTING_CROP_U1 := 0.95   # right 5%
const PAINTING_CROP_V1 := 0.92   # bottom 8% dark border
const PAINTING_W_OVER_H := (1936.0 * (PAINTING_CROP_U1 - PAINTING_CROP_U0)) / (1200.0 * PAINTING_CROP_V1)
const SECTION_W_OVER_H := 978.0 / 1193.0
const BAND_FADE_START := 43.0    # wall band alpha 1 at or below this pull pitch
const BAND_FADE_END := 50.0      # ...and 0 at or above this one

var peter: Node3D
var slimer: Node3D
var slimer_shadow: MeshInstance3D

func _ready() -> void:
	_spawn_cast()
	# Dunc's painting carries the furniture now, so the 3D prop sprites that
	# doubled it are retired; the scene file keeps them for a one-line restore.
	for prop_name in ["PropBanquetL", "PropBanquetR", "PropPalm"]:
		get_node(prop_name).visible = false
	# The near wall band moves onto its own node with an alpha channel so the
	# pull can dissolve it and open the room into the painting.
	var band := MeshInstance3D.new()
	band.name = "WallBand"
	band.mesh = QuadMesh.new()
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_texture = load("res://assets/ballroom/ballroom-wall-band.png")
	band.material_override = bmat
	add_child(band)
	# Window sections flank the painting at native aspect; placed per frame.
	for i in range(8):
		var sec := MeshInstance3D.new()
		sec.name = "WallSection%d" % i
		sec.mesh = QuadMesh.new()
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.albedo_texture = load("res://assets/ballroom/wall-window-section.png")
		sec.material_override = smat
		add_child(sec)
	# The backdrop quad carries Dunc's full-room painting again, uv-cropped
	# so the painted herringbone runs into the 3D parquet at the seam.
	var paint: MeshInstance3D = $Backdrop
	var pmat: StandardMaterial3D = paint.get_surface_override_material(0)
	pmat.albedo_texture = load(BACKDROP_TEX)
	pmat.uv1_scale = Vector3(PAINTING_CROP_U1 - PAINTING_CROP_U0, PAINTING_CROP_V1, 1.0)
	pmat.uv1_offset = Vector3(PAINTING_CROP_U0, 0.0, 0.0)
	var key: DirectionalLight3D = $KeyLight
	key.rotation_degrees = Vector3(-55, -25, 0)
	var fill: DirectionalLight3D = $FillLight
	fill.rotation_degrees = Vector3(-45, 150, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	_fit_camera()
	_place_backdrop($Camera3D)
	_play_looped(_find_anim(peter))
	var ap2: AnimationPlayer = _find_anim(slimer)
	if ap2:
		ap2.speed_scale = 0.5 # Slimer's walk reads as a hover bob; slow it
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

	# Camera pull reveal (Steve approved Dec 20): hold the locked tight shot,
	# then ease pitch up and back toward the iso framing as the transition
	# hands off to the map. Auto-runs; the PULL_* consts are the targets.
	var cam: Camera3D = $Camera3D
	_backdrop_prints = false
	for i in range(PULL_HOLD_FRAMES):
		await get_tree().process_frame
	for i in range(PULL_FRAMES):
		await get_tree().process_frame
		var u: float = float(i) / float(PULL_FRAMES - 1)
		var e: float = u * u * (3.0 - 2.0 * u)
		_solve_fit(cam, lerpf(PITCH_DEG, PULL_PITCH_DEG, e), lerpf(HEIGHT_FRAC, PULL_HEIGHT_FRAC, e), lerpf(FEET_FRAC, PULL_FEET_FRAC, e))
		_place_backdrop(cam)
		_place_supports(cam)
	_solve_fit(cam, PULL_PITCH_DEG, PULL_HEIGHT_FRAC, PULL_FEET_FRAC)
	_place_backdrop(cam)
	_place_supports(cam)
	print("[sedgewick3d] pull done: pitch=%.0f hfrac=%.2f feet=%.2f" % [PULL_PITCH_DEG, PULL_HEIGHT_FRAC, PULL_FEET_FRAC])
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
	_ground(peter)
	slimer = (load("res://models/slimer.glb") as PackedScene).instantiate()
	slimer.scale = Vector3.ONE * SLIMER_SCALE
	slimer.position = Vector3(0.8, 0, -1.3)
	add_child(slimer)
	_ground(slimer, SLIMER_HOVER)
	slimer_shadow = _add_contact_shadow(slimer.position + Vector3(0, 0, 0.16), 1.25, 0.9)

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
func _solve_fit(cam: Camera3D, pitch_deg: float, height_frac: float, feet_frac: float) -> void:
	var aabb := _merged_aabb(peter)
	var h: float = maxf(aabb.size.y, 0.1)
	var p := deg_to_rad(pitch_deg)
	var T := tan(deg_to_rad(cam.fov) * 0.5)
	var s: float = h / (height_frac * 2.0 * T)
	var t: float = p - atan((feet_frac - 0.5) * 2.0 * T)
	for i in range(10):
		_apply_cam(cam, s, t, p)
		var ff := _project_frac(cam, _aim_point(peter, false))
		var hf := _project_frac(cam, _aim_point(peter, true))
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

func _apply_cam(cam: Camera3D, s: float, t: float, p: float) -> void:
	cam.global_position = Vector3(0, s * sin(p), s * cos(p))
	cam.look_at(cam.global_position + Vector3(0, -sin(t), -cos(t)), Vector3.UP)

# Dunc's painting is the room: the full-ballroom plate sized and placed from
# the fitted camera at native aspect, uv-cropped so the painted floor runs
# into the 3D parquet at the seam; window sections flank it; the near wall
# band fades out as the pull opens the framing (Steve, Dec 20).
func _place_backdrop(cam: Camera3D) -> void:
	var half_v := tan(deg_to_rad(cam.fov) * 0.5)
	var cp: Vector3 = cam.global_position
	var basis: Basis = cam.global_transform.basis
	var top_dir: Vector3 = basis * Vector3(0, half_v, -1.0)
	var side_dir: Vector3 = basis * Vector3(half_v * (1600.0 / 900.0), 0, -1.0)
	var tz := -BACKDROP_Z
	if top_dir.z >= -1e-4 or side_dir.z >= -1e-4:
		return
	var t1 := (tz - cp.z) / top_dir.z
	var t2 := (tz - cp.z) / side_dir.z
	var y_top: float = maxf(cp.y + top_dir.y * t1, 0.05)
	var half_w: float = absf(side_dir.x * t2)
	var h: float = y_top + 0.2
	var w: float = half_w * 2.0 * 1.05
	var pitch: float = get_meta("cam_pitch", PITCH_DEG)
	var alpha: float = clampf((BAND_FADE_END - pitch) / (BAND_FADE_END - BAND_FADE_START), 0.0, 1.0)
	# center painting at native aspect, bottom edge on the parquet seam
	var paint: MeshInstance3D = $Backdrop
	var pmesh := paint.mesh as QuadMesh
	var pw: float = minf(h * PAINTING_W_OVER_H, w)
	pmesh.size = Vector2(pw, h)
	paint.position = Vector3(0.0, h * 0.5, tz)
	# window sections flank the painting, bottoms on the parquet seam
	var sec_w: float = h * SECTION_W_OVER_H
	var n: int = ceili((w * 0.5 - pw * 0.5) / sec_w)
	for i in range(8):
		var sec: MeshInstance3D = get_node("WallSection%d" % i)
		var k: int = i % 4
		var side: float = -1.0 if i < 4 else 1.0
		sec.visible = alpha < 0.999 and k < n
		if sec.visible:
			var smesh := sec.mesh as QuadMesh
			smesh.size = Vector2(sec_w, h)
			sec.position = Vector3(side * (pw * 0.5 + sec_w * (float(k) + 0.5)), h * 0.5, tz + 0.02)
	# near wall band: full at the locked shot, dissolved by mid-pull
	var band: MeshInstance3D = $WallBand
	var bmat: StandardMaterial3D = band.material_override
	bmat.albedo_color.a = alpha
	band.visible = alpha > 0.01
	if band.visible:
		var bmesh := band.mesh as QuadMesh
		var bh: float = maxf(h, w * WALL_BAND_H_OVER_W) # keep the band at its painted aspect
		bmesh.size = Vector2(w, bh)
		band.position = Vector3(0.0, bh * 0.5, tz + 0.04)
		bmat.uv1_scale = Vector3(clampf(roundf(w / 5.4), 1.0, 6.0), 1.0, 1.0) # band repeats: real-world panel width at any pull depth
		bmat.uv1_offset = Vector3(0, 0, 0)
	if _backdrop_prints:
		print("[sedgewick3d] backdrop: painting %.2f x %.2f, %d sections/side, band alpha %.2f" % [pw, h, n, alpha])

# Park Slimer and the trap inside the fitted frustum; placement survives any
# rig scale because the frame half-width is computed at each support's depth.
func _place_supports(cam: Camera3D) -> void:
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
