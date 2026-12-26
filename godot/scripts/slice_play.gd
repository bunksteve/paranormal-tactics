extends Node3D
# =====================================================================
# PLAYABLE PHASE 1 — the full loop on the approved 3D ballroom.
# Hunt -> Reveal -> Wrangle -> Trap -> Invoice, per spec/phase1_rules.json
# (v1.0-locked-2026-12-19: "HTML builds are behavior reference; this file
# wins conflicts"). The web slice (phase1.js over sedgewick.html) is the
# behavioral source; log lines, numbers and tells port from it. Combat
# rides the approved hero-screen rig on one fixed tactical camera framing
# the whole 12x10 board (Steve's XCOM-2 ref, Dec 20). The pony gag is
# deferred: no pony asset in the scene yet, so his invoice row reads $0.
# =====================================================================

const W := 12
const H := 10
const TILE_W := 0.9
const TILE_D := 0.48
const Z_BACK := -2.6        # row 0 lands just in front of Dunc's screen
const BOARD_Z := -0.45      # camera fit anchor sits mid-board

const DIR4 := [[1,0],[-1,0],[0,1],[0,-1]]
const DIR8 := [[1,0],[-1,0],[0,1],[0,-1],[1,1],[-1,-1],[1,-1],[-1,1]]
const HIDE_CANDIDATES := [[1,2],[1,5],[2,7],[9,2],[10,5],[9,7]]
const RESIDUAL_MAIN := [6,1]   # the buffet: the client says it moved. Evidence, not a lie.
const STREAM_RANGE := 7       # Steve Dec 20 playtest: range 5 felt rough
const PLAY_MIN_X := 1         # the ghost never leaves the painted parquet
const PLAY_MAX_X := 10
const PLAY_MIN_Y := 1
const PLAY_MAX_Y := 8

const FURN_ITEMS := [
	{"t":"table","label":"round table","price":250,"tiles":[[1,2]]},
	{"t":"table","label":"round table","price":250,"tiles":[[1,5]]},
	{"t":"table","label":"round table","price":250,"tiles":[[2,7]]},
	{"t":"table","label":"round table","price":250,"tiles":[[9,2]]},
	{"t":"table","label":"round table","price":250,"tiles":[[10,5]]},
	{"t":"table","label":"round table","price":250,"tiles":[[9,7]]},
	{"t":"buffet","label":"buffet table","price":400,"tiles":[[6,1],[7,1],[8,1]]},
	{"t":"plant","label":"potted palm","price":150,"tiles":[[1,3]]},
	{"t":"plant","label":"potted palm","price":150,"tiles":[[10,3]]},
	{"t":"plant","label":"potted palm","price":150,"tiles":[[2,8]]},
	{"t":"plant","label":"potted palm","price":150,"tiles":[[9,8]]},
]

const SQUAD := [
	{"name":"Peter","role":"Face","x":4,"y":9,"model":"res://models/peter.glb"},
	{"name":"Ray","role":"Wrangler","x":5,"y":9,"model":"res://models/ray.glb"},
	{"name":"Egon","role":"Scientist","x":6,"y":9,"model":"res://models/egon.glb"},
	{"name":"Winston","role":"Trapper","x":7,"y":9,"model":"res://models/winston.glb"},
]
const TRAP_STOCK := {"Peter":1, "Ray":1, "Egon":1, "Winston":2}

const FEE := 5000
const OVERHEAD := 1500
const TAUNT_BONUS := 250
const CLEAN_BONUS := 500

const CLOCK_SCAN := 6
const CLOCK_INSPECT := 12
const CLOCK_OBSERVE := 3
const CLOCK_RELOCATE := 8
const STAGE_UNEASE := 40
const STAGE_ACTIVITY := 70
const STAGE_MANIFEST := 90
const FLARE_AT := 80

const COL_SCAN := Color("#5aa7e8")
const COL_RESID := Color("#8a6adf")
const COL_GOLD := Color("#e8b23a")
const COL_GOOD := Color("#5adc5a")
const COL_BAD := Color("#e05a4a")
const COMM_FALLBACK := Color("#8a8a7a")
# Dunc's Dec 20 comm art: painterly buster portraits + HUD icon set
const COMM_PORTRAITS := {"peter": "res://assets/comm/portrait_peter.png", "ray": "res://assets/comm/portrait_ray.png", "egon": "res://assets/comm/portrait_egon.png", "winston": "res://assets/comm/portrait_winston.png", "janine": "res://assets/comm/portrait_janine.png"}
const MODE_ICONS := {"move": "res://assets/comm/comm_move.png", "scan": "res://assets/comm/comm_scan.png", "inspect": "res://assets/comm/comm_inspect.png", "observe": "res://assets/comm/comm_observe.png", "stream": "res://assets/comm/comm_stream.png", "trap": "res://assets/comm/comm_trap.png"}
const COMM_COLORS := {
	"Peter": Color("#d95a4a"), "Ray": Color("#e0a23a"), "Egon": Color("#5a8de0"),
	"Winston": Color("#3ab8a8"), "Janine": Color("#d95aa8"), "Slimer": Color("#7ad95a"),
}
const COL_PLAIN := Color("#c9bfa5")

var rng := RandomNumberGenerator.new()
var root: Node3D
var cam: Camera3D
var playing := false
var busy := false
var peek_on := false
var gen := 0
var G := {}
var cam_fit_tf := Transform3D()
# Camera dressing (Steve, Dec 21): the set is a real 3D room now, so the
# tactical camera can move inside it - scroll wheel zooms, Q/W orbits, both
# clamped to the set's limits (never outside the room footprint while below
# the wall tops, never so far the board stops reading).
var cam_pivot := Vector3.ZERO      # the fit's aim center; the orbit/zoom pivot
var cam_dressed := false           # begin_play armed the fit transform
# Start wide (Steve, Dec 22 screenshot): at the 1.0 tactical fit the squad on
# row 9 stood behind the bottom action cards. 1.40 pulls back far enough that
# all four busters stand clear above the hint bar / action cards, with the
# stage, dance floor and banquet tables all in frame. Scroll still zooms.
const START_ZOOM := 1.40
var zoom_factor := START_ZOOM
var orbit_yaw := 0.0               # radians around the pivot
const ZOOM_MIN := 0.45
const ZOOM_MAX := 1.6
const ORBIT_SPEED := 1.6           # rad/s while held (~90 deg/s)
var shake_n := 0
var shake_amp := 0.0

var proxy: MeshInstance3D
var ring: MeshInstance3D
var beam_a: MeshInstance3D
var beam_b: MeshInstance3D
# Paranormal VFX: per-buster proton stream rigs keyed by buster index
var vfx_beams: Dictionary = {}
var vfx_time := 0.0
var spawned: Array = []
var overlay_pool: Array = []
var path_pool: Array = []
var hover_quad: MeshInstance3D
var _last_hover_tile := Vector2i(-99, -99)
var decal_pool: Array = []
var inspect_near_last: Dictionary = {}
var decal_used := 0
var trap_visuals: Array = []
# Paranormal audio (Steve's GB SFX pack, Dec 22): music, packs, wands, PKE,
# traps and Slimer cues. See paranormal_audio.gd. M toggles mute.
const ParanormalAudio := preload("res://scripts/paranormal_audio.gd")
var audio: Node = null
var seep_decal: MeshInstance3D
var peek_decal: MeshInstance3D
var floats: Array = []

var hud: CanvasLayer
var ui: Control
var squad_hdr: Label
var squad_det: Label
var squad_rtls: Array = []
var clock_lbl: Label
var clock_sub: Label
var clock_fill: ColorRect
var mission_rtl: RichTextLabel
var mode_btns: Array = []
var status_label: Label
var log_bg: Panel
var log_rtl: RichTextLabel
var comm_chip: ColorRect
var _comm_fade: Tween
var comm_art: TextureRect
var comm_letter: Label
var comm_name: Label
var comm_latest: RichTextLabel
# Comms recall (Steve, Dec 22): C or the C · COMMS button pins the comm log
# open at full opacity so faded reports can be re-read and scrolled.
var comm_btn: Button
var comm_pinned := false
var bar_panel: Panel
var status_ttl := 0.0
var tip_bg: ColorRect
var tip_label: Label
var help_box: Control
var help_rtl: RichTextLabel
var overlay_dim: ColorRect
var overlay_panel: PanelContainer
var overlay_rtl: RichTextLabel
# Duncan UI final bundle references
var top_bar: Panel
var top_funds_lbl: Label
var top_turn_lbl: Label
var top_dist_icon: TextureRect
var top_dist_lbl: Label
var obj_panel: Panel
var squad_card: Panel
var squad_thumbs: Array = []
var squad_thumb_frames: Array = []
var card_portrait: TextureRect
var card_tape_lbl: Label
var card_name_lbl: Label
var card_role_lbl: Label
var card_ap_pips: Array = []
var card_ap_lbl: Label
var card_heat_img: TextureRect
var card_heat_lbl: Label
var card_trap_lbl: Label
var mode_btn_icons: Array = []
var mode_btn_titles: Array = []
var mode_btn_subs: Array = []
var end_turn_btn: TextureButton
var hint_panel: Panel

# ---------------------------------------------------------------- world
func begin_play(root_node: Node3D, force := false) -> void:
	if playing:
		return
	if not force and DisplayServer.get_name() == "headless":
		return
	root = root_node
	playing = true
	rng.randomize()
	root.set_meta("play_owned", true)
	cam = root.get_node("Camera3D")
	_build_world()
	# Play rides the approved wide tactical framing (XCOM back-iso: the whole
	# board, busters ~12% of frame), snapped not eased - the animated pullback
	# was cut on Dec 21, but the play view it handed off to stands. Without
	# this snap the play camera inherits whatever fit the intro left behind,
	# and the cast can slide out of frame (Steve's Dec 21 screenshots).
	root.framing_anchor = proxy
	root.lean_override = 0.0   # play stands the cast upright in the real room
	root._solve_fit_box(cam, root.PULL_PITCH_DEG, _board_box(), 0.06, 0.10, 0.08)
	_build_hud()
	_reset_game()
	_audio_setup()
	if audio != null:
		audio.mission_start(3)
	cam_fit_tf = cam.global_transform
	cam_pivot = _board_box().get_center()
	cam_pivot.z -= 1.8   # same aim bias the box solve uses
	cam_dressed = true

# The whole playfield as one box: 12 cols x 10 rows of tiles plus half a tile
# of margin each way, cast height included (Slimer hovers to ~1.1).
func _board_box() -> AABB:
	return AABB(Vector3(-6.0 * TILE_W, 0.0, Z_BACK - 0.5 * TILE_D), Vector3(12.0 * TILE_W, 1.2, 10.0 * TILE_D))

func cast_nodes() -> Array:
	if root == null:
		return []
	var out: Array = [root.peter]
	for n in spawned:
		out.append(n)
	out.append(root.slimer)
	return out

const UalRetarget := preload("res://scripts/ual_retarget.gd")
# The UAL packs Steve shipped (commit 9610c87), retargeted onto the Ludo rigs
# at spawn; idle comes from the packs, walk stays native. Approved Dec 21:
# idle/scan/inspect/observe/stream/taunt poses, walk keeps walk_loop.
const UAL_PACKS := ["res://animation/UAL1_Standard.glb", "res://animation/UAL2_Standard.glb"]
const UAL_CLIPS := {"Idle_Loop": true, "Walk_Formal_Loop": true, "Interact": false, "Fixing_Kneeling": false, "Idle_Torch_Loop": true, "Pistol_Aim_Neutral": true, "Yes": false}
const UAL_CLIPS_PETER := {"Idle_FoldArms_Loop": true, "Idle_Loop": true, "Walk_Formal_Loop": true, "Interact": false, "Fixing_Kneeling": false, "Idle_Torch_Loop": true, "Pistol_Aim_Neutral": true, "Yes": false}

func _build_world() -> void:
	# Invisible fit target at mid-board: the fixed tactical camera frames the
	# whole 12x10 floor with the busters reading ~12% of frame height.
	proxy = MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.05, 1.0, 0.05)
	proxy.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color = Color(1, 1, 1, 0.0)
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	proxy.material_override = pmat
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	proxy.position = Vector3(0, 0.5, BOARD_Z)
	root.add_child(proxy)
	# selection ring under the active buster
	ring = MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 0.34
	rc.bottom_radius = 0.34
	rc.height = 0.012
	ring.mesh = rc
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(0.91, 0.7, 0.23, 0.4)
	ring.material_override = rmat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	# mode highlight tiles (XCOM bordered tactical grid)
	var tile_tex := _make_tile_texture()
	for i in range(W * H):
		var q := MeshInstance3D.new()
		var pl := PlaneMesh.new()
		pl.size = Vector2(TILE_W * 0.94, TILE_D * 0.94)
		q.mesh = pl
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = tile_tex
		m.albedo_color = Color(0.25, 0.72, 1.0, 0.45)
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visible = false
		root.add_child(q)
		overlay_pool.append(q)
	# XCOM move path preview step markers + hovered tile highlight
	for i in range(8):
		var pq := MeshInstance3D.new()
		var ppl := PlaneMesh.new()
		ppl.size = Vector2(TILE_W * 0.42, TILE_D * 0.42)
		pq.mesh = ppl
		var pm2 := StandardMaterial3D.new()
		pm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm2.albedo_texture = tile_tex
		pm2.albedo_color = Color(0.95, 0.90, 0.40, 0.85)
		pq.material_override = pm2
		pq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pq.visible = false
		root.add_child(pq)
		path_pool.append(pq)
	hover_quad = MeshInstance3D.new()
	var hpl := PlaneMesh.new()
	hpl.size = Vector2(TILE_W * 0.96, TILE_D * 0.96)
	hover_quad.mesh = hpl
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.albedo_texture = tile_tex
	hmat.albedo_color = Color(1.0, 0.92, 0.45, 0.78)
	hover_quad.material_override = hmat
	hover_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hover_quad.visible = false
	root.add_child(hover_quad)
	# slime/scorch/splat decals
	var blob := _make_blob_texture()
	for i in range(48):
		var q2 := MeshInstance3D.new()
		var pl2 := PlaneMesh.new()
		pl2.size = Vector2(0.7, 0.34)
		q2.mesh = pl2
		var m2 := StandardMaterial3D.new()
		m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m2.albedo_texture = blob
		q2.material_override = m2
		q2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q2.visible = false
		root.add_child(q2)
		decal_pool.append(q2)
	seep_decal = _new_decal(0.9, 0.45)
	peek_decal = _new_decal(0.8, 0.4)
	# proton beam
	beam_a = _new_beam(Color(1.0, 0.55, 0.2, 0.7))
	beam_b = _new_beam(Color(1.0, 0.9, 0.7, 0.95))
	# the squad: Peter is the scene's own spawn; the other three land here
	spawned = []
	for s in SQUAD:
		if s.name == "Peter":
			continue
		var n: Node3D = (load(s.model) as PackedScene).instantiate()
		n.rotation_order = EULER_ORDER_XYZ
		root.add_child(n)
		root._ground(n)
		n.rotation.y = PI
		var sh: MeshInstance3D = root._add_contact_shadow(n.position + Vector3(0, 0, 0.12), 1.0, 0.7)
		n.set_meta("shadow", sh)
		var ap: AnimationPlayer = root._find_anim(n)
		if ap:
			if _has_native_clips(ap):
				_configure_native_loops(ap)
				n.set_meta("native_anims", true)
				n.set_meta("walk_anim", "Walk")
				ap.play("Idle")
				_wire_ual_restore(ap, n)
			else:
				var wired: Dictionary = UalRetarget.retarget(n, UAL_PACKS, UAL_CLIPS, {"legs_rest": true})
				_damp_spine(ap, UalRetarget._find_skel(n), "ual/Fixing_Kneeling", 0.5)
				if wired.get("added", 0) > 0:
					n.set_meta("walk_anim", "ual/Walk_Formal_Loop")
					ap.play("ual/Idle_Loop")
					_wire_ual_restore(ap, n)
				else:
					root._play_looped(ap)
					ap.pause()
		UalRetarget.attach_wand(n, String(s.name))
		UalRetarget.attach_pack(n)
		UalRetarget.attach_pke(n)
		spawned.append(n)
	# Peter rides the scene's own spawn; wire native clips or UAL fallback once per session
	var pap: AnimationPlayer = root._find_anim(root.peter)
	if pap and _has_native_clips(pap):
		_configure_native_loops(pap)
		root.peter.set_meta("native_anims", true)
		root.peter.set_meta("ual_wired", true)
		root.peter.set_meta("walk_anim", "Walk")
		_wire_ual_restore(pap, root.peter)
	elif pap and (not root.peter.get_meta("ual_wired", false) or not pap.has_animation("ual/Walk_Formal_Loop")):
		var pwired: Dictionary = UalRetarget.retarget(root.peter, UAL_PACKS, UAL_CLIPS_PETER, {"legs_rest": true})
		if pwired.get("added", 0) > 0:
			root.peter.set_meta("ual_wired", true)
			root.peter.set_meta("walk_anim", "ual/Walk_Formal_Loop")
			_damp_spine(pap, UalRetarget._find_skel(root.peter), "ual/Fixing_Kneeling", 0.5)
			_wire_ual_restore(pap, root.peter)
	UalRetarget.attach_wand(root.peter, "Peter")
	UalRetarget.attach_pack(root.peter)
	UalRetarget.attach_pke(root.peter)
	if pap:
		var pidle := _idle_clip_for(root.peter)
		if pap.has_animation(pidle):
			pap.play(pidle)
	root.get_node("Trap").visible = false
	root.slimer.visible = false
	if root.slimer_shadow:
		root.slimer_shadow.visible = false
	root.framing_anchor = proxy

func _new_decal(w: float, d: float) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(w, d)
	q.mesh = pl
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _make_blob_texture()
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.visible = false
	root.add_child(q)
	return q

func _new_beam(col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, 1.0)
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = col
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	root.add_child(m)
	return m

func _make_tile_texture() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var edge: int = mini(mini(x, 63 - x), mini(y, 63 - y))
			var a := 0.34
			if edge < 4:
				a = 1.0
			elif edge < 7:
				a = 0.65
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)

func _make_blob_texture() -> ImageTexture:
	var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(64):
			var dx: float = (x - 31.5) / 30.0
			var dy: float = (y - 15.5) / 14.0
			var r: float = sqrt(dx * dx + dy * dy)
			var a: float = clampf(1.0 - r, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)

# ---------------------------------------------------------------- tiles
func tile_world(tx: int, ty: int) -> Vector3:
	# lifted a hair above the Atlas parquet so the overlays never z-fight it
	return Vector3((tx - 5.5) * TILE_W, 0.02, Z_BACK + ty * TILE_D)

func world_tile(wp: Vector3) -> Dictionary:
	var tx := int(roundf(wp.x / TILE_W + 5.5))
	var ty := int(roundf((wp.z - Z_BACK) / TILE_D))
	if tx < 0 or ty < 0 or tx >= W or ty >= H:
		return {}
	return {"x": tx, "y": ty}

func furn_at(tx: int, ty: int) -> Dictionary:
	for f in G.furn:
		for t in f.tiles:
			if t[0] == tx and t[1] == ty:
				return f
	return {}

func tdist(a: Dictionary, b: Dictionary) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))

func los(a: Dictionary, b: Dictionary) -> bool:
	var x0: int = a.x
	var y0: int = a.y
	var x1: int = b.x
	var y1: int = b.y
	var dx: int = absi(x1 - x0)
	var dy: int = absi(y1 - y0)
	var sx: int = 1 if x1 > x0 else -1
	var sy: int = 1 if y1 > y0 else -1
	var err: int = dx - dy
	var x: int = x0
	var y: int = y0
	while x != x1 or y != y1:
		var e2: int = err * 2
		if e2 > -dy:
			err -= dy
			x += sx
		if e2 < dx:
			err += dx
			y += sy
		if x == x1 and y == y1:
			break
		if not furn_at(x, y).is_empty():
			return false
	return true

func _buster_at(tx: int, ty: int, skip: String = "") -> Dictionary:
	for b in G.busters:
		if b.name == skip:
			continue
		if b.x == tx and b.y == ty:
			return b
	return {}

func in_play(t: Dictionary) -> bool:
	return t.x >= PLAY_MIN_X and t.x <= PLAY_MAX_X and t.y >= PLAY_MIN_Y and t.y <= PLAY_MAX_Y

func _walkable(tx: int, ty: int, skip: String = "") -> bool:
	if tx < 0 or ty < 0 or tx >= W or ty >= H:
		return false
	if skip == "GHOST" and not in_play({"x": tx, "y": ty}):
		return false
	if not furn_at(tx, ty).is_empty():
		return false
	if not _buster_at(tx, ty, skip).is_empty():
		return false
	if G.ghost.revealed and not G.ghost.caught and G.ghost.x == tx and G.ghost.y == ty:
		return false
	return true

func bfs_path(start: Dictionary, goal: Dictionary, max_steps: int, mover: String = "") -> Array:
	var sk := str(start.x) + "," + str(start.y)
	var gk := str(goal.x) + "," + str(goal.y)
	if sk == gk:
		return []
	if not _walkable(goal.x, goal.y, mover):
		return []
	var seen := {sk: ""}
	var q: Array = [[start.x, start.y, 0]]
	while not q.is_empty():
		var cur: Array = q.pop_front()
		for d in DIR4:
			var nx: int = cur[0] + d[0]
			var ny: int = cur[1] + d[1]
			var nk := str(nx) + "," + str(ny)
			if seen.has(nk) or not _walkable(nx, ny, mover):
				continue
			seen[nk] = str(cur[0]) + "," + str(cur[1])
			if nx == goal.x and ny == goal.y:
				var path: Array = []
				var k: String = nk
				while k != sk and k != "":
					var pp := k.split(",")
					path.push_front({"x": int(pp[0]), "y": int(pp[1])})
					k = seen[k]
				return path
			if cur[2] + 1 < max_steps:
				q.push_back([nx, ny, cur[2] + 1])
	return []

func _ghost_path(steps: int) -> Array:
	var g: Dictionary = G.ghost
	var target: Dictionary = G.busters[0] if G.taunt else _nearest_buster(g)
	var full := bfs_path({"x": g.x, "y": g.y}, {"x": target.x, "y": target.y}, steps, "GHOST")
	if not full.is_empty():
		return full.slice(0, mini(steps, full.size()))
	# unreachable: one greedy step toward the target
	var best := {}
	var bd := tdist(g, target)
	for d in DIR4:
		var nx: int = g.x + d[0]
		var ny: int = g.y + d[1]
		if not _walkable(nx, ny, "GHOST"):
			continue
		var nd := tdist({"x": nx, "y": ny}, target)
		if nd < bd:
			bd = nd
			best = {"x": nx, "y": ny}
	if best.is_empty():
		return []
	return [best]

func _nearest_buster(g: Dictionary) -> Dictionary:
	var best: Dictionary = G.busters[0]
	var bd := tdist(g, best)
	for b in G.busters:
		var d := tdist(g, b)
		if d < bd:
			bd = d
			best = b
	return best

func free_near(p: Dictionary) -> Dictionary:
	var dirs := DIR8.duplicate()
	for i in range(dirs.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Array = dirs[i]
		dirs[i] = dirs[j]
		dirs[j] = tmp
	for ring in range(2):
		for d in dirs:
			var nx: int = p.x + d[0] * (ring + 1)
			var ny: int = p.y + d[1] * (ring + 1)
			if not in_play({"x": nx, "y": ny}):
				continue
			if not furn_at(nx, ny).is_empty() or not _buster_at(nx, ny).is_empty():
				continue
			return {"x": nx, "y": ny}
	return {}

func compass_word(dx: int, dy: int) -> String:
	if dx == 0 and dy < 0:
		return "north"
	if dx == 0 and dy > 0:
		return "south"
	if dx > 0 and dy == 0:
		return "east"
	if dx < 0 and dy == 0:
		return "west"
	if dx > 0 and dy < 0:
		return "north-east"
	if dx < 0 and dy < 0:
		return "north-west"
	if dx > 0 and dy > 0:
		return "south-east"
	return "south-west"

func _trap_chance(stam: int) -> float:
	if stam <= 25:
		return 1.0
	if stam < 41:
		return 0.75
	if stam < 51:
		return 0.5
	return 0.0

# ---------------------------------------------------------------- state
func make_furn() -> Array:
	var out: Array = []
	for f in FURN_ITEMS:
		out.append({"t": f.t, "label": f.label, "price": f.price, "tiles": f.tiles, "broken": false})
	return out

func _anim_of(n: Node3D) -> AnimationPlayer:
	return root._find_anim(n)

func _shadow_of(n: Node3D) -> MeshInstance3D:
	if n == root.peter:
		return root.peter_shadow
	if n.has_meta("shadow"):
		return n.get_meta("shadow")
	return null

func _place_buster(b: Dictionary, face_room := true) -> void:
	var w := tile_world(b.x, b.y)
	b.node.position.x = w.x
	b.node.position.z = w.z
	if face_room:
		b.node.rotation.y = PI
		root._place_backdrop(cam)
	if b.shadow != null:
		b.shadow.position.x = w.x
		b.shadow.position.z = w.z + 0.12

func _reset_game() -> void:
	gen += 1
	G = {
		"mode": "hunt", "mode_action": "move", "round": 1, "sel": 0,
		"busters": [],
		"ghost": {"x": 0, "y": 0, "stam": 100, "revealed": false, "caught": false, "streamed_turn": false, "wrangle_seen": false},
		"hunt": {"round": 1, "hide": {}, "residual": [], "traces": [], "relocations": 0, "scans": 0, "inspects": 0, "observes": 0, "dry": 0, "intel": false, "flared": false, "clock": 0, "stage": 0, "scan_log": {}, "residual_found": 0, "anomalies": 0, "traces_found": 0, "found_via": ""},
		"traps": [], "bills": [], "furn": make_furn(),
		"fired": 0, "crossed": false, "weakness": false, "taunt": false, "taunt_used": false,
		"debrief": [],
	}
	var cand: Array = []
	for c in HIDE_CANDIDATES:
		cand.append(c)
	var hi := rng.randi_range(0, cand.size() - 1)
	var hide: Array = cand[hi]
	cand.remove_at(hi)
	var ri := rng.randi_range(0, cand.size() - 1)
	var res2: Array = cand[ri]
	G.hunt.hide = {"x": hide[0], "y": hide[1]}
	G.hunt.residual = [{"x": RESIDUAL_MAIN[0], "y": RESIDUAL_MAIN[1]}, {"x": res2[0], "y": res2[1]}]
	var nodes: Array = [root.peter]
	for n in spawned:
		nodes.append(n)
	for i in SQUAD.size():
		var s: Dictionary = SQUAD[i]
		var n: Node3D = nodes[i]
		var b := {"name": s.name, "role": s.role, "ap": 2, "heat": 0, "slimed": false, "traps": TRAP_STOCK[s.name], "x": s.x, "y": s.y, "node": n, "anim": _anim_of(n), "shadow": _shadow_of(n)}
		G.busters.append(b)
		_place_buster(b)
	G.ghost.revealed = false
	root.slimer.visible = false
	if root.slimer_shadow:
		root.slimer_shadow.visible = false
	_clear_decals()
	_refresh_traps()
	_refresh_traces()
	peek_on = false
	log_clear()
	G.mode_action = "move"
	refresh_hud()
	set_status("The hunt is on. Pick a buster. Something in this room is not furniture.")

# ---------------------------------------------------------------- actions
func _sel() -> Dictionary:
	return G.busters[G.sel]

# Steve Dec 20 PM: every action owns its facing, not just the walk. The rigs
# front +Z (the spawn yaw of PI faces them into the room), so facing is
# atan2(dx, dz) with no flip; FACING_YAW flips the whole convention in one
# line if a rig disagrees.
const FACING_YAW := 0.0
const GHOST_YAW := 0.0

func _face_tile(b: Dictionary, tx: int, ty: int) -> void:
	var w := tile_world(tx, ty)
	b.node.rotation.y = atan2(w.x - b.node.position.x, w.z - b.node.position.z) + FACING_YAW

func apply_move(bi: int, tx: int, ty: int) -> Array:
	var ev: Array = []
	if G.mode == "over":
		return ev
	var b: Dictionary = G.busters[bi]
	if b.ap <= 0:
		ev.append({"kind": "status", "text": "%s is out of actions." % b.name})
		return ev
	var path := bfs_path({"x": b.x, "y": b.y}, {"x": tx, "y": ty}, 4, b.name)
	if path.is_empty():
		ev.append({"kind": "status", "text": "No path there inside 4 steps."})
		return ev
	b.ap -= 1
	b.x = path[path.size() - 1].x
	b.y = path[path.size() - 1].y
	ev.append({"kind": "move", "bi": bi, "path": path})
	return ev

func apply_scan(bi: int, tx: int, ty: int) -> Array:
	var ev: Array = []
	var b: Dictionary = G.busters[bi]
	var t := {"x": tx, "y": ty}
	if G.mode == "combat":
		if tdist(b, G.ghost) > 3 or not los(b, G.ghost):
			ev.append({"kind": "status", "text": "Scan reaches 3 tiles with a clear line."})
			return ev
		if b.ap <= 0:
			ev.append({"kind": "status", "text": "%s is out of actions." % b.name})
			return ev
		b.ap -= 1
		_face_tile(b, G.ghost.x, G.ghost.y)
		if not G.weakness:
			G.weakness = true
			log_line("🔬 [b]%s[/b] scans Slimer up close: Class V free-roamer. Appetite: bottomless. Weakness logged [b](+5 stream drain)[/b]." % b.name)
		else:
			log_line("🔬 [b]%s[/b] scans: weakness already on the meter." % b.name)
		ev.append({"kind": "pose", "bi": bi, "action": "scan", "dur": 1.35})
		ev.append({"kind": "float", "text": "WEAKNESS", "col": COL_SCAN, "tile": {"x": G.ghost.x, "y": G.ghost.y}})
		return ev
	if tdist(b, t) > 3 or not los(b, t):
		ev.append({"kind": "status", "text": "Scan reaches 3 tiles with a clear line."})
		return ev
	if b.ap <= 0:
		ev.append({"kind": "status", "text": "%s is out of actions." % b.name})
		return ev
	_face_tile(b, tx, ty)
	b.ap -= 1
	G.hunt.scans += 1
	G.hunt.clock = mini(100, G.hunt.clock + CLOCK_SCAN)
	var sk := str(tx) + "," + str(ty)
	var rescan: bool = G.hunt.scan_log.get(sk, -1) == G.hunt.relocations
	G.hunt.scan_log[sk] = G.hunt.relocations
	var d := tdist(t, G.hunt.hide)
	var tr := false
	for tr2 in G.hunt.traces:
		if tdist(tr2, t) <= 1:
			tr = true
	var res := false
	for r in G.hunt.residual:
		if r.x == tx and r.y == ty:
			res = true
	var reading := ""
	if rescan:
		reading = "NOTHING NEW — the meter has read this spot already, and nothing here has moved since."
	elif d <= 1:
		reading = "ACTIVE — very close. The meter is singing."
	elif d == 2:
		reading = "ACTIVE — faint. Something in the room has a pulse."
	elif d == 3:
		reading = "ACTIVE — on the meter's edge. Getting warmer."
	elif res:
		reading = "RESIDUAL — cold. Activity happened here, past tense."
		if G.hunt.residual_found == 0:
			G.debrief.append({"tag": "reconstructed", "text": "First residual read at (%d,%d)." % [tx, ty]})
		G.hunt.residual_found += 1
	elif tr:
		reading = "RESIDUAL — fresh slime. A trail. It moves."
	else:
		reading = "AMBIENT — catering dust and one dead battery."
	if not rescan and (d <= 3 or res or tr):
		G.hunt.intel = true
	log_line("🔬 [b]%s[/b] scans (%d,%d): %s" % [b.name, tx, ty, reading])
	var word: String = reading.split(" ")[0]
	var col := COL_SCAN
	if res:
		col = COL_RESID
	ev.append({"kind": "pose", "bi": bi, "action": "scan", "dur": 1.35})
	ev.append({"kind": "float", "text": word, "col": col, "tile": t})
	ev.append({"kind": "status", "text": "Scan logged: " + reading})
	return ev

func apply_inspect(bi: int, tx: int, ty: int) -> Array:
	var ev: Array = []
	var b: Dictionary = G.busters[bi]
	var f := furn_at(tx, ty)
	if f.is_empty():
		ev.append({"kind": "status", "text": "That's floor, not furniture."})
		return ev
	if tdist(b, {"x": tx, "y": ty}) > 1:
		ev.append({"kind": "status", "text": "Too far to put your hands on it. Step next to it first."})
		return ev
	if b.ap <= 0:
		ev.append({"kind": "status", "text": "%s is out of actions." % b.name})
		return ev
	b.ap -= 1
	_face_tile(b, tx, ty)
	G.hunt.inspects += 1
	G.hunt.clock = mini(100, G.hunt.clock + CLOCK_INSPECT)
	if tx == G.hunt.hide.x and ty == G.hunt.hide.y:
		ev.append({"kind": "pose", "bi": bi, "action": "inspect", "dur": 0.85})
		ev.append_array(apply_reveal("inspected"))
		return ev
	ev.append({"kind": "pose", "bi": bi, "action": "inspect", "dur": 1.35})
	var res := false
	for r in G.hunt.residual:
		if r.x == tx and r.y == ty:
			res = true
	if res:
		G.hunt.residual_found += 1
		G.hunt.intel = true
		log_line("🔎 [b]%s[/b] inspects the %s: slime residue, dried at the edges. [b]Something fed here. It isn't here now.[/b]" % [b.name, f.label])
		ev.append({"kind": "float", "text": "RESIDUE", "col": COL_RESID, "tile": {"x": tx, "y": ty}})
	else:
		log_line("🔎 [b]%s[/b] inspects the %s: dust, crumbs, one stain that turns out to be marinara. Nothing." % [b.name, f.label])
		ev.append({"kind": "float", "text": "clear", "col": COL_PLAIN, "tile": {"x": tx, "y": ty}})
	ev.append({"kind": "status", "text": "Inspected. Nothing under it — this time."})
	return ev

func apply_observe(bi: int, tx: int, ty: int) -> Array:
	var ev: Array = []
	var b: Dictionary = G.busters[bi]
	var t := {"x": tx, "y": ty}
	if tdist(b, t) > 4 or not los(b, t):
		ev.append({"kind": "status", "text": "Observe reaches 4 tiles with a clear line."})
		return ev
	if b.ap <= 0:
		ev.append({"kind": "status", "text": "%s is out of actions." % b.name})
		return ev
	b.ap = 0
	_face_tile(b, tx, ty)
	G.hunt.observes += 1
	G.hunt.clock = mini(100, G.hunt.clock + CLOCK_OBSERVE)
	ev.append({"kind": "pose", "bi": bi, "action": "observe", "dur": 1.35})
	var d := tdist(t, G.hunt.hide)
	if d <= 2:
		if rng.randf() < 0.65:
			G.hunt.anomalies += 1
			var f := furn_at(G.hunt.hide.x, G.hunt.hide.y)
			var lbl: String = f.label if not f.is_empty() else "prop"
			log_line("👀 [b]%s[/b] watches: the %s nearby... [b]something under it shifted. Deniable. Barely.[/b]" % [b.name, lbl])
			G.debrief.append({"tag": "witnessed", "text": "%s saw the %s move (round %d)." % [b.name, lbl, G.hunt.round]})
			G.hunt.intel = true
			ev.append({"kind": "float", "text": "IT MOVED", "col": COL_RESID, "tile": t, "big": true})
			ev.append({"kind": "status", "text": "You saw it. Something is under that."})
			ev.append({"kind": "shake", "n": 2})
		else:
			log_line("👀 [b]%s[/b] watches: the room breathes. Or the vents do." % b.name)
			ev.append({"kind": "status", "text": "Nothing definite. Keep watching."})
	else:
		var found := {}
		for tr2 in G.hunt.traces:
			if tdist(tr2, t) <= 1:
				found = tr2
		if not found.is_empty():
			log_line("👀 [b]%s[/b] watches: a slime trail, still wet — it heads [b]%s[/b]." % [b.name, compass_word(found.dx, found.dy)])
			G.hunt.traces_found += 1
			G.hunt.intel = true
			ev.append({"kind": "status", "text": "Trail evidence. Follow it."})
		else:
			log_line("👀 [b]%s[/b] watches: stillness. The kind you don't trust." % b.name)
			ev.append({"kind": "status", "text": "Quiet. Too quiet."})
	return ev

func apply_stream(bi: int) -> Array:
	var ev: Array = []
	var b: Dictionary = G.busters[bi]
	if b.ap <= 0:
		ev.append({"kind": "status", "text": "%s is out of actions." % b.name})
		return ev
	if b.heat >= 3:
		ev.append({"kind": "status", "text": "PACK HOT — vent first (V)."})
		return ev
	if tdist(b, G.ghost) > STREAM_RANGE or not los(b, G.ghost):
		ev.append({"kind": "status", "text": "Stream reaches %d tiles with a clear line." % STREAM_RANGE})
		return ev
	b.ap -= 1
	_face_tile(b, G.ghost.x, G.ghost.y)
	b.heat += 1
	G.fired += 1
	var crossed: bool = G.fired >= 2
	if crossed and not G.crossed:
		G.crossed = true
		log_line("⚡ Don't cross the streams! [i](They crossed the streams. +10 drain.)[/i]")
	var drain: int = 25 + (10 if crossed else 0) + (5 if G.weakness else 0) + (5 if b.name == "Ray" else 0)
	G.ghost.stam = maxi(0, G.ghost.stam - drain)
	G.ghost.streamed_turn = true
	log_line("⚡ [b]%s[/b] streams Slimer — −%d stamina%s%s." % [b.name, drain, " (crossed!)" if crossed else "", " (weakness known)" if G.weakness else ""])
	ev.append({"kind": "pose", "bi": bi, "action": "stream", "dur": 0.12})
	ev.append({"kind": "stream", "bi": bi, "drain": drain})
	ev.append({"kind": "float", "text": "-%d" % drain, "col": Color("#ffb347"), "tile": {"x": G.ghost.x, "y": G.ghost.y}})
	var wrangled: bool = G.ghost.stam <= 50
	if wrangled and not G.ghost.wrangle_seen:
		G.ghost.wrangle_seen = true
		log_line("🟠 [b]He's wrangleable![/b] Streams now drag him — walk him onto a trap.")
		ev.append({"kind": "float", "text": "WRANGLEABLE!", "col": COL_GOLD, "tile": {"x": G.ghost.x, "y": G.ghost.y}, "big": true})
	if wrangled:
		var steps := 2 if b.name == "Ray" else 1
		for s in range(steps):
			var best := {}
			var bd := tdist(G.ghost, b)
			for d in DIR4:
				var nx: int = G.ghost.x + d[0]
				var ny: int = G.ghost.y + d[1]
				if not _walkable(nx, ny, "GHOST"):
					continue
				var nd := tdist({"x": nx, "y": ny}, b)
				if nd < bd:
					bd = nd
					best = {"x": nx, "y": ny}
			if not best.is_empty():
				G.ghost.x = best.x
				G.ghost.y = best.y
				ev.append({"kind": "gmove", "path": [best]})
	if rng.randf() < 0.35:
		var cands: Array = []
		for f in G.furn:
			if f.broken:
				continue
			for t in f.tiles:
				if tdist({"x": t[0], "y": t[1]}, G.ghost) <= 1:
					cands.append(f)
					break
		if not cands.is_empty():
			var f2: Dictionary = cands[rng.randi_range(0, cands.size() - 1)]
			f2.broken = true
			var amt: int = int(round(f2.price * 0.6 / 10.0)) * 10
			G.bills.append({"label": "Stream scorch: " + f2.label, "amt": amt})
			log_line("🔥 The stream licks the %s on the way past — scorched. [b]$%d[/b]." % [f2.label, amt])
			ev.append({"kind": "scorch", "tile": {"x": f2.tiles[0][0], "y": f2.tiles[0][1]}, "dark": false})
			ev.append({"kind": "float", "text": "$%d" % amt, "col": COL_GOLD, "tile": {"x": f2.tiles[0][0], "y": f2.tiles[0][1]}})
	return ev

func apply_trap(bi: int, tx: int, ty: int) -> Array:
	var ev: Array = []
	var b: Dictionary = G.busters[bi]
	if G.mode != "combat":
		ev.append({"kind": "status", "text": "Traps come out when he shows himself."})
		return ev
	if b.ap <= 0:
		ev.append({"kind": "status", "text": "%s is out of actions." % b.name})
		return ev
	if b.traps <= 0:
		log_line("▣ No traps left in %s's hands. Winston carries two for a reason." % b.name)
		ev.append({"kind": "status", "text": "No traps left in %s's hands." % b.name})
		return ev
	var adj := false
	for d in DIR4:
		if b.x + d[0] == tx and b.y + d[1] == ty:
			adj = true
	if not adj:
		ev.append({"kind": "status", "text": "The trap goes on a clear tile right next to %s." % b.name})
		return ev
	if not furn_at(tx, ty).is_empty() or not _buster_at(tx, ty).is_empty():
		ev.append({"kind": "status", "text": "That tile isn't clear."})
		return ev
	if G.ghost.revealed and G.ghost.x == tx and G.ghost.y == ty:
		ev.append({"kind": "status", "text": "Not under his feet."})
		return ev
	for t in G.traps:
		if t.x == tx and t.y == ty:
			ev.append({"kind": "status", "text": "A trap is already there."})
			return ev
	b.ap -= 1
	_face_tile(b, tx, ty)
	b.traps -= 1
	G.traps.append({"x": tx, "y": ty, "owner": b.name, "owner_bi": bi})
	log_line("▣ [b]%s[/b] deploys a trap. %d left in his hands." % [b.name, b.traps])
	ev.append({"kind": "pose", "bi": bi, "action": "throw", "dur": 0.75})
	ev.append({"kind": "trap", "tile": {"x": tx, "y": ty}, "owner_bi": bi})
	return ev

func apply_spring() -> Array:
	var ev: Array = []
	var g: Dictionary = G.ghost
	var t := {}
	var bd := 99
	for tr in G.traps:
		var d := tdist(tr, g)
		if d <= 1 and d < bd:
			bd = d
			t = tr
	if t.is_empty():
		ev.append({"kind": "status", "text": "No armed trap next to him. Deploy one within a tile first (mode 4)."})
		return ev
	if g.stam > 50:
		ev.append({"kind": "status", "text": "He's above 50 — the spring can't hold him. Drain him first."})
		return ev
	var actor: Dictionary = {}
	for b in G.busters:
		if b.ap > 0 and los(b, g):
			actor = b
			break
	if actor.is_empty():
		for b in G.busters:
			if b.ap > 0:
				actor = b
				break
	if actor.is_empty():
		ev.append({"kind": "status", "text": "Nobody has an action left to spring."})
		return ev
	actor.ap -= 1
	var actor_bi: int = G.busters.find(actor)
	_face_tile(actor, t.x, t.y)
	var p := _trap_chance(g.stam)
	var roll := rng.randf()
	log_line("🪤 [b]%s[/b] springs the trap! (%d%%)" % [actor.name, int(round(p * 100))])
	ev.append({"kind": "pose", "bi": actor_bi, "action": "stomp", "dur": 0.40})
	ev.append({"kind": "float", "text": "%d%%" % int(round(p * 100)), "col": COL_GOLD, "tile": {"x": g.x, "y": g.y}})
	ev.append({"kind": "spring_trap", "tile": {"x": t.x, "y": t.y}, "caught": roll <= p})
	ev.append({"kind": "shake", "n": 8})
	if roll <= p:
		g.caught = true
		G.mode = "over"
		log_line("🪤 [b]TRAP SPRUNG — Slimer contained![/b] The ballroom exhales. Somewhere, a cake is safe.")
		ev.append({"kind": "win"})
	else:
		g.stam = mini(100, g.stam + 10)
		log_line("🫢 It slipped the spring! [b]Winston[/b]: 'Too greedy. Drain him under 40 and it's a sure thing.'")
		ev.append({"kind": "float", "text": "ESCAPED!", "col": COL_BAD, "tile": {"x": g.x, "y": g.y}, "big": true})
		for s in range(2):
			var best := {}
			var bd2 := tdist(g, t)
			for d in DIR4:
				var nx: int = g.x + d[0]
				var ny: int = g.y + d[1]
				if not _walkable(nx, ny, "GHOST"):
					continue
				var nd := tdist({"x": nx, "y": ny}, t)
				if nd > bd2:
					bd2 = nd
					best = {"x": nx, "y": ny}
			if not best.is_empty():
				g.x = best.x
				g.y = best.y
				ev.append({"kind": "gmove", "path": [best]})
		var victim := {}
		var vd := 99
		for f in G.furn:
			if f.broken:
				continue
			for tt in f.tiles:
				var d3 := tdist({"x": tt[0], "y": tt[1]}, g)
				if d3 <= 1 and d3 < vd:
					vd = d3
					victim = f
		if not victim.is_empty():
			victim.broken = true
			G.bills.append({"label": "Trap backlash: " + victim.label, "amt": victim.price})
			log_line("💥 The backlash takes out the %s. [b]$%d[/b]." % [victim.label, victim.price])
			ev.append({"kind": "scorch", "tile": {"x": victim.tiles[0][0], "y": victim.tiles[0][1]}, "dark": true})
			ev.append({"kind": "float", "text": "$%d" % victim.price, "col": COL_GOLD, "tile": {"x": victim.tiles[0][0], "y": victim.tiles[0][1]}})
		ev.append({"kind": "status", "text": "He's angry and re-wrangleable. Keep him off the buffet."})
	return ev

func apply_vent(bi: int) -> Array:
	var ev: Array = []
	var b: Dictionary = G.busters[bi]
	if G.mode != "combat":
		ev.append({"kind": "status", "text": "Nothing to vent yet — the pack is cold."})
		return ev
	if b.ap <= 0:
		ev.append({"kind": "status", "text": "%s is out of actions." % b.name})
		return ev
	b.ap -= 1
	b.heat = maxi(0, b.heat - 2)
	log_line("🌡️ [b]%s[/b] vents the pack. Heat sheds to %d/3." % [b.name, b.heat])
	ev.append({"kind": "status", "text": "Vented. The pack runs cool."})
	return ev

func apply_taunt() -> Array:
	var ev: Array = []
	var b: Dictionary = _sel()
	if G.mode != "combat":
		ev.append({"kind": "status", "text": "Save the charm for when he shows."})
		return ev
	if b.name != "Peter":
		ev.append({"kind": "status", "text": "Only Peter can pull that off."})
		return ev
	if b.ap <= 0:
		ev.append({"kind": "status", "text": "Peter is out of actions."})
		return ev
	b.ap -= 1
	_face_tile(b, G.ghost.x, G.ghost.y)
	G.taunt = true
	G.taunt_used = true
	log_line("🎯 [b]Peter[/b] taunts Slimer. It locks onto him next round. 'Venkman, you idiot.' 'Charming, huh?'")
	ev.append({"kind": "pose", "bi": G.sel, "action": "taunt", "dur": 1.15})
	return ev

# ---------------------------------------------------------------- turns
func apply_end_turn() -> Array:
	var ev: Array = []
	if G.mode == "over":
		return ev
	if G.mode == "hunt":
		for b in G.busters:
			b.ap = 2
		G.round += 1
		G.hunt.round += 1
		G.mode_action = "move"
		dry_tick(ev)
		check_stage(ev)
		flare_tick(ev)
		if G.mode != "combat":
			ev.append({"kind": "status", "text": "Hunt round %d. %s's move." % [G.hunt.round, _sel().name]})
		refresh_hud()
		return ev
	return apply_ghost_turn()

func apply_ghost_turn() -> Array:
	var ev: Array = []
	G.mode_action = "move"
	var was_streamed: bool = G.ghost.streamed_turn
	G.ghost.streamed_turn = false
	var g: Dictionary = G.ghost
	if not g.caught:
		var path := _ghost_path(3)
		if not path.is_empty():
			g.x = path[path.size() - 1].x
			g.y = path[path.size() - 1].y
			ev.append({"kind": "gmove", "path": path})
		var target: Dictionary = G.busters[0] if G.taunt else _nearest_buster(g)
		if G.taunt:
			G.taunt = false
			log_line("🎯 Slimer barrels at [b]Peter[/b]. 'Yeah! You want some of this?!'")
		if tdist(g, target) <= 1:
			target.slimed = true
			ev.append({"kind": "slime_hit", "bi": G.busters.find(target)})
			ev.append({"kind": "splat", "tile": {"x": target.x, "y": target.y}})
			ev.append({"kind": "float", "text": "SLIMED!", "col": COL_GOOD, "tile": {"x": g.x, "y": g.y}, "big": true})
			log_line("🟢 [b]%s got slimed.[/b] −1 AP next round. '+1 AP for a towel.'" % target.name)
			ev.append({"kind": "shake", "n": 5})
		var near_buffet := false
		for f in G.furn:
			if f.t == "buffet" and not f.broken:
				for t in f.tiles:
					if tdist({"x": t[0], "y": t[1]}, g) <= 1:
						near_buffet = true
		if near_buffet and not was_streamed and g.stam < 100:
			g.stam = mini(100, g.stam + 15)
			log_line("🍽️ Slimer inhaled another tray of hors d'oeuvres. [b]+15 stamina.[/b] The caterer has stopped making eye contact.")
			ev.append({"kind": "float", "text": "+15", "col": COL_GOOD, "tile": {"x": g.x, "y": g.y}})
		elif not was_streamed and g.stam < 100:
			g.stam = mini(100, g.stam + 10)
			log_line("👻 Unwrangled, Slimer steadies himself. [b]+10 stamina.[/b]")
			ev.append({"kind": "float", "text": "+10", "col": COL_GOOD, "tile": {"x": g.x, "y": g.y}})
		for f in G.furn:
			if f.broken:
				continue
			var dmin := 99
			for t in f.tiles:
				dmin = mini(dmin, tdist({"x": t[0], "y": t[1]}, g))
			if dmin <= 1 and rng.randf() < 0.2:
				f.broken = true
				G.bills.append({"label": "Rampage damage: " + f.label, "amt": f.price})
				log_line("💥 Slimer plows into the %s. [b]$%d[/b]." % [f.label, f.price])
				ev.append({"kind": "scorch", "tile": {"x": f.tiles[0][0], "y": f.tiles[0][1]}, "dark": true})
				ev.append({"kind": "float", "text": "$%d" % f.price, "col": COL_GOLD, "tile": {"x": f.tiles[0][0], "y": f.tiles[0][1]}})
				ev.append({"kind": "shake", "n": 6})
	var all_slime := true
	for b in G.busters:
		if not b.slimed:
			all_slime = false
	if all_slime:
		G.mode = "over"
		refresh_hud()
		ev.append({"kind": "fail"})
		return ev
	G.round += 1
	for b in G.busters:
		b.ap = 1 if b.slimed else 2
		b.slimed = false
	refresh_hud()
	ev.append({"kind": "status", "text": "Round %d. %s's move." % [G.round, _sel().name]})
	return ev

func apply_reveal(reason: String) -> Array:
	var ev: Array = []
	if G.ghost.revealed:
		return ev
	G.ghost.revealed = true
	var spot := free_near(G.hunt.hide)
	if spot.is_empty():
		spot = {"x": G.hunt.hide.x, "y": G.hunt.hide.y}
	G.ghost.x = spot.x
	G.ghost.y = spot.y
	G.round = 1
	G.mode = "combat"
	G.mode_action = "move"
	G.hunt.found_via = reason
	var f := furn_at(G.hunt.hide.x, G.hunt.hide.y)
	var lbl: String = f.label if not f.is_empty() else "prop"
	if reason == "manifested":
		log_line("👻 [b]REVEAL.[/b] It stops hiding. It never liked hiding anyway. [b]Slimer.[/b] Class V free-roamer, mouth first.")
	else:
		log_line("👻 [b]REVEAL.[/b] There it is — the %s. [b]Slimer.[/b] Class V free-roamer, mouth first." % lbl)
	log_line("🧭 The squad holds its ground — [b]positioning carries into combat.[/b] Round 1 begins.")
	log_line("🧾 Winston: 'This one goes on the invoice either way. Count the tables.'")
	G.debrief.append({"tag": "confirmed", "text": "Ghost revealed by %s on hunt round %d, at (%d,%d)." % ["manifestation (Disturbance Clock filled)" if reason == "manifested" else "close inspection", G.hunt.round, G.ghost.x, G.ghost.y]})
	G.debrief.append({"tag": "confirmed", "text": "%d relocation%s on record; %d residual, %d anomaly, %d trail read%s." % [G.hunt.relocations, "" if G.hunt.relocations == 1 else "s", G.hunt.residual_found, G.hunt.anomalies, G.hunt.traces_found, "" if G.hunt.traces_found == 1 else "s"]})
	ev.append({"kind": "reveal"})
	ev.append({"kind": "status", "text": "Combat. Stream, wrangle, drag, spring. The invoice is watching."})
	refresh_hud()
	return ev

func check_stage(ev: Array) -> void:
	var c: int = G.hunt.clock
	var st: int = 3 if c >= STAGE_MANIFEST else (2 if c >= STAGE_ACTIVITY else (1 if c >= STAGE_UNEASE else 0))
	if st <= G.hunt.stage:
		return
	G.hunt.stage = st
	if st == 1:
		log_line("🟡 The chandelier sways. Nobody touched it. A palm shivers in dead air.")
		ev.append({"kind": "shake", "n": 3})
	elif st == 2:
		log_line("🟠 The lights gutter. Something heavy slides across the parquet, one long line.")
		ev.append({"kind": "shake", "n": 5})
		if G.hunt.relocations < 2:
			relocate_ghost(ev)
	else:
		ev.append_array(apply_reveal("manifested"))

func dry_tick(ev: Array) -> void:
	if G.ghost.revealed:
		return
	var h: Dictionary = G.hunt
	if h.intel:
		h.dry = 0
		h.intel = false
		return
	h.intel = false
	h.dry += 1
	var bump := 6 if h.dry >= 3 else (4 if h.dry == 2 else 2)
	h.clock = mini(100, h.clock + bump)
	if h.dry == 1:
		log_line("🟡 Somewhere behind the stage curtain, a single glass rings once, and stops.")
		ev.append({"kind": "shake", "n": 2})
	elif h.dry == 2:
		log_line("🟠 The buffet doors swing on their own. Once. Then they hang still, like something is listening back.")
		ev.append({"kind": "shake", "n": 3})
	else:
		var lines := [
			"🟠 Every wall sconce leans its flame the same direction, against the draft.",
			"🟠 The parquet creaks in one long slow wave, floorboard by floorboard, toward the far wall.",
			"🟠 The chandelier sheds a fine rain of dust. It falls in a perfectly straight line.",
			"🟠 A cold tide rolls across the parquet, and the piano's lid lifts a finger's width.",
		]
		log_line(lines[(h.dry - 3) % lines.size()])
		ev.append({"kind": "shake", "n": 4})

func flare_tick(ev: Array) -> void:
	var h: Dictionary = G.hunt
	if G.ghost.revealed or h.flared or h.clock < FLARE_AT:
		return
	h.flared = true
	log_line("🔴 The whole room holds its breath. Every glass hums one low note. He's about to give himself up.")
	ev.append({"kind": "shake", "n": 6})

func relocate_ghost(ev: Array) -> void:
	var opts: Array = []
	for c in HIDE_CANDIDATES:
		if c[0] == G.hunt.hide.x and c[1] == G.hunt.hide.y:
			continue
		var is_res := false
		for r in G.hunt.residual:
			if r.x == c[0] and r.y == c[1]:
				is_res = true
		if not is_res:
			opts.append(c)
	if opts.is_empty():
		return
	var dest: Array = opts[rng.randi_range(0, opts.size() - 1)]
	var start := free_near(G.hunt.hide)
	var goal := free_near({"x": dest[0], "y": dest[1]})
	if start.is_empty() or goal.is_empty():
		return
	var sk := str(start.x) + "," + str(start.y)
	var seen := {sk: ""}
	var q: Array = [[start.x, start.y, 0]]
	var endk := ""
	while not q.is_empty() and endk == "":
		var cur: Array = q.pop_front()
		if cur[0] == goal.x and cur[1] == goal.y:
			endk = str(cur[0]) + "," + str(cur[1])
			break
		if cur[2] >= 9:
			continue
		for d in DIR8:
			var nx: int = cur[0] + d[0]
			var ny: int = cur[1] + d[1]
			var nk := str(nx) + "," + str(ny)
			if not in_play({"x": nx, "y": ny}) or seen.has(nk) or not furn_at(nx, ny).is_empty() or not _buster_at(nx, ny).is_empty():
				continue
			seen[nk] = str(cur[0]) + "," + str(cur[1])
			q.push_back([nx, ny, cur[2] + 1])
	if endk == "":
		return
	var path: Array = []
	var k: String = endk
	while k != sk and k != "":
		var pp := k.split(",")
		var pk: String = seen[k]
		if pk == "":
			break
		var ppp := pk.split(",")
		path.push_front({"x": int(pp[0]), "y": int(pp[1]), "dx": int(pp[0]) - int(ppp[0]), "dy": int(pp[1]) - int(ppp[1])})
		k = pk
	G.hunt.hide = {"x": dest[0], "y": dest[1]}
	G.hunt.clock = mini(100, G.hunt.clock + CLOCK_RELOCATE)
	G.hunt.traces = []
	for i in range(path.size()):
		if i >= 1 and i <= 6:
			G.hunt.traces.append(path[i])
	G.hunt.relocations += 1
	ev.append({"kind": "relocated"})

func compute_invoice() -> Dictionary:
	var a: int = G.hunt.anomalies
	var tl: int = G.hunt.traces_found
	var rs: int = G.hunt.residual_found
	var sc: int = G.hunt.scans
	var ins: int = G.hunt.inspects
	var obs: int = G.hunt.observes
	var evidence := a + tl + rs
	var team_turns := sc + ins + obs
	var quality := ""
	var fee_mult := 0.0
	if evidence >= 5 and team_turns <= 12:
		fee_mult = 1.0
		quality = "tipped the ice, no fingerprints"
	elif evidence >= 3 and team_turns <= 18:
		fee_mult = 0.8
		quality = "solid detective work, minor dust"
	else:
		fee_mult = 0.5
		quality = "smashed the vase, got the ghost"
	var fee := int(FEE * fee_mult)
	var clean := CLEAN_BONUS if G.bills.is_empty() else 0
	var damage: int = 0
	for bill in G.bills:
		damage += bill.amt
	var taunt_bonus := TAUNT_BONUS if G.taunt_used else 0
	var total := fee + clean + taunt_bonus + OVERHEAD - damage
	return {"fee": fee, "clean": clean, "taunt": taunt_bonus, "damage": damage, "total": total, "quality": quality, "evidence": evidence, "team_turns": team_turns}

# ---------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if not playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB:
				_cycle_buster()
			KEY_1:
				_set_mode(1)
			KEY_2:
				_set_mode(2)
			KEY_3:
				_set_mode(3)
			KEY_4:
				_set_mode(4)
			KEY_E:
				_do_end_turn()
			KEY_P:
				_do_spring()
			KEY_V:
				_do_simple("vent")
			KEY_T:
				_do_taunt_key()
			KEY_H:
				help_box.visible = not help_box.visible
			KEY_K:
				peek_on = not peek_on
				_refresh_peek()
			KEY_L:
				if root and root.has_method("apply_lighting_preset"):
					var nm2: String = root.apply_lighting_preset()
					set_status("Lighting: %s — L cycles. Tune LIGHT_PRESETS in sedgewick3d.gd." % nm2)
			KEY_R:
				if G.mode == "over":
					_restart()
			KEY_C:
				_toggle_comm_pin()
			KEY_M:
				if audio != null:
					var m: bool = audio.toggle_mute()
					set_status("Audio muted (M to unmute)" if m else "Audio unmuted")
			KEY_F8:
				get_tree().change_scene_to_file("res://scenes/firehouse_hq.tscn")
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_factor = clampf(zoom_factor * 0.92, ZOOM_MIN, ZOOM_MAX)
			orbit_yaw = clampf(orbit_yaw, -_max_yaw(), _max_yaw())
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_factor = clampf(zoom_factor / 0.92, ZOOM_MIN, ZOOM_MAX)
			orbit_yaw = clampf(orbit_yaw, -_max_yaw(), _max_yaw())
			return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if busy or G.mode == "over":
			return
		var t := _tile_from_mouse(event.position)
		if t.is_empty():
			return
		_click_tile(t)

# The yaw limit comes from the set, not taste: while the camera is below the
# wall tops it must stay inside the room footprint; above them it may swing
# out over the open-top model. At this fit the camera clears the wall tops
# (6.6) whenever the footprint clamp is active.
func _max_yaw() -> float:
	var off := cam_fit_tf.origin - cam_pivot
	var h := Vector2(off.x, off.z).length() * zoom_factor
	if h <= 7.4:
		return PI   # stays inside the room footprint at any yaw
	return asin(clampf(7.4 / h, 0.0, 1.0))

func _apply_camera_dressing(t: Transform3D) -> Transform3D:
	var off := t.origin - cam_pivot
	var moved := (Basis(Vector3.UP, orbit_yaw) * off) * zoom_factor
	var origin := cam_pivot + moved
	var fwd := (cam_pivot - origin).normalized()
	return Transform3D(Basis.looking_at(fwd, Vector3.UP), origin)

func _tile_from_mouse(mpos: Vector2) -> Dictionary:
	var n := cam.project_ray_normal(mpos)
	var o := cam.project_ray_origin(mpos)
	if n.y >= -0.001:
		return {}
	var tt: float = -o.y / n.y
	var wp: Vector3 = o + n * tt
	var wt := world_tile(wp)
	if wt.is_empty():
		return {}
	return wt

func _cycle_buster() -> void:
	if busy or G.mode == "over":
		return
	for i in range(1, G.busters.size() + 1):
		var idx: int = (G.sel + i) % G.busters.size()
		if G.busters[idx].ap > 0:
			G.sel = idx
			break
	refresh_hud()
	_refresh_overlays()

func _set_mode(m: int) -> void:
	if busy or G.mode == "over":
		return
	var key := ""
	if G.mode == "hunt":
		key = ["move", "scan", "inspect", "observe"][m - 1]
	else:
		key = ["move", "stream", "scan", "trap"][m - 1]
	G.mode_action = key
	refresh_hud()
	_refresh_overlays()
	match key:
		"move":
			set_status("Move — tap a glowing tile. 4 steps per action." if G.mode == "hunt" else "Move — tap a glowing tile. The ghost is faster.")
		"scan":
			set_status("PKE Scan — tap a tile or Slimer within 3, clear sight.")
		"inspect":
			set_status("Inspect — gold tiles are props. Tap one next to the buster. Precise. Loud.")
		"observe":
			set_status("Observe — tap a tile within 4, clear sight. Quiet. Spends your whole turn.")
		"stream":
			set_status("Stream — tap Slimer. Range %d, clear line. Drains him and drags him." % STREAM_RANGE)
		"trap":
			set_status("Trap — a clear tile right next to the buster.")

func _click_tile(t: Dictionary) -> void:
	match G.mode_action:
		"move":
			_run_action(apply_move(G.sel, t.x, t.y))
		"scan":
			_run_action(apply_scan(G.sel, t.x, t.y))
		"inspect":
			_run_action(apply_inspect(G.sel, t.x, t.y))
		"observe":
			_run_action(apply_observe(G.sel, t.x, t.y))
		"stream":
			_run_action(apply_stream(G.sel))
		"trap":
			_run_action(apply_trap(G.sel, t.x, t.y))

func _run_action(ev: Array) -> void:
	if ev.is_empty():
		return
	_animate_events(ev)

func _do_end_turn() -> void:
	if busy or G.mode == "over":
		return
	var ev := apply_end_turn()
	if ev.is_empty():
		return
	_animate_events(ev)

func _do_spring() -> void:
	if busy or G.mode == "over":
		return
	_run_action(apply_spring())

func _do_simple(what: String) -> void:
	if busy or G.mode == "over":
		return
	if what == "vent":
		_run_action(apply_vent(G.sel))

func _do_taunt_key() -> void:
	if busy or G.mode == "over":
		return
	_run_action(apply_taunt())

func _on_mode_btn(m: int) -> void:
	_set_mode(m)

func _do_vent_btn() -> void:
	_do_simple("vent")

func _do_peek_btn() -> void:
	if busy or G.mode == "over":
		return
	peek_on = not peek_on
	_refresh_peek()

func _animate_events(ev: Array) -> void:
	busy = true
	var gen0 := gen
	for ei in range(ev.size()):
		var e: Dictionary = ev[ei]
		if gen != gen0:
			_audio_stop_streams()
			busy = false
			return
		match e.kind:
			"pose":
				_pose_for_action(e.bi, e.action)
				_audio_pose(e, ev, ei)
				var dur: float = float(e.get("dur", 0.0))
				if dur > 0.0:
					await get_tree().create_timer(dur).timeout
					if gen != gen0:
						busy = false
						return
			"status":
				set_status(e.text)
				if audio != null and String(e.text).begins_with("Vented."):
					audio.vent()
			"move":
				await _anim_move(G.busters[e.bi], e.path, gen0)
			"gmove":
				if audio != null:
					audio.play_slimer("move", -4.0)
				await _anim_gmove(e.path, gen0)
			"stream":
				await _anim_stream(e, gen0)
			"float":
				_spawn_float(e.text, e.col, e.tile, e.get("big", false))
			"scorch":
				_add_decal(e.tile, Color(0.12, 0.1, 0.09, 0.8) if e.get("dark", false) else Color(0.16, 0.14, 0.12, 0.75))
			"trap":
				_add_trap_visual(e.tile, int(e.get("owner_bi", G.sel)))
				if audio != null:
					audio.trap_deploy()
			"spring_trap":
				if audio != null:
					audio.trap_spring(bool(e.get("caught", false)))
				await _anim_spring_trap(e, gen0)
				if audio != null and gen == gen0:
					audio.trap_close(bool(e.get("caught", false)))
			"slime_hit":
				if audio != null:
					audio.play_slimer("hit")
				_play_slimer_clip("Action")
				_pose_for_action(int(e.get("bi", -1)), "react")
			"splat":
				_add_decal(e.tile, Color(0.35, 0.75, 0.28, 0.75))
			"reveal":
				if audio != null:
					audio.play_slimer("reveal", 0.0)
				await _anim_reveal(gen0)
			"shake":
				_start_shake(e.n)
			"win":
				if audio != null:
					audio.victory_shutdown(3)
				for bi2 in range(G.busters.size()):
					_pose_for_action(bi2, "celebrate")
				await get_tree().create_timer(1.3).timeout
				_show_invoice()
			"fail":
				await get_tree().create_timer(0.8).timeout
				_show_fail()
	if gen != gen0:
		busy = false
		return
	_restore_action_poses()
	if G.mode != "over":
		refresh_hud()
		_refresh_traces()
		_refresh_overlays()
		if not busy_loop_ap():
			await _ghost_phase()
			return
	busy = false

func busy_loop_ap() -> bool:
	for b in G.busters:
		if b.ap > 0:
			return true
	return false

func _ghost_phase() -> void:
	var ev := apply_end_turn()
	var gen0 := gen
	for e in ev:
		if gen != gen0:
			busy = false
			return
		match e.kind:
			"status":
				set_status(e.text)
			"gmove":
				if audio != null:
					audio.play_slimer("move", -4.0)
				await _anim_gmove(e.path, gen0)
			"float":
				_spawn_float(e.text, e.col, e.tile, e.get("big", false))
			"splat":
				_add_decal(e.tile, Color(0.35, 0.75, 0.28, 0.75))
			"scorch":
				_add_decal(e.tile, Color(0.12, 0.1, 0.09, 0.8) if e.get("dark", false) else Color(0.16, 0.14, 0.12, 0.75))
			"shake":
				_start_shake(e.n)
			"reveal":
				if audio != null:
					audio.play_slimer("reveal", 0.0)
				await _anim_reveal(gen0)
			"slime_hit":
				if audio != null:
					audio.play_slimer("hit")
	if gen != gen0:
		busy = false
		return
	if G.mode != "over":
		refresh_hud()
		_refresh_traces()
		_refresh_overlays()
	busy = false

# ---------------------------------------------------------------- native / ual poses
func _has_native_clips(ap: AnimationPlayer) -> bool:
	return ap != null and ap.has_animation("Idle") and ap.has_animation("Walk")

func _configure_native_loops(ap: AnimationPlayer) -> void:
	for nm in ["Idle", "Walk", "Aim", "Observe", "Celebrate"]:
		if ap.has_animation(nm):
			ap.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
	for nm in ["Kneel", "Interact", "Yes", "Throw", "Stomp", "React"]:
		if ap.has_animation(nm):
			ap.get_animation(nm).loop_mode = Animation.LOOP_NONE

func _play_slimer_clip(clip: String) -> void:
	var sap: AnimationPlayer = root._find_anim(root.slimer)
	if sap and sap.has_animation(clip):
		sap.get_animation(clip).loop_mode = Animation.LOOP_NONE if clip != "Idle" else Animation.LOOP_LINEAR
		sap.play(clip, 0.15)
		if clip != "Idle" and sap.has_animation("Idle"):
			sap.queue("Idle")

func _idle_clip_for(n: Node3D) -> String:
	if n != null and n.get_meta("native_anims", false):
		return "Idle"
	return "ual/Idle_FoldArms_Loop" if n == root.peter else "ual/Idle_Loop"

func _pose_idle_node(n: Node3D) -> void:
	var ap: AnimationPlayer = root._find_anim(n)
	var want := _idle_clip_for(n)
	if ap and ap.has_animation(want):
		ap.speed_scale = 1.0
		ap.play(want, 0.22)

func _wire_ual_restore(ap: AnimationPlayer, n: Node3D) -> void:
	if n.get_meta("ual_restore_wired", false):
		return
	n.set_meta("ual_restore_wired", true)
	ap.animation_finished.connect(_on_ual_finished.bind(ap, n))

func _on_ual_finished(anim_name: StringName, ap: AnimationPlayer, n: Node3D) -> void:
	var nm := String(anim_name)
	var idle_nm := _idle_clip_for(n)
	if nm != idle_nm and (nm.begins_with("ual/") or n.get_meta("native_anims", false)):
		_pose_idle_node(n)

# Safe fallback damping for runtime-retargeted clips (supports cast v2 Spine02/Spine01/Spine
# as well as legacy Spine1/Spine2/Spine3 bone names).
func _damp_spine(ap: AnimationPlayer, skel: Skeleton3D, clip: String, f: float) -> void:
	if ap == null or skel == null or not ap.has_animation(clip):
		return
	var a: Animation = ap.get_animation(clip)
	for sb in ["Spine02", "Spine01", "Spine", "Spine1", "Spine2", "Spine3"]:
		var bi: int = skel.find_bone(sb)
		if bi < 0:
			continue
		var rest_q: Quaternion = skel.get_bone_rest(bi).basis.get_rotation_quaternion()
		for ti in range(a.get_track_count()):
			if a.track_get_type(ti) != Animation.TYPE_ROTATION_3D:
				continue
			if not String(a.track_get_path(ti)).ends_with(":" + sb):
				continue
			for k in range(a.track_get_key_count(ti)):
				var q: Quaternion = a.track_get_key_value(ti, k)
				a.track_set_key_value(ti, k, rest_q.slerp(q, f))

func _pose_for_action(bi: int, action: String) -> void:
	if bi < 0 or bi >= G.busters.size():
		return
	var b: Dictionary = G.busters[bi]
	var native: bool = b.node.get_meta("native_anims", false)
	var clip := ""
	var spd := 1.0
	match action:
		"scan":
			clip = "Interact" if native else "ual/Interact"
			spd = 0.72 if native else 0.80
		"inspect":
			clip = "Kneel" if native else "ual/Fixing_Kneeling"
			spd = 0.85 if native else 0.90
		"observe":
			clip = "Observe" if native else "ual/Idle_Torch_Loop"
			spd = 1.0
		"stream":
			clip = "Aim" if native else "ual/Pistol_Aim_Neutral"
			spd = 1.0
		"taunt":
			clip = "Yes" if native else "ual/Yes"
			spd = 0.90
		"throw":
			clip = "Throw" if native else "ual/Interact"
			spd = 1.0
		"stomp":
			clip = "Stomp" if native else "ual/Interact"
			spd = 1.0
		"react":
			clip = "React" if native else "ual/Idle_Loop"
			spd = 1.0
		"celebrate":
			clip = "Celebrate" if native else "ual/Yes"
			spd = 1.0
	if action == "scan":
		UalRetarget.set_pke_active(b.node, true)
	if clip == "":
		return
	var ap: AnimationPlayer = b.get("anim")
	if ap and ap.has_animation(clip):
		ap.speed_scale = spd
		ap.play(clip, 0.18)

func _restore_action_poses() -> void:
	for b in G.busters:
		UalRetarget.set_pke_active(b.node, false)
		var ap: AnimationPlayer = b.get("anim")
		if ap == null:
			continue
		var cur := String(ap.current_animation)
		if cur in ["Aim", "Observe", "Kneel", "Interact", "Yes", "Throw", "Stomp", "React", "ual/Pistol_Aim_Neutral", "ual/Idle_Torch_Loop", "ual/Fixing_Kneeling", "ual/Interact", "ual/Yes"]:
			_pose_idle_node(b.node)

# ---------------------------------------------------------------- anims
func _anim_move(b: Dictionary, path: Array, gen0: int) -> void:
	var ap: AnimationPlayer = b.anim
	if ap and not path.is_empty():
		var wname: String = b.node.get_meta("walk_anim", "")
		if wname == "":
			wname = "Walk" if b.node.get_meta("native_anims", false) else "ual/Walk_Formal_Loop"
		if ap.has_animation(wname):
			ap.speed_scale = 1.65 if b.node.get_meta("native_anims", false) else 1.0
			# Start the walk clip ONCE for the whole path (never restart on each 0.16s tile!)
			if String(ap.current_animation) != wname or not ap.is_playing():
				ap.play(wname, 0.15)
	# Wood footstep foley runs on one cadence for the whole path (not per tile).
	var steps_on := audio != null and not path.is_empty()
	if steps_on:
		audio.start_walk_steps()
	for step in path:
		if gen != gen0:
			if steps_on:
				audio.stop_walk_steps()
			return
		var from := Vector3(b.node.position.x, 0, b.node.position.z)
		var to := tile_world(step.x, step.y)
		var yaw := atan2(to.x - from.x, to.z - from.z) + FACING_YAW
		b.node.rotation.y = lerp_angle(b.node.rotation.y, yaw, 1.0)
		root._place_backdrop(cam)
		var t := 0.0
		while t < 1.0:
			var dt: float = get_process_delta_time()
			t += dt / 0.16
			b.node.position.x = lerpf(from.x, to.x, minf(t, 1.0))
			b.node.position.z = lerpf(from.z, to.z, minf(t, 1.0))
			await get_tree().process_frame
			if gen != gen0:
				if steps_on:
					audio.stop_walk_steps()
				return
		b.node.position.x = to.x
		b.node.position.z = to.z
		b.shadow.position.x = to.x
		b.shadow.position.z = to.z + 0.12
	if steps_on:
		audio.stop_walk_steps()
	if ap:
		ap.speed_scale = 1.0
		var want_idle := _idle_clip_for(b.node)
		if ap.has_animation(want_idle):
			ap.play(want_idle, 0.25)
	root._place_backdrop(cam)

func _anim_gmove(path: Array, gen0: int) -> void:
	var g: Dictionary = G.ghost
	var gnode: Node3D = root.slimer
	for step in path:
		if gen != gen0:
			return
		var from := Vector3(gnode.position.x, gnode.position.y, gnode.position.z)
		var to := tile_world(step.x, step.y)
		to.y = from.y
		gnode.rotation.y = atan2(to.x - from.x, to.z - from.z) + GHOST_YAW
		var t := 0.0
		while t < 1.0:
			var dt: float = get_process_delta_time()
			t += dt / 0.13
			gnode.position = from.lerp(to, minf(t, 1.0))
			await get_tree().process_frame
			if gen != gen0:
				return
		gnode.position = to

func _vfx_beam_for(bi: int) -> Dictionary:
	if not vfx_beams.has(bi):
		vfx_beams[bi] = ParanormalVfx.create_beam(root, str(bi))
	return vfx_beams[bi]

func _vfx_slimer_hit_point() -> Vector3:
	var gnode: Node3D = root.slimer
	return gnode.global_position + Vector3(0, 0.55, 0)

# While a buster is firing (Aim clip during the Stream pose / stream itself),
# hand the wand a world target so update_wand() points the barrel at Slimer.
func _update_wand_aim(b: Dictionary) -> void:
	var n: Node3D = b.node
	if n == null or not is_instance_valid(n):
		return
	var firing: bool = bool(n.get_meta("vfx_streaming", false))
	var ap: AnimationPlayer = b.get("anim")
	if ap != null and String(ap.current_animation) in ["Aim", "ual/Pistol_Aim_Neutral"]:
		firing = true
	if firing and root != null and root.slimer != null:
		n.set_meta("wand_aim_target", _vfx_slimer_hit_point())
	elif n.has_meta("wand_aim_target"):
		n.remove_meta("wand_aim_target")

func _vfx_hide_all_beams() -> void:
	for k in vfx_beams.keys():
		ParanormalVfx.beam_set_active(vfx_beams[k], false)

func _anim_stream(e: Dictionary, gen0: int) -> void:
	var bi: int = int(e.bi)
	var b: Dictionary = G.busters[bi]
	_play_slimer_clip("Hit")
	var beam := _vfx_beam_for(bi)
	var stam_before: int = int(G.ghost.get("stam", 100))
	ParanormalVfx.beam_set_active(beam, true)
	b.node.set_meta("vfx_streaming", true)
	if audio != null:
		audio.stream_start(bi)
		audio.play_slimer("hit", -3.0)
	var t := 0.0
	while t < 1.0:
		var dt: float = get_process_delta_time()
		t += dt
		var from: Vector3 = ParanormalVfx.wand_muzzle_position(b.node)
		var to := _vfx_slimer_hit_point()
		# wrangling (Slimer under 50%) drives the stream harder
		var power := 1.0 if stam_before <= 50 or int(G.ghost.get("stam", 100)) <= 50 else 0.45
		ParanormalVfx.beam_update(beam, from, to, dt, power)
		await get_tree().process_frame
		if gen != gen0:
			ParanormalVfx.beam_set_active(beam, false)
			b.node.set_meta("vfx_streaming", false)
			if audio != null:
				audio.stream_stop(bi)
			return
	ParanormalVfx.beam_set_active(beam, false)
	b.node.set_meta("vfx_streaming", false)
	if audio != null:
		audio.stream_stop(bi)

func _anim_reveal(gen0: int) -> void:
	var gnode: Node3D = root.slimer
	var spot := tile_world(G.ghost.x, G.ghost.y)
	gnode.visible = true
	gnode.position.x = spot.x
	gnode.position.z = spot.z
	var t := 0.0
	var base_scale: float = root.SLIMER_SCALE
	while t < 1.0:
		var dt: float = get_process_delta_time()
		t += dt / 0.5
		var s: float = base_scale * (0.2 + 0.8 * minf(t, 1.0) * minf(t, 1.0))
		gnode.scale = Vector3(s, s, s)
		await get_tree().process_frame
		if gen != gen0:
			return
	gnode.scale = Vector3(base_scale, base_scale, base_scale)
	_spawn_float("REVEALED!", COL_BAD, {"x": G.ghost.x, "y": G.ghost.y}, true)
	_start_shake(6)

func _start_shake(n: int) -> void:
	shake_n = n
	shake_amp = 0.045 * sqrt(float(n))

func _process(dt: float) -> void:
	if not playing:
		return
	for b in G.busters:
		_update_wand_aim(b)
		UalRetarget.update_wand(b.node)
	_vfx_tick(dt)
	if status_ttl > 0.0:
		status_ttl = maxf(0.0, status_ttl - dt)
		status_label.modulate.a = minf(status_label.modulate.a, maxf(0.0, status_ttl / 2.0))
	if hint_panel != null and status_label != null:
		# Never leave an empty dark hint bar sitting above the action cards.
		hint_panel.visible = status_ttl > 0.0 and status_label.text.strip_edges() != "" and status_label.modulate.a > 0.02
		hint_panel.modulate.a = status_label.modulate.a
	# camera dressing: scroll zoom + Q/W orbit around the fit's aim pivot,
	# re-applied every frame so the cast lean follows the moving camera
	var turn := 0.0
	if Input.is_key_pressed(KEY_Q):
		turn -= 1.0
	if Input.is_key_pressed(KEY_W):
		turn += 1.0
	if turn != 0.0:
		orbit_yaw = clampf(orbit_yaw + turn * ORBIT_SPEED * dt, -_max_yaw(), _max_yaw())
	if cam_dressed:
		if shake_n > 0:
			shake_n -= 1
			if shake_n <= 0:
				cam.global_transform = _apply_camera_dressing(cam_fit_tf)
				root._place_backdrop(cam)
			else:
				var off := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * shake_amp
				cam.global_transform = _apply_camera_dressing(Transform3D(cam_fit_tf.basis, cam_fit_tf.origin + off))
		else:
			cam.global_transform = _apply_camera_dressing(cam_fit_tf)
			root._place_backdrop(cam)
	# selection ring
	if G.has("busters") and G.busters.size() > 0 and G.mode != "over":
		var b: Dictionary = _sel()
		ring.visible = true
		ring.global_position = tile_world(b.x, b.y) + Vector3(0, 0.008, 0)
	else:
		ring.visible = false
	# XCOM hover tile + path preview + prop/reach tooltip under cursor
	var show_tip := false
	for pq in path_pool:
		pq.visible = false
	hover_quad.visible = false
	if G.has("busters") and G.busters.size() > 0 and G.mode != "over" and not busy:
		var mpos: Vector2 = get_viewport().get_mouse_position()
		var ht := _tile_from_mouse(mpos)
		var lbl := ""
		if not ht.is_empty():
			var b_cur: Dictionary = _sel()
			var hf := furn_at(ht.x, ht.y)
			var reach_tiles: Dictionary = _tiles_for(b_cur, G.mode_action)
			var hkey := str(ht.x) + "," + str(ht.y)
			if reach_tiles.has(hkey):
				hover_quad.visible = true
				hover_quad.position = tile_world(ht.x, ht.y) + Vector3(0, 0.014, 0)
				if G.mode_action == "move":
					var pth := bfs_path({"x": b_cur.x, "y": b_cur.y}, ht, 4, b_cur.name)
					for pi in range(mini(pth.size(), path_pool.size())):
						var pq2: MeshInstance3D = path_pool[pi]
						pq2.visible = true
						pq2.position = tile_world(pth[pi].x, pth[pi].y) + Vector3(0, 0.018, 0)
					lbl = "MOVE · %d %s" % [pth.size(), "tile" if pth.size() == 1 else "tiles"]
				elif G.mode_action == "scan":
					lbl = "PKE SCAN · dist %d" % tdist(b_cur, ht)
				elif G.mode_action == "observe":
					lbl = "OBSERVE · dist %d" % tdist(b_cur, ht)
				elif G.mode_action == "stream":
					lbl = "STREAM · dist %d" % tdist(b_cur, ht)
				elif G.mode_action == "trap":
					lbl = "DEPLOY TRAP"
				elif G.mode_action == "inspect" and not hf.is_empty():
					lbl = ("INSPECT · " if inspect_near_last.has(hkey) else "STEP CLOSER · ") + String(hf.label)
			elif not hf.is_empty():
				lbl = String(hf.label)
		if lbl != "":
			tip_label.text = lbl
			var sc_f: float = maxf(ui.scale.x, 0.5)
			var ui_pos := (mpos - ui.position) / sc_f
			tip_bg.position = ui_pos + Vector2(14, 18)
			tip_label.position = ui_pos + Vector2(20, 21)
			tip_bg.size = Vector2(22.0 + lbl.length() * 7.8, 24)
			show_tip = true
	tip_bg.visible = show_tip
	tip_label.visible = show_tip

func _spawn_float(text: String, col: Color, tile: Dictionary, big := false) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.006 if not big else 0.009
	l.modulate = col
	l.outline_size = 20
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	root.add_child(l)
	var w := tile_world(tile.x, tile.y)
	l.position = w + Vector3(0, 1.2, 0)
	floats.append(l)
	var t := 0.0
	while t < 1.0:
		var dt: float = get_process_delta_time()
		t += dt / 1.1
		l.position.y = w.y + 1.2 + t * 0.55
		l.modulate = Color(col.r, col.g, col.b, 1.0 - t)
		l.outline_modulate = Color(0, 0, 0, 0.85 * (1.0 - t))
		await get_tree().process_frame
	l.queue_free()
	floats.erase(l)

# ---------------------------------------------------------------- hud
func _mk_label(size: int, col := Color.WHITE) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = col
	ls.outline_size = 6
	ls.outline_color = Color(0, 0, 0, 0.9)
	l.label_settings = ls
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

var _tex_cache: Dictionary = {}
func _tex(p: String) -> Texture2D:
	if p == "":
		return null
	if not _tex_cache.has(p):
		_tex_cache[p] = load(p)
	return _tex_cache[p]

const UI_DIR := "res://assets/ui/"
const BUSTER_FULL_NAMES := {
	"Peter": "PETER VENKMAN",
	"Ray": "RAY STANTZ",
	"Egon": "EGON SPENGLER",
	"Winston": "WINSTON ZEDDEMORE",
}
const BUSTER_LAST_NAMES := {
	"Peter": "VENKMAN",
	"Ray": "STANTZ",
	"Egon": "SPENGLER",
	"Winston": "ZEDDEMORE",
}

func _sb_tex(file_name: String, m: int = 24) -> StyleBoxTexture:
	return _sb_tex4(file_name, m, m, m, m)

# Per-side 9-slice margins (buttons need a taller bottom margin for the
# bottom-right chamfer + drop shadow, panels a taller bottom for the shadow).
func _sb_tex4(file_name: String, ml: int, mt: int, mr: int, mb: int) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = _tex(UI_DIR + file_name)
	sb.texture_margin_left = ml
	sb.texture_margin_top = mt
	sb.texture_margin_right = mr
	sb.texture_margin_bottom = mb
	if file_name.begins_with("button_"):
		# Keep the buttons' minimum size small: otherwise the large 9-slice
		# margins become content margins and stretch the 48px utility buttons.
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
	return sb

func _sb_btn(file_name: String) -> StyleBoxTexture:
	# Half-size copies (button_*_sm.png, 128x160) keep the chamfer corners small
	# enough that the 48px-tall utility buttons draw them unscaled and crisp.
	var sm := file_name.replace(".png", "_sm.png")
	return _sb_tex4(sm, BTN_M_SIDE, BTN_M_TOP, BTN_M_SIDE, BTN_M_BOTTOM)

# Vertically + horizontally center a Label inside a rect.
func _place_lbl(l: Label, pos: Vector2, size: Vector2, center := true) -> void:
	l.position = pos
	l.size = size
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

const BTN_M_SIDE := 20
const BTN_M_TOP := 20
const BTN_M_BOTTOM := 23

func _mk_panel(pos: Vector2, size: Vector2, style_file: String = "panel_normal.png", margin: int = 26) -> Panel:
	var pnl := Panel.new()
	pnl.add_theme_stylebox_override("panel", _sb_tex(style_file, margin))
	pnl.position = pos
	pnl.size = size
	pnl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(pnl)
	return pnl

func _mk_btn(txt: String, pos: Vector2, size: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = pos
	b.size = size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_stylebox_override("normal", _sb_btn("button_normal.png"))
	b.add_theme_stylebox_override("hover", _sb_btn("button_hover.png"))
	b.add_theme_stylebox_override("pressed", _sb_btn("button_selected.png"))
	b.add_theme_stylebox_override("disabled", _sb_btn("button_disabled.png"))
	b.add_theme_color_override("font_color", Color("#EEF2F2"))
	b.add_theme_color_override("font_hover_color", Color("#F2C230"))
	b.add_theme_color_override("font_pressed_color", Color("#38D6E8"))
	b.pressed.connect(cb)
	return b

func _select_buster_idx(idx: int) -> void:
	if busy or G.mode == "over":
		return
	if idx >= 0 and idx < G.busters.size():
		G.sel = idx
		refresh_hud()

func _fit_ui() -> void:
	if ui == null or get_viewport() == null:
		return
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	if vp_sz.x <= 0 or vp_sz.y <= 0:
		return
	var fit_s: float = clampf(minf(vp_sz.x / 1280.0, vp_sz.y / 720.0), 0.5, 2.5)
	ui.scale = Vector2(fit_s, fit_s)
	ui.position = (vp_sz - Vector2(1280.0, 720.0) * fit_s) * 0.5

func _build_hud() -> void:
	hud = CanvasLayer.new()
	root.add_child(hud)
	ui = Control.new()
	ui.position = Vector2.ZERO
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(ui)
	_fit_ui()
	if not get_viewport().size_changed.is_connected(Callable(self, "_fit_ui")):
		get_viewport().size_changed.connect(Callable(self, "_fit_ui"))

	# 1. SLIM TOP MISSION BAR (1248 x 44)
	top_bar = _mk_panel(Vector2(16, 8), Vector2(1248, 44), "panel_normal.png", 18)
	var loc_tape := TextureRect.new()
	loc_tape.position = Vector2(12, 7)
	loc_tape.size = Vector2(262, 30)
	loc_tape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loc_tape.stretch_mode = TextureRect.STRETCH_SCALE
	loc_tape.texture = _tex(UI_DIR + "label_tape_blank.png")
	loc_tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(loc_tape)
	var loc_lbl := Label.new()
	loc_lbl.text = "SEDGEWICK HOTEL — BALLROOM"
	_place_lbl(loc_lbl, Vector2(12, 7), Vector2(262, 30))
	loc_lbl.clip_text = false
	var loc_ls := LabelSettings.new()
	loc_ls.font_size = 12
	loc_ls.font_color = Color("#0B0E11")
	loc_lbl.label_settings = loc_ls
	loc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(loc_lbl)

	var fn_ic := TextureRect.new()
	fn_ic.position = Vector2(292, 13)
	fn_ic.size = Vector2(18, 18)
	fn_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fn_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fn_ic.texture = _tex("res://assets/comm/comm_money.png")
	fn_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(fn_ic)
	top_funds_lbl = _mk_label(13, Color("#EEF2F2"))
	_place_lbl(top_funds_lbl, Vector2(314, 0), Vector2(130, 44), false)
	top_bar.add_child(top_funds_lbl)

	var pke_ic := TextureRect.new()
	pke_ic.position = Vector2(470, 12)
	pke_ic.size = Vector2(20, 20)
	pke_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pke_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pke_ic.texture = _tex("res://assets/comm/comm_pke_radar.png")
	pke_ic.modulate = Color("#38D6E8")
	pke_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(pke_ic)
	clock_lbl = _mk_label(12, Color("#38D6E8"))
	_place_lbl(clock_lbl, Vector2(496, 0), Vector2(104, 44), false)
	top_bar.add_child(clock_lbl)
	var cbg := ColorRect.new()
	cbg.color = Color(0.16, 0.20, 0.24, 0.95)
	cbg.position = Vector2(604, 18)
	cbg.size = Vector2(140, 8)
	cbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(cbg)
	clock_fill = ColorRect.new()
	clock_fill.color = Color("#7ED957")
	clock_fill.position = Vector2(605, 19)
	clock_fill.size = Vector2(0, 6)
	clock_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(clock_fill)
	clock_sub = _mk_label(10, Color("#9AA7AD"))
	_place_lbl(clock_sub, Vector2(756, 0), Vector2(90, 44), false)
	top_bar.add_child(clock_sub)

	top_turn_lbl = _mk_label(13, Color("#EEF2F2"))
	_place_lbl(top_turn_lbl, Vector2(850, 0), Vector2(120, 44))
	top_bar.add_child(top_turn_lbl)

	top_dist_icon = TextureRect.new()
	top_dist_icon.position = Vector2(1010, 9)
	top_dist_icon.size = Vector2(84, 26)
	top_dist_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_dist_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_dist_icon.texture = _tex(UI_DIR + "disturbance_quiet.png")
	top_dist_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(top_dist_icon)
	top_dist_lbl = _mk_label(12, Color("#F2C230"))
	_place_lbl(top_dist_lbl, Vector2(1100, 0), Vector2(130, 44), false)
	top_bar.add_child(top_dist_lbl)

	# 2. COMPACT OBJECTIVE BANNER (top-left under top bar, 348 x 60)
	obj_panel = _mk_panel(Vector2(16, 58), Vector2(348, 62), "objective_banner.png", 18)
	var obj_tape := TextureRect.new()
	obj_tape.position = Vector2(14, 9)
	obj_tape.size = Vector2(84, 19)
	obj_tape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	obj_tape.stretch_mode = TextureRect.STRETCH_SCALE
	obj_tape.texture = _tex(UI_DIR + "label_tape_blank.png")
	obj_tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_panel.add_child(obj_tape)
	var obj_tl := Label.new()
	obj_tl.text = "OBJECTIVE"
	_place_lbl(obj_tl, Vector2(14, 9), Vector2(84, 19))
	var obj_ls := LabelSettings.new()
	obj_ls.font_size = 10
	obj_ls.font_color = Color("#0B0E11")
	obj_tl.label_settings = obj_ls
	obj_tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_panel.add_child(obj_tl)
	mission_rtl = RichTextLabel.new()
	mission_rtl.bbcode_enabled = true
	mission_rtl.scroll_active = false
	mission_rtl.position = Vector2(14, 32)
	mission_rtl.size = Vector2(322, 26)
	mission_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission_rtl.add_theme_font_size_override("normal_font_size", 11)
	mission_rtl.add_theme_font_size_override("bold_font_size", 11)
	mission_rtl.add_theme_color_override("default_color", Color("#EEF2F2"))
	obj_panel.add_child(mission_rtl)

	# 3. COMPACT COMM LOG (top-right, 304 x 146, auto-fades when idle)
	log_bg = _mk_panel(Vector2(960, 58), Vector2(304, 146), "panel_normal.png", 20)
	comm_chip = ColorRect.new()
	comm_chip.position = Vector2(10, 8)
	comm_chip.size = Vector2(40, 40)
	comm_chip.color = COMM_FALLBACK
	comm_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_bg.add_child(comm_chip)
	comm_art = TextureRect.new()
	comm_art.position = Vector2(10, 8)
	comm_art.size = Vector2(40, 40)
	comm_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	comm_art.stretch_mode = TextureRect.STRETCH_SCALE
	comm_art.visible = false
	comm_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_bg.add_child(comm_art)
	var comm_fr := TextureRect.new()
	comm_fr.position = Vector2(8, 6)
	comm_fr.size = Vector2(44, 44)
	comm_fr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	comm_fr.stretch_mode = TextureRect.STRETCH_SCALE
	comm_fr.texture = _tex(UI_DIR + "portrait_frame.png")
	comm_fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_bg.add_child(comm_fr)
	comm_letter = _mk_label(18, Color("#0B0E11"))
	comm_letter.position = Vector2(10, 16)
	comm_letter.size = Vector2(40, 24)
	comm_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	log_bg.add_child(comm_letter)
	comm_name = _mk_label(11, Color("#F2C230"))
	comm_name.position = Vector2(58, 8)
	comm_name.size = Vector2(214, 15)
	log_bg.add_child(comm_name)
	var an_ic := TextureRect.new()
	an_ic.position = Vector2(278, 8)
	an_ic.size = Vector2(16, 16)
	an_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	an_ic.stretch_mode = TextureRect.STRETCH_SCALE
	an_ic.texture = _tex("res://assets/comm/comm_antenna.png")
	an_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_bg.add_child(an_ic)
	comm_latest = RichTextLabel.new()
	comm_latest.bbcode_enabled = true
	comm_latest.position = Vector2(58, 24)
	comm_latest.size = Vector2(236, 26)
	comm_latest.scroll_active = false
	comm_latest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	comm_latest.add_theme_font_size_override("normal_font_size", 11)
	comm_latest.add_theme_font_size_override("bold_font_size", 11)
	comm_latest.add_theme_color_override("default_color", Color("#EEF2F2"))
	log_bg.add_child(comm_latest)
	var comm_sep := ColorRect.new()
	comm_sep.position = Vector2(10, 54)
	comm_sep.size = Vector2(284, 1)
	comm_sep.color = Color("#46525C")
	comm_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_bg.add_child(comm_sep)
	log_rtl = RichTextLabel.new()
	log_rtl.bbcode_enabled = true
	log_rtl.scroll_following = true
	log_rtl.position = Vector2(10, 58)
	log_rtl.size = Vector2(284, 80)
	log_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_rtl.add_theme_font_size_override("normal_font_size", 10)
	log_rtl.add_theme_font_size_override("bold_font_size", 10)
	log_rtl.add_theme_font_size_override("italics_font_size", 10)
	log_rtl.add_theme_color_override("default_color", Color("#9AA7AD"))
	log_bg.add_child(log_rtl)

	# Comms recall toggle: sits just left of the comm panel, under the top bar
	# (top bar ends y=52, comm panel spans x 960..1264 / y 58..204), so it never
	# overlaps either one.
	comm_btn = _mk_btn("C · COMMS", Vector2(838, 58), Vector2(114, 36), Callable(self, "_toggle_comm_pin"))
	comm_btn.tooltip_text = "Show / hide the comm log (C)"
	ui.add_child(comm_btn)

	# 4. BOTTOM-LEFT SQUAD THUMBS + ACTIVE BUSTER CARD (compact 284 x 208)
	squad_thumbs = []
	squad_thumb_frames = []
	squad_rtls = []
	for i in range(SQUAD.size()):
		var tb := Button.new()
		tb.position = Vector2(16 + i * 54, 498)
		tb.size = Vector2(46, 46)
		tb.flat = true
		tb.focus_mode = Control.FOCUS_NONE
		tb.pressed.connect(Callable(self, "_select_buster_idx").bind(i))
		ui.add_child(tb)
		var pr := TextureRect.new()
		pr.position = Vector2(2, 2)
		pr.size = Vector2(42, 42)
		pr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pr.stretch_mode = TextureRect.STRETCH_SCALE
		pr.texture = _tex(COMM_PORTRAITS.get(String(SQUAD[i]["name"]).to_lower(), ""))
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tb.add_child(pr)
		var pfr := TextureRect.new()
		pfr.position = Vector2.ZERO
		pfr.size = Vector2(46, 46)
		pfr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pfr.stretch_mode = TextureRect.STRETCH_SCALE
		pfr.texture = _tex(UI_DIR + "portrait_frame.png")
		pfr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tb.add_child(pfr)
		squad_thumbs.append(tb)
		squad_thumb_frames.append(pfr)
		# Hidden compatibility RTL so any legacy squad_rtls reference stays safe
		var dummy_rtl := RichTextLabel.new()
		dummy_rtl.visible = false
		tb.add_child(dummy_rtl)
		squad_rtls.append(dummy_rtl)

	squad_card = _mk_panel(Vector2(16, 550), Vector2(288, 158), "panel_selected.png", 24)
	squad_hdr = _mk_label(10, Color("#9AA7AD"))
	squad_hdr.visible = false
	squad_card.add_child(squad_hdr)
	card_portrait = TextureRect.new()
	card_portrait.position = Vector2(14, 14)
	card_portrait.size = Vector2(88, 88)
	card_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card_portrait.stretch_mode = TextureRect.STRETCH_SCALE
	card_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	squad_card.add_child(card_portrait)
	var cfr := TextureRect.new()
	cfr.position = Vector2(11, 11)
	cfr.size = Vector2(94, 94)
	cfr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cfr.stretch_mode = TextureRect.STRETCH_SCALE
	cfr.texture = _tex(UI_DIR + "portrait_frame.png")
	cfr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	squad_card.add_child(cfr)
	var ctape := TextureRect.new()
	ctape.position = Vector2(14, 112)
	ctape.size = Vector2(88, 22)
	ctape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ctape.stretch_mode = TextureRect.STRETCH_SCALE
	ctape.texture = _tex(UI_DIR + "label_tape_blank.png")
	ctape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	squad_card.add_child(ctape)
	card_tape_lbl = Label.new()
	card_tape_lbl.position = Vector2(14, 114)
	card_tape_lbl.size = Vector2(88, 18)
	card_tape_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tls := LabelSettings.new()
	tls.font_size = 11
	tls.font_color = Color("#0B0E11")
	card_tape_lbl.label_settings = tls
	card_tape_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	squad_card.add_child(card_tape_lbl)

	card_name_lbl = _mk_label(15, Color("#EEF2F2"))
	card_name_lbl.position = Vector2(114, 14)
	card_name_lbl.size = Vector2(166, 20)
	squad_card.add_child(card_name_lbl)
	card_role_lbl = _mk_label(10, Color("#9AA7AD"))
	card_role_lbl.position = Vector2(114, 34)
	card_role_lbl.size = Vector2(166, 15)
	squad_card.add_child(card_role_lbl)

	var ap_hdr := _mk_label(11, Color("#9AA7AD"))
	ap_hdr.text = "AP"
	ap_hdr.position = Vector2(114, 58)
	ap_hdr.size = Vector2(24, 18)
	squad_card.add_child(ap_hdr)
	card_ap_pips = []
	for pi in range(2):
		var pip := TextureRect.new()
		pip.position = Vector2(140 + pi * 24, 55)
		pip.size = Vector2(22, 22)
		pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pip.texture = _tex(UI_DIR + "ap_pip_on.png")
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		squad_card.add_child(pip)
		card_ap_pips.append(pip)
	card_ap_lbl = _mk_label(12, Color("#38D6E8"))
	card_ap_lbl.position = Vector2(194, 57)
	card_ap_lbl.size = Vector2(76, 18)
	squad_card.add_child(card_ap_lbl)

	var ht_hdr := _mk_label(10, Color("#9AA7AD"))
	ht_hdr.text = "PACK HEAT"
	ht_hdr.position = Vector2(114, 84)
	ht_hdr.size = Vector2(80, 14)
	squad_card.add_child(ht_hdr)
	card_heat_img = TextureRect.new()
	card_heat_img.position = Vector2(114, 100)
	card_heat_img.size = Vector2(112, 24)
	card_heat_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card_heat_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card_heat_img.texture = _tex(UI_DIR + "pack_heat_0.png")
	card_heat_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	squad_card.add_child(card_heat_img)
	card_heat_lbl = _mk_label(11, Color("#FF8A2A"))
	card_heat_lbl.position = Vector2(232, 103)
	card_heat_lbl.size = Vector2(44, 18)
	squad_card.add_child(card_heat_lbl)

	card_trap_lbl = _mk_label(11, Color("#F2C230"))
	card_trap_lbl.position = Vector2(114, 130)
	card_trap_lbl.size = Vector2(164, 18)
	squad_card.add_child(card_trap_lbl)
	squad_det = card_trap_lbl

	# 5. BOTTOM CENTER-RIGHT: HINT BAR + END TURN + DUNCAN ACTION CARDS
	hint_panel = _mk_panel(Vector2(320, 568), Vector2(444, 28), "panel_normal.png", 12)
	hint_panel.visible = false
	status_label = _mk_label(12, Color("#EEF2F2"))
	_place_lbl(status_label, Vector2(12, 0), Vector2(420, 28), false)
	status_label.clip_text = true
	hint_panel.add_child(status_label)

	end_turn_btn = TextureButton.new()
	end_turn_btn.position = Vector2(1088, 550)
	end_turn_btn.size = Vector2(176, 46)
	end_turn_btn.ignore_texture_size = true
	end_turn_btn.stretch_mode = TextureButton.STRETCH_SCALE
	end_turn_btn.texture_normal = _tex(UI_DIR + "end_turn_button.png")
	end_turn_btn.focus_mode = Control.FOCUS_NONE
	end_turn_btn.pressed.connect(Callable(self, "_do_end_turn"))
	ui.add_child(end_turn_btn)

	# Transparent holder for bar_panel compatibility
	bar_panel = Panel.new()
	bar_panel.position = Vector2(320, 602)
	bar_panel.size = Vector2(944, 106)
	bar_panel.self_modulate = Color(1, 1, 1, 0)
	bar_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bar_panel)

	mode_btns = []
	mode_btn_icons = []
	mode_btn_titles = []
	mode_btn_subs = []
	for i in range(4):
		var bt := _mk_btn("", Vector2(i * 102, 0), Vector2(94, 106), Callable(self, "_on_mode_btn").bind(i + 1))
		bar_panel.add_child(bt)
		var ic := TextureRect.new()
		ic.position = Vector2(28, 13)
		ic.size = Vector2(38, 38)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bt.add_child(ic)
		var tl := _mk_label(12, Color("#EEF2F2"))
		tl.position = Vector2(4, 56)
		tl.size = Vector2(86, 18)
		tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bt.add_child(tl)
		var sl := _mk_label(10, Color("#9AA7AD"))
		sl.position = Vector2(4, 76)
		sl.size = Vector2(86, 18)
		sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bt.add_child(sl)
		mode_btns.append(bt)
		mode_btn_icons.append(ic)
		mode_btn_titles.append(tl)
		mode_btn_subs.append(sl)

	# Compact utility buttons styled with Duncan's button_normal / hover 9-slice
	var utils := [
		["P · SPRING", Vector2(422, 0), Vector2(124, 48), Callable(self, "_do_spring"), "res://assets/comm/comm_trap.png"],
		["V · VENT", Vector2(554, 0), Vector2(114, 48), Callable(self, "_do_vent_btn"), "res://assets/comm/comm_vent.png"],
		["T · TAUNT", Vector2(676, 0), Vector2(114, 48), Callable(self, "_do_taunt_key"), ""],
		["K · PEEK", Vector2(422, 56), Vector2(124, 48), Callable(self, "_do_peek_btn"), ""],
		["TAB · NEXT", Vector2(554, 56), Vector2(114, 48), Callable(self, "_cycle_buster"), "res://assets/comm/comm_squad.png"],
		["H · HELP", Vector2(676, 56), Vector2(114, 48), Callable(self, "_toggle_help"), ""],
	]
	for u in utils:
		var ub := _mk_btn(String(u[0]), u[1], u[2], u[3])
		if String(u[4]) != "":
			var utx: Texture2D = _tex(String(u[4]))
			if utx != null:
				ub.icon = utx
				ub.add_theme_constant_override("icon_max_width", 16)
		bar_panel.add_child(ub)

	# Prop & XCOM tile reach tooltip under cursor
	tip_bg = ColorRect.new()
	tip_bg.color = Color(0.06, 0.08, 0.11, 0.94)
	tip_bg.size = Vector2(160, 24)
	tip_bg.visible = false
	tip_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(tip_bg)
	tip_label = _mk_label(11, Color("#F2C230"))
	tip_label.visible = false
	ui.add_child(tip_label)

	# Help overlay
	help_box = _mk_panel(Vector2(220, 120), Vector2(840, 440), "panel_normal.png", 28)
	help_box.visible = false
	var hh := _mk_label(15, Color("#F2C230"))
	hh.text = "SEDGEWICK BALLROOM — FIELD MANUAL  (H to close)"
	hh.position = Vector2(24, 16)
	help_box.add_child(hh)
	help_rtl = RichTextLabel.new()
	help_rtl.bbcode_enabled = true
	help_rtl.position = Vector2(24, 48)
	help_rtl.size = Vector2(792, 370)
	help_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_rtl.add_theme_font_size_override("normal_font_size", 13)
	help_rtl.add_theme_font_size_override("bold_font_size", 13)
	help_rtl.add_theme_color_override("default_color", Color("#EEF2F2"))
	help_rtl.text = "[b]HUNT[/b]  1 Move (4 steps per AP) · 2 PKE Scan (range 3, clear sight) · 3 Inspect a prop (gold tiles; stand adjacent) · 4 Observe (range 4, quiet, spends remaining turn)\n\n[b]COMBAT[/b]  1 Move · 2 Stream (range 7, clear line; drains 25, +5 weakness, +5 Ray, +10 crossed streams; drags under 50%) · 3 Scan (locks weakness) · 4 Deploy trap (clear tile next to buster)\n\n[b]KEYS[/b]  Tab cycle buster · E end turn · P spring trap · V vent pack heat · T Peter's taunt · Scroll zoom · Q/W orbit · K peek · L lighting presets · C comm log · M mute · H help · R restart · F8 Firehouse HQ"
	help_box.add_child(help_rtl)

	# Invoice / defeat overlay
	overlay_dim = ColorRect.new()
	overlay_dim.color = Color(0, 0, 0, 0.72)
	overlay_dim.size = Vector2(1280, 720)
	overlay_dim.visible = false
	overlay_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(overlay_dim)
	overlay_panel = PanelContainer.new()
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color("#F6EED8")
	osb.set_corner_radius_all(4)
	osb.border_width_top = 3
	osb.border_width_bottom = 3
	osb.border_width_left = 3
	osb.border_width_right = 3
	osb.border_color = Color("#967D55")
	osb.content_margin_left = 26
	osb.content_margin_right = 26
	osb.content_margin_top = 20
	osb.content_margin_bottom = 20
	overlay_panel.add_theme_stylebox_override("panel", osb)
	overlay_panel.position = Vector2(360, 120)
	overlay_panel.size = Vector2(560, 480)
	overlay_panel.visible = false
	overlay_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(overlay_panel)
	overlay_rtl = RichTextLabel.new()
	overlay_rtl.bbcode_enabled = true
	overlay_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_rtl.add_theme_font_size_override("normal_font_size", 14)
	overlay_rtl.add_theme_font_size_override("bold_font_size", 14)
	overlay_rtl.add_theme_color_override("default_color", Color("#1C1A18"))
	overlay_panel.add_child(overlay_rtl)

func _comm_of(bb: String) -> Dictionary:
	var name := ""
	var rest := bb
	var i := bb.find("[b]")
	if i >= 0:
		var j := bb.find("[/b]", i)
		if j > i:
			name = bb.substr(i + 3, j - i - 3)
			rest = bb.substr(j + 4)
	if name == "":
		var k := bb.find(": ")
		if k > 0:
			var head := bb.substr(0, k)
			var st := 0
			while st < head.length() and head.unicode_at(st) > 122:
				st += 1
			name = head.substr(st).strip_edges()
			rest = bb.substr(k + 2)
	if name == "" or name == "The" or name == "It":
		name = "SEDGEWICK"
	var col: Color = COMM_FALLBACK
	var low := name.to_lower()
	if COMM_COLORS.has(low):
		col = COMM_COLORS[low]
		name = low.capitalize()
	return {"name": name, "rest": rest, "col": col}

func _show_comm() -> void:
	if _comm_fade != null:
		_comm_fade.kill()
		_comm_fade = null
	log_bg.visible = true
	log_bg.modulate.a = 1.0
	if comm_pinned:
		return   # pinned open: never auto-fade
	_comm_fade = create_tween()
	_comm_fade.tween_interval(3.0)
	_comm_fade.tween_property(log_bg, "modulate:a", 0.0, 0.5)
	_comm_fade.tween_callback(func() -> void: log_bg.visible = false)

func _toggle_comm_pin() -> void:
	comm_pinned = not comm_pinned
	if _comm_fade != null:
		_comm_fade.kill()
		_comm_fade = null
	if comm_pinned:
		log_bg.visible = true
		log_bg.modulate.a = 1.0
		# Let the mouse wheel scroll back through past reports while pinned.
		log_bg.mouse_filter = Control.MOUSE_FILTER_STOP
		log_rtl.mouse_filter = Control.MOUSE_FILTER_STOP
	else:
		log_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		log_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_comm_fade = create_tween()
		_comm_fade.tween_property(log_bg, "modulate:a", 0.0, 0.35)
		_comm_fade.tween_callback(func() -> void: log_bg.visible = false)
	_refresh_comm_btn()

func _refresh_comm_btn() -> void:
	if comm_btn == null:
		return
	comm_btn.text = "C · HIDE" if comm_pinned else "C · COMMS"
	var sb: StyleBox = _sb_btn("button_selected.png" if comm_pinned else "button_normal.png")
	comm_btn.add_theme_stylebox_override("normal", sb)
	comm_btn.add_theme_stylebox_override("hover", _sb_btn("button_selected.png" if comm_pinned else "button_hover.png"))
	comm_btn.add_theme_color_override("font_color", Color("#38D6E8") if comm_pinned else Color("#EEF2F2"))

func log_clear() -> void:
	log_rtl.clear()
	comm_name.text = ""
	comm_latest.clear()
	comm_chip.color = COMM_FALLBACK
	comm_letter.text = ""
	comm_letter.visible = true
	comm_art.visible = false

func log_line(bb: String) -> void:
	_show_comm()
	var c := _comm_of(bb)
	var ptex: Texture2D = _tex(COMM_PORTRAITS.get(String(c.name).to_lower(), ""))
	comm_art.visible = ptex != null
	if ptex != null:
		comm_art.texture = ptex
	comm_letter.visible = ptex == null
	comm_chip.color = c.col
	comm_letter.text = c.name.substr(0, 1).to_upper()
	comm_name.text = c.name.to_upper()
	comm_latest.clear()
	comm_latest.append_text(c.rest)
	log_rtl.append_text(bb + "\n")

func set_status(s: String) -> void:
	if s.length() > 90:
		log_line(s)
		return
	status_label.text = s
	status_ttl = 4.0
	status_label.modulate.a = 1.0
	if hint_panel != null:
		hint_panel.visible = s.strip_edges() != ""
		hint_panel.modulate.a = 1.0

func _toggle_help() -> void:
	help_box.visible = not help_box.visible

func refresh_hud() -> void:
	_refresh_overlays()
	var rd: int = G.hunt.round if G.mode == "hunt" else G.round
	squad_hdr.text = "SQUAD · ROUND %d" % rd
	top_turn_lbl.text = "TURN  %d" % rd
	var inv := compute_invoice()
	top_funds_lbl.text = "INVOICE  $%d" % maxi(0, 5000 - int(inv.damage))

	# Mode buttons (Duncan button_normal / button_selected 9-slice + cyan selection discipline)
	var keys: Array = ["move", "scan", "inspect", "observe"] if G.mode == "hunt" else ["move", "stream", "scan", "trap"]
	var titles: Array = ["MOVE", "SCAN", "INSPECT", "OBSERVE"] if G.mode == "hunt" else ["MOVE", "STREAM", "SCAN", "TRAP"]
	var midx: int = keys.find(G.mode_action)
	var selb: Dictionary = _sel()
	var sb_norm := _sb_btn("button_normal.png")
	var sb_sel := _sb_btn("button_selected.png")
	for i in range(4):
		var k := String(keys[i])
		var cnt: int = _tile_list(_tiles_for(selb, k)).size()
		var is_sel: bool = (i == midx)
		mode_btns[i].add_theme_stylebox_override("normal", sb_sel if is_sel else sb_norm)
		var itex: Texture2D = _tex(MODE_ICONS.get(k, ""))
		if itex != null:
			mode_btn_icons[i].texture = itex
			mode_btn_icons[i].modulate = Color("#38D6E8") if is_sel else Color("#EEF2F2")
		mode_btn_titles[i].text = titles[i]
		mode_btn_titles[i].label_settings.font_color = Color("#38D6E8") if is_sel else Color("#EEF2F2")
		mode_btn_subs[i].text = "[%d] · %d tiles" % [i + 1, cnt]
		mode_btn_subs[i].label_settings.font_color = Color("#F2C230") if cnt > 0 else Color("#9AA7AD")

	# Squad thumbs highlight
	for i in range(SQUAD.size()):
		var is_cur: bool = (i == G.sel)
		squad_thumb_frames[i].modulate = Color("#38D6E8") if is_cur else Color(0.55, 0.62, 0.68, 0.75)
		squad_thumbs[i].modulate = Color.WHITE if is_cur else Color(0.75, 0.78, 0.82, 0.9)

	# Active Ghostbuster card (Duncan panel_selected + portrait_frame + AP pips + pack_heat_0..3)
	var bn := String(selb.name)
	card_portrait.texture = _tex(COMM_PORTRAITS.get(bn.to_lower(), ""))
	card_tape_lbl.text = String(BUSTER_LAST_NAMES.get(bn, bn.to_upper()))
	card_name_lbl.text = String(BUSTER_FULL_NAMES.get(bn, bn.to_upper()))
	card_role_lbl.text = String(selb.role).to_upper()
	for pi in range(2):
		card_ap_pips[pi].texture = _tex(UI_DIR + ("ap_pip_on.png" if pi < int(selb.ap) else "ap_pip_off.png"))
	card_ap_lbl.text = "%d / 2" % int(selb.ap)
	var h_clamped: int = clampi(int(selb.heat), 0, 3)
	card_heat_img.texture = _tex(UI_DIR + "pack_heat_%d.png" % h_clamped)
	card_heat_lbl.text = "%d / 3" % h_clamped
	var trap_str := "TRAPS: %d" % int(selb.traps)
	if selb.slimed:
		trap_str += "  ·  SLIMED"
	card_trap_lbl.text = trap_str

	# Top bar PKE / Disturbance / Slimer meter
	if G.mode == "hunt":
		var ck: int = G.hunt.clock
		var dist_file := "disturbance_quiet.png"
		var dist_word := "QUIET"
		var dist_col := Color("#7ED957")
		if ck >= 70:
			dist_file = "disturbance_activity.png"
			dist_word = "ACTIVITY"
			dist_col = Color("#D7261E")
		elif ck >= 40:
			dist_file = "disturbance_unease.png"
			dist_word = "UNEASE"
			dist_col = Color("#F2C230")
		top_dist_icon.texture = _tex(UI_DIR + dist_file)
		top_dist_lbl.text = dist_word
		top_dist_lbl.label_settings.font_color = dist_col
		clock_lbl.text = "PKE  %d / 100" % ck
		clock_sub.text = "HUNT PHASE"
		clock_fill.size.x = 138.0 * float(ck) / 100.0
		clock_fill.color = dist_col
	elif G.mode == "combat":
		top_dist_icon.texture = _tex(UI_DIR + "disturbance_activity.png")
		top_dist_lbl.text = "COMBAT"
		top_dist_lbl.label_settings.font_color = Color("#D7261E")
		clock_lbl.text = "SLIMER  %d%%" % int(G.ghost.stam)
		clock_sub.text = "SPRING UNDER 50%"
		clock_fill.size.x = 138.0 * float(G.ghost.stam) / 100.0
		clock_fill.color = Color("#7ED957") if G.ghost.stam > 50 else (Color("#F2C230") if G.ghost.stam > 25 else Color("#D7261E"))
	else:
		clock_lbl.text = "CASE CLOSED" if G.ghost.caught else "BALLROOM LOST"
		clock_sub.text = ""
		clock_fill.size.x = 0.0

	# Compact objective banner text
	var o1 := "■" if G.hunt.scans > 0 else "□"
	var o2 := "■" if G.hunt.inspects > 0 else "□"
	var o3 := "■" if (G.hunt.intel or G.ghost.revealed) else "□"
	if G.mode == "hunt":
		mission_rtl.text = "%s Scan PKE  ·  %s Inspect props  ·  %s Locate entity  [color=#9AA7AD](%d/5)[/color]" % [o1, o2, o3, inv.evidence]
	else:
		mission_rtl.text = "Wrangle Slimer under 50%%, deploy a Ghost Trap, and spring it!  [color=#F2C230](Damage $%d)[/color]" % int(inv.damage)

func _tiles_for(b: Dictionary, key: String) -> Dictionary:
	# the per-action reachable tile set for one buster; shared by the floor
	# highlight and the count readout on the action buttons (the prototype's
	# tile-availability readout, back by Steve's Dec 21 ask)
	var tiles: Dictionary = {}
	inspect_near_last = {}
	if key == "move":
		# the guide shows the WHOLE 4-step reachable set, matching what a move
		# click can actually reach (bfs_path is 4-connected; diagonals ride in
		# as 2-step paths). The old paint was only the 8 nearest tiles.
		for x2 in range(W):
			for y2 in range(H):
				if x2 == b.x and y2 == b.y:
					continue
				if not _walkable(x2, y2, b.name):
					continue
				var pth := bfs_path({"x": b.x, "y": b.y}, {"x": x2, "y": y2}, 4, b.name)
				if not pth.is_empty() and pth.size() <= 4:
					tiles[str(x2) + "," + str(y2)] = true
	elif key == "scan":
		if G.mode == "combat" and G.ghost.revealed and tdist(b, G.ghost) <= 3 and los(b, G.ghost):
			tiles[str(G.ghost.x) + "," + str(G.ghost.y)] = true
		for t in _scan_tiles(b):
			tiles[t] = true
	elif key == "inspect":
		for f in G.furn:
			for t in f.tiles:
				tiles[str(t[0]) + "," + str(t[1])] = true
		for d in DIR8:
			var nx: int = b.x + d[0]
			var ny: int = b.y + d[1]
			if not furn_at(nx, ny).is_empty():
				inspect_near_last[str(nx) + "," + str(ny)] = true
	elif key == "observe":
		for t in _observe_tiles(b):
			tiles[t] = true
	elif key == "stream":
		if G.ghost.revealed and tdist(b, G.ghost) <= STREAM_RANGE and los(b, G.ghost):
			tiles[str(G.ghost.x) + "," + str(G.ghost.y)] = true
	elif key == "trap":
		for d in DIR4:
			var nx2: int = b.x + d[0]
			var ny2: int = b.y + d[1]
			if _walkable(nx2, ny2, b.name):
				tiles[str(nx2) + "," + str(ny2)] = true
	return tiles

func _refresh_overlays() -> void:
	for q in overlay_pool:
		q.visible = false
	if G.mode == "over" or G.mode_action == "":
		return
	var b: Dictionary = _sel()
	var tiles: Dictionary = _tiles_for(b, G.mode_action)
	var inspect_near: Dictionary = inspect_near_last
	for t in _tile_list(tiles):
		var idx: int = t.y * W + t.x
		var q2: MeshInstance3D = overlay_pool[idx]
		q2.position = tile_world(t.x, t.y) + Vector3(0, 0.008, 0)
		q2.visible = true
		var key := str(t.x) + "," + str(t.y)
		# Distinct XCOM tactical colors per mode, cleanly visible on the moody ballroom floor
		var col := Color(0.24, 0.72, 1.0, 0.48)
		if G.mode_action == "scan":
			col = Color(0.25, 0.95, 0.48, 0.42)
		elif G.mode_action == "inspect":
			col = Color(0.98, 0.76, 0.22, 0.62) if inspect_near.has(key) else Color(0.92, 0.70, 0.22, 0.26)
		elif G.mode_action == "observe":
			col = Color(0.32, 0.88, 0.78, 0.40)
		elif G.mode_action == "stream":
			col = Color(1.0, 0.42, 0.18, 0.64)
		elif G.mode_action == "trap":
			col = Color(1.0, 0.78, 0.15, 0.60)
		(q2.material_override as StandardMaterial3D).albedo_color = col

func _scan_tiles(b: Dictionary) -> Array:
	var out: Array = []
	for dx in range(-3, 4):
		for dy in range(-3, 4):
			var nx: int = b.x + dx
			var ny: int = b.y + dy
			if nx < 0 or ny < 0 or nx >= W or ny >= H:
				continue
			if tdist({"x": b.x, "y": b.y}, {"x": nx, "y": ny}) > 3:
				continue
			if not los({"x": b.x, "y": b.y}, {"x": nx, "y": ny}):
				continue
			out.append(str(nx) + "," + str(ny))
	return out

func _observe_tiles(b: Dictionary) -> Array:
	var out: Array = []
	for dx in range(-4, 5):
		for dy in range(-4, 5):
			var nx: int = b.x + dx
			var ny: int = b.y + dy
			if nx < 0 or ny < 0 or nx >= W or ny >= H:
				continue
			if tdist({"x": b.x, "y": b.y}, {"x": nx, "y": ny}) > 4:
				continue
			if not los({"x": b.x, "y": b.y}, {"x": nx, "y": ny}):
				continue
			out.append(str(nx) + "," + str(ny))
	return out

func _tile_list(tiles: Dictionary) -> Array:
	var out: Array = []
	for k in tiles:
		var pp: PackedStringArray = str(k).split(",")
		out.append({"x": int(pp[0]), "y": int(pp[1])})
	return out

# ---------------------------------------------------------------- visuals
func _clear_decals() -> void:
	decal_used = 0
	for q in decal_pool:
		q.visible = false
	seep_decal.visible = false
	peek_decal.visible = false

func _add_decal(tile: Dictionary, col: Color) -> void:
	var q: MeshInstance3D = decal_pool[decal_used % decal_pool.size()]
	decal_used += 1
	var w := tile_world(tile.x, tile.y)
	q.position = w + Vector3(0, 0.006, 0)
	q.rotation.y = rng.randf_range(0, TAU)
	(q.material_override as StandardMaterial3D).albedo_color = col
	q.visible = true

func _add_trap_visual(tile: Dictionary, owner_bi: int = 0) -> void:
	var holder := Node3D.new()
	holder.name = "DeployedTrap_%d_%d" % [tile.x, tile.y]
	holder.set_meta("tile_x", tile.x)
	holder.set_meta("tile_y", tile.y)
	root.add_child(holder)
	var trap_pos := tile_world(tile.x, tile.y) + Vector3(0, 0.005, 0)
	var tps: PackedScene = load("res://models/ghost_trap.glb")
	var trap_node: Node3D = tps.instantiate() if tps != null else Node3D.new()
	trap_node.name = "TrapMesh"
	trap_node.position = trap_pos
	trap_node.scale = Vector3.ONE * 1.15
	holder.add_child(trap_node)
	holder.set_meta("trap_node", trap_node)
	# Glowing ecto-capture light cone (hidden until trap is sprung)
	var cone_origin := UalRetarget._find_socket(trap_node, "light_cone_origin")
	var cone := MeshInstance3D.new()
	cone.name = "CaptureCone"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 0.08
	cm.height = 1.65
	cone.mesh = cm
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cmat.albedo_color = Color(0.45, 0.95, 1.0, 0.55)
	cone.material_override = cmat
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone.position = (cone_origin.global_position if cone_origin != null else trap_pos) + Vector3(0, 0.82, 0)
	cone.visible = false
	holder.add_child(cone)
	holder.set_meta("capture_cone", cone)
	var clight := OmniLight3D.new()
	clight.light_color = Color(0.45, 0.92, 1.0)
	clight.light_energy = 0.0
	clight.omni_range = 4.5
	clight.shadow_enabled = false
	clight.position = trap_pos + Vector3(0, 0.35, 0)
	holder.add_child(clight)
	holder.set_meta("capture_light", clight)
	# Trap pedal beside the deploying buster's foot + dynamic cable to trap
	var pedal_pos := trap_pos + Vector3(0.32, 0.0, 0.32)
	if G.has("busters") and owner_bi >= 0 and owner_bi < G.busters.size():
		var ob: Dictionary = G.busters[owner_bi]
		pedal_pos = tile_world(ob.x, ob.y) + Vector3(0.18, 0.005, 0.14)
	var pps: PackedScene = load("res://models/trap_pedal.glb")
	if pps != null:
		var pedal: Node3D = pps.instantiate()
		pedal.name = "TrapPedal"
		pedal.position = pedal_pos
		pedal.scale = Vector3.ONE * 1.35
		holder.add_child(pedal)
		pedal.look_at(Vector3(trap_pos.x, pedal_pos.y, trap_pos.z), Vector3.UP)
		holder.set_meta("pedal_node", pedal)
		# Dynamic floor cable connecting trap to pedal
		var cable := MeshInstance3D.new()
		var span := trap_pos.distance_to(pedal_pos)
		if span > 0.05:
			var bm := BoxMesh.new()
			bm.size = Vector3(0.018, 0.012, span)
			cable.mesh = bm
			var kmat := StandardMaterial3D.new()
			kmat.albedo_color = Color(0.08, 0.08, 0.09)
			kmat.roughness = 0.7
			cable.material_override = kmat
			cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(cable)
			cable.global_position = (trap_pos + pedal_pos) * 0.5 + Vector3(0, 0.012, 0)
			cable.look_at(Vector3(trap_pos.x, cable.global_position.y, trap_pos.z), Vector3.UP)
	var cone_world: Vector3 = cone_origin.global_position if cone_origin != null else trap_pos + Vector3(0, 0.12, 0)
	ParanormalVfx.upgrade_trap(holder, trap_node, cone_world)
	trap_visuals.append(holder)

func _anim_spring_trap(e: Dictionary, gen0: int) -> void:
	var tx: int = int(e.tile.x)
	var ty: int = int(e.tile.y)
	var caught: bool = bool(e.get("caught", false))
	var holder: Node3D = null
	for h in trap_visuals:
		if h is Node3D and int(h.get_meta("tile_x", -1)) == tx and int(h.get_meta("tile_y", -1)) == ty:
			holder = h
			break
	if holder != null:
		var pedal: Node3D = holder.get_meta("pedal_node", null)
		if pedal != null:
			var hinge := UalRetarget._find_socket(pedal, "tread_hinge")
			if hinge != null:
				hinge.rotation.x = deg_to_rad(-18.0)
		var tnode: Node3D = holder.get_meta("trap_node", null)
		if tnode != null:
			var tap: AnimationPlayer = root._find_anim(tnode)
			if tap and tap.has_animation("Trap_Open_Close"):
				tap.play("Trap_Open_Close")
		ParanormalVfx.trap_set_state(holder, "sprung")
		ParanormalVfx.trap_burst(holder)
	if caught:
		_play_slimer_clip("Trapped")
		var gnode: Node3D = root.slimer
		var start_p := gnode.global_position
		var end_p := tile_world(tx, ty) + Vector3(0, 0.08, 0)
		var base_s := gnode.scale
		var t := 0.0
		while t < 1.0:
			var dt: float = get_process_delta_time()
			t += dt / 0.85
			var u := minf(t, 1.0)
			gnode.global_position = start_p.lerp(end_p, u * u)
			gnode.scale = base_s * (1.0 - 0.85 * u)
			await get_tree().process_frame
			if gen != gen0:
				return
		gnode.visible = false
		gnode.scale = Vector3.ONE * root.SLIMER_SCALE
	else:
		_play_slimer_clip("Hit")
		await get_tree().create_timer(0.65).timeout
		if gen != gen0:
			return
	if holder != null:
		if caught:
			ParanormalVfx.trap_burst(holder)
			ParanormalVfx.trap_set_state(holder, "spent")
		else:
			ParanormalVfx.trap_set_state(holder, "armed")

func _refresh_traps() -> void:
	for g in trap_visuals:
		g.queue_free()
	trap_visuals.clear()
	if not G.has("traps"):
		return
	for t in G.traps:
		_add_trap_visual({"x": t.x, "y": t.y}, int(t.get("owner_bi", 0)))

func _refresh_traces() -> void:
	if not G.has("hunt"):
		return
	var h: Dictionary = G.hunt
	# seep haze: centered on the real hide spot (the relocation trail is honest, the seep follows him)
	if h.has("hide") and not h.hide.is_empty():
		var hw := tile_world(h.hide.x, h.hide.y)
		seep_decal.position = hw + Vector3(0, 0.004, 0)
		(seep_decal.material_override as StandardMaterial3D).albedo_color = Color(0.55, 0.85, 0.9, 0.16)
		seep_decal.visible = true
	for i in range(48):
		decal_pool[i].visible = i < decal_used
	var k := 0
	for tr in h.traces:
		if k >= decal_pool.size():
			break
		var q: MeshInstance3D = decal_pool[k]
		k += 1
		var w := tile_world(tr.x, tr.y)
		q.position = w + Vector3(0, 0.007, 0)
		q.rotation.y = 0.0
		(q.material_override as StandardMaterial3D).albedo_color = Color(0.25, 0.55, 0.22, 0.5)
		q.visible = true

func _refresh_peek() -> void:
	peek_decal.visible = peek_on and not G.ghost.revealed
	if peek_on:
		var w := tile_world(G.hunt.hide.x, G.hunt.hide.y)
		peek_decal.position = w + Vector3(0, 0.005, 0)
		(peek_decal.material_override as StandardMaterial3D).albedo_color = Color(0.9, 0.2, 0.5, 0.35)
		log_line("👁️ [i]peek[/i] — dev only: it's under the %s." % (furn_at(G.hunt.hide.x, G.hunt.hide.y).get("label", "prop")))

# ---------------------------------------------------------------- overlays
func _fmt(n: int) -> String:
	var neg := n < 0
	var s := str(absi(n))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "," + out
	return ("-$" if neg else "$") + out

func _show_invoice() -> void:
	var inv := compute_invoice()
	var best := _read_best()
	if inv.total > best:
		_write_best(inv.total)
	var rows := ""
	rows += "[b]GHOSTBUSTERS[/b]\n"
	rows += "1230½ Goodwine Circle · New York, NY\n"
	rows += "CLIENT: Sedgewick Hotel — ballroom job\n"
	rows += "--------------------------------------\n"
	rows += "Paranormal elimination, Class V free-roamer .... %s\n" % _fmt(inv.fee)
	if inv.taunt > 0:
		rows += "Peter's people-skills premium .... +%s\n" % _fmt_num(inv.taunt)
	if inv.clean > 0:
		rows += "Zero-damage bonus .... +%s\n" % _fmt_num(inv.clean)
	for bill in G.bills:
		rows += "%s .... −%s\n" % [bill.label, _fmt_num(bill.amt)]
	rows += "Firehouse overhead (Janine's billing hours) .... −%s\n" % _fmt_num(OVERHEAD)
	rows += "Party pony, returned unslimed .... $0 (good news)\n"
	if inv.total > best:
		rows += "[color=#7a5a20]NEW BEST PAYDAY[/color]\n"
	rows += "\n[b]TOTAL (payday) .... %s[/b]\n" % _fmt(inv.total)
	var quip := ""
	if inv.damage > 800:
		quip = "Egon: \"The structural report will not be kind.\""
	elif inv.damage > 0:
		quip = "Winston: \"The hotel's lawyers are already dialing.\""
	else:
		quip = "Peter: \"Not a scratch. Put THAT on the brochure.\""
	rows += "\n%s\n" % quip
	rows += "City PKE 10% → 17%. Success makes it worse.\n\n"
	rows += "[b]JANINE'S DEBRIEF — FOR THE FILE[/b]\n"
	for d in G.debrief:
		var col := "#7a5a20"
		if d.tag == "witnessed":
			col = "#4a6a9a"
		elif d.tag == "reconstructed":
			col = "#6a5a8a"
		rows += "[color=%s]■ %s[/color]\n" % [col, d.text]
	rows += "\n[color=#555]Witnessed = seen live · Reconstructed = evidence after the fact · Confirmed = on the record[/color]\n"
	rows += "\n[b]R — run it back.[/b]"
	log_line("🧾 [b]Invoice is out. Total: %s.[/b] %s" % [_fmt(inv.total), quip])
	overlay_rtl.text = rows
	overlay_dim.visible = true
	overlay_panel.visible = true
	set_status("Invoice delivered. R to run it back.")

func _fmt_num(n: int) -> String:
	return _fmt(absi(n)).substr(1)

func _read_best() -> int:
	var path := "user://sedgewick_best.txt"
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f:
			var s := f.get_line()
			if s.is_valid_int():
				return int(s)
	return 0

func _write_best(v: int) -> void:
	var f := FileAccess.open("user://sedgewick_best.txt", FileAccess.WRITE)
	if f:
		f.store_line(str(v))

func _show_fail() -> void:
	log_line("💀 [b]The whole squad got slimed.[/b] The party's upstairs is still going. So is he.")
	overlay_rtl.text = "[b]THE BALLROOM WON.[/b]\n\nEvery last one of you is dripping. Slimer does a lap of honor around the chandelier and vanishes into the banquet hall.\n\nThe client will hear about this. Janine will make sure of it.\n\n[b]R — run it back.[/b]"
	overlay_dim.visible = true
	overlay_panel.visible = true
	set_status("Slimed into next week. R to run it back.")

func _restart() -> void:
	gen += 1
	overlay_dim.visible = false
	overlay_panel.visible = false
	help_box.visible = false
	_clear_decals()
	_refresh_traps()
	beam_a.visible = false
	beam_b.visible = false
	_vfx_hide_all_beams()
	if audio != null:
		audio.reset()
	root.slimer.visible = false
	if root.slimer_shadow:
		root.slimer_shadow.visible = false
	_reset_game()
	zoom_factor = START_ZOOM
	orbit_yaw = 0.0
	cam.global_transform = _apply_camera_dressing(cam_fit_tf) if cam_dressed else cam_fit_tf
	root._place_backdrop(cam)
	busy = false

# ---------------------------------------------------------------- paranormal VFX tick
# ---------------------------------------------------------------- paranormal audio
func _audio_setup() -> void:
	if audio != null and is_instance_valid(audio):
		return
	audio = ParanormalAudio.new()
	audio.name = "ParanormalAudio"
	add_child(audio)


func _audio_stop_streams() -> void:
	if audio != null:
		audio.stop_all_streams()


# Scan pose -> PKE tier from the reading that follows it in the same event
# list (float word + status text). Taunt pose -> Slimer's short bark.
func _audio_pose(e: Dictionary, ev: Array, ei: int) -> void:
	if audio == null:
		return
	var action := String(e.get("action", ""))
	if action == "taunt":
		audio.play_slimer("taunt", -2.0)
		return
	if action != "scan":
		return
	var word := ""
	var text := ""
	for j in range(ei + 1, ev.size()):
		var f: Dictionary = ev[j]
		if f.kind == "pose":
			break
		if f.kind == "float" and word == "":
			word = String(f.text)
		elif f.kind == "status" and text == "":
			text = String(f.text)
	var tier := "low"
	if word == "WEAKNESS":
		tier = "full"          # combat scan of Slimer up close
	elif word == "ACTIVE":
		if text.contains("very close"):
			tier = "full"
		elif text.contains("faint"):
			tier = "high"
		else:
			tier = "mid"          # on the meter's edge
	elif word == "RESIDUAL":
		tier = "low"
	audio.play_pke(tier)


func _vfx_tick(dt: float) -> void:
	vfx_time += dt
	if not G.has("busters"):
		return
	for bi in range(G.busters.size()):
		var b: Dictionary = G.busters[bi]
		var n: Node3D = b.node
		if n == null or not is_instance_valid(n):
			continue
		var streaming: bool = bool(n.get_meta("vfx_streaming", false))
		var aiming := false
		var ap: AnimationPlayer = b.get("anim")
		if ap != null and String(ap.current_animation) in ["Aim", "ual/Pistol_Aim_Neutral"]:
			aiming = true
		ParanormalVfx.update_equipment(n, vfx_time + float(bi) * 0.37, float(b.get("heat", 0)), streaming, aiming)
		var prox := 0.0
		if G.has("ghost") and bool(G.ghost.get("revealed", false)):
			var d := float(tdist(b, G.ghost))
			prox = clampf(1.0 - d / 8.0, 0.0, 1.0)
		ParanormalVfx.update_pke(n, vfx_time, prox)
	for h in trap_visuals:
		if h is Node3D:
			ParanormalVfx.trap_tick(h, dt)
