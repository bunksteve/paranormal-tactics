extends Node3D
# =====================================================================
# BALLROOM HOTSPOT & FLOOR PROPS (Duncan's ballroom-props-bundle, Dec 22)
# Jon's playtest note: the hunt hotspots were blank floor squares that only
# showed a hover label. Every hotspot in slice_play.FURN_ITEMS now carries
# its real 3D prop, centred on the hotspot tile(s) and fitted to the
# hotspot footprint, so hovering "buffet table" shows an actual buffet.
# The parquet outside the 12x10 tactical board and the carpet perimeter get
# tasteful dressing (overturned table, carts, stacked chairs, palms).
# Props are authored at the ballroom's own scale (1 unit ~ 1 m, table tops
# ~0.75, busters ~1.7), floor-centre origin, front +Z.
# =====================================================================

const DIR := "res://models/ballroom_props/"

# Tactical grid, mirrored from slice_play.gd (tile_world)
const TILE_W := 0.9
const TILE_D := 0.48
const Z_BACK := -2.6

# Hotspot props. tiles = the hotspot tiles (slice_play FURN_ITEMS); the prop
# is centred on their middle. fit = max footprint (x, z) in world units the
# prop may occupy; max_s caps the uniform scale.
const HOTSPOTS := [
	{"name": "Hotspot_RoundTable_1_2", "model": "banquet_table_round", "tiles": [[1, 2]], "fit": Vector2(0.98, 0.98), "max_s": 1.0, "yaw": 0.0},
	{"name": "Hotspot_RoundTable_1_5", "model": "banquet_table_round", "tiles": [[1, 5]], "fit": Vector2(0.98, 0.98), "max_s": 1.0, "yaw": 60.0},
	{"name": "Hotspot_RoundTable_2_7", "model": "banquet_table_round", "tiles": [[2, 7]], "fit": Vector2(0.98, 0.98), "max_s": 1.0, "yaw": 120.0},
	{"name": "Hotspot_RoundTable_9_2", "model": "banquet_table_round", "tiles": [[9, 2]], "fit": Vector2(0.98, 0.98), "max_s": 1.0, "yaw": 30.0},
	{"name": "Hotspot_RoundTable_10_5", "model": "banquet_table_round", "tiles": [[10, 5]], "fit": Vector2(0.98, 0.98), "max_s": 1.0, "yaw": 90.0},
	{"name": "Hotspot_RoundTable_9_7", "model": "banquet_table_round", "tiles": [[9, 7]], "fit": Vector2(0.98, 0.98), "max_s": 1.0, "yaw": 150.0},
	# buffet: 3 tiles wide (2.7) along X, 1 tile deep. Stretching one ~1.0-wide
	# model 2.7x smeared the dishes and trays, so the hotspot carries TWO
	# buffet tables side by side, each scaled uniformly (pair_s), centred on
	# the middle tile under a Hotspot_Buffet holder.
	{"name": "Hotspot_Buffet", "model": "buffet_table", "tiles": [[6, 1], [7, 1], [8, 1]], "fit": Vector2(2.62, 0.62), "max_s": 1.0, "yaw": 0.0, "pair_s": 1.32},
	{"name": "Hotspot_Palm_1_3", "model": "potted_palm", "tiles": [[1, 3]], "fit": Vector2(0.98, 0.98), "max_s": 1.0, "yaw": 0.0},
	{"name": "Hotspot_Palm_10_3", "model": "potted_palm", "tiles": [[10, 3]], "fit": Vector2(0.98, 0.98), "max_s": 1.0, "yaw": 140.0},
	{"name": "Hotspot_Palm_2_8", "model": "potted_palm", "tiles": [[2, 8]], "fit": Vector2(0.98, 0.98), "max_s": 1.0, "yaw": 70.0},
	{"name": "Hotspot_Palm_9_8", "model": "potted_palm", "tiles": [[9, 8]], "fit": Vector2(0.98, 0.98), "max_s": 1.0, "yaw": 210.0},
]

# Floor / perimeter dressing: world positions OFF the 12x10 tactical board
# (board spans x -5.4..5.4, z -2.84..1.96), so nothing decorative ever sits
# on a walkable tactical tile. Duncan's grand_piano is deliberately NOT
# staged: the stage already has its own built-in grand piano and bench.
# s = uniform scale, y = floor height (stage).
const DRESSING := [
	{"name": "Dress_OverturnedTable", "model": "banquet_table_overturned", "pos": Vector3(-3.75, 0.0, -3.62), "yaw": 12.0, "s": 1.0},
	{"name": "Dress_StackedChairs", "model": "stacked_chairs", "pos": Vector3(-1.55, 0.0, -3.78), "yaw": 0.0, "s": 1.0},
	{"name": "Dress_RoomServiceCart", "model": "room_service_cart", "pos": Vector3(2.55, 0.0, -3.62), "yaw": 180.0, "s": 1.0},
	{"name": "Dress_BarCart", "model": "bar_cart", "pos": Vector3(6.05, 0.0, -3.25), "yaw": -90.0, "s": 1.0},
	{"name": "Dress_WeddingCakeCart", "model": "wedding_cake_cart", "pos": Vector3(6.25, 0.0, 3.95), "yaw": -90.0, "s": 1.0},
	{"name": "Dress_PalmBackLeft", "model": "potted_palm", "pos": Vector3(-4.35, 0.0, -3.95), "yaw": 40.0, "s": 1.0},
	{"name": "Dress_PalmBackRight", "model": "potted_palm", "pos": Vector3(5.05, 0.0, -4.25), "yaw": 200.0, "s": 1.0},
	{"name": "Dress_StackedChairsEast", "model": "stacked_chairs", "pos": Vector3(6.05, 0.0, 0.55), "yaw": 90.0, "s": 1.0},
]

# Slimer tells baked into the models (slime drips / splats). Duncan's spec:
# a tell is readable on Observe / close Inspect, not from across the room,
# so they start hidden; gameplay can reveal a prop's tell via show_tell().
const HIDE_SLIME_TELLS := true

var placed: Dictionary = {}

static func tile_world(tx: int, ty: int) -> Vector3:
	return Vector3((tx - 5.5) * TILE_W, 0.0, Z_BACK + ty * TILE_D)

func _ready() -> void:
	stage_all()

func stage_all() -> void:
	if not placed.is_empty():
		return
	for h in HOTSPOTS:
		var c := Vector3.ZERO
		for t in h.tiles:
			c += tile_world(int(t[0]), int(t[1]))
		c /= float(h.tiles.size())
		var n := _spawn(String(h.model), String(h.name))
		if n == null:
			continue
		n.rotation.y = deg_to_rad(float(h.yaw))
		if h.has("pair_s"):
			_stage_pair(n, h, c)
			continue
		_fit_footprint(n, h.fit, float(h.max_s), bool(h.get("stretch_x", false)))
		n.position = Vector3(c.x, 0.0, c.z)
		n.set_meta("hotspot_tiles", h.tiles)
	for d in DRESSING:
		var n := _spawn(String(d.model), String(d.name))
		if n == null:
			continue
		n.rotation.y = deg_to_rad(float(d.yaw))
		var s := float(d.s)
		n.scale = Vector3(s, s, s)
		n.position = d.pos
	print("[ballroom_props] staged %d props (%d hotspot, %d dressing)" % [placed.size(), HOTSPOTS.size(), DRESSING.size()])

# Two copies of the prop side by side along X under a holder named for the
# hotspot, so the whole run is one placed prop centred on the hotspot tiles.
# Each copy keeps a uniform scale (pair_s) so dishes and cloth stay round.
func _stage_pair(first: Node3D, h: Dictionary, c: Vector3) -> void:
	# free the hotspot name first, or the holder gets an auto "@Node3D@" name
	first.name = String(h.name) + "_A"
	var holder := Node3D.new()
	holder.name = String(h.name)
	add_child(holder)
	holder.position = Vector3(c.x, 0.0, c.z)
	holder.set_meta("hotspot_tiles", h.tiles)
	placed[String(h.name)] = holder
	var s := float(h.pair_s)
	var copies: Array[Node3D] = [first]
	var second := _spawn(String(h.model), String(h.name) + "_B")
	if second != null:
		copies.append(second)
	for i in range(copies.size()):
		var n := copies[i]
		n.reparent(holder, false)
		n.name = String(h.name) + ("_A" if i == 0 else "_B")
		placed.erase(String(h.name) + "_B")
		n.rotation.y = deg_to_rad(float(h.yaw))
		n.scale = Vector3(s, s, s)
	# measure one copy's length and butt the two together with a hairline seam
	var a := _aabb(copies[0])
	var w := a.size.x
	var off := (w + 0.01) * 0.5
	var shift := a.get_center().x - copies[0].global_position.x
	copies[0].position = Vector3(-off - shift, 0.0, 0.0)
	if copies.size() > 1:
		var b := _aabb(copies[1])
		copies[1].position = Vector3(off - (b.get_center().x - copies[1].global_position.x), 0.0, 0.0)

func _spawn(model: String, nm: String) -> Node3D:
	var path := DIR + model + ".glb"
	if not ResourceLoader.exists(path):
		push_warning("[ballroom_props] missing " + path)
		return null
	var ps := load(path) as PackedScene
	if ps == null:
		return null
	var n: Node3D = ps.instantiate()
	n.name = nm
	add_child(n)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if n is MeshInstance3D:
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if HIDE_SLIME_TELLS:
		for mi in _slime_nodes(n):
			mi.visible = false
	placed[nm] = n
	return n

func _slime_nodes(n: Node) -> Array:
	var out: Array = []
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if String(m.name).to_lower().contains("slime"):
			out.append(m)
			continue
		if m.mesh:
			for s in range(m.mesh.get_surface_count()):
				var mat := m.mesh.surface_get_material(s)
				if mat and String(mat.resource_name).to_lower() == "slime":
					out.append(m)
					break
	return out

# Reveal (on = true) or hide the slime tell baked into a staged prop.
func show_tell(prop_name: String, on: bool = true) -> void:
	if not placed.has(prop_name):
		return
	for mi in _slime_nodes(placed[prop_name]):
		mi.visible = on

# Merged world AABB of a node (same approach as sedgewick3d._merged_aabb).
func _aabb(n: Node3D) -> AABB:
	var boxes: Array = []
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		boxes.append((n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb())
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh:
			boxes.append(m.global_transform * m.get_aabb())
	if boxes.is_empty():
		return AABB(n.global_position, Vector3.ZERO)
	var a: AABB = boxes[0]
	for i in range(1, boxes.size()):
		a = a.merge(boxes[i])
	return a

# Uniformly scale (or stretch along X) so the prop's
# footprint fits inside the fit box, then re-centre it on its own origin.
func _fit_footprint(n: Node3D, fit: Vector2, max_s: float, stretch_x: bool) -> void:
	n.scale = Vector3.ONE
	# measure the unrotated footprint so yaw never changes the fitted scale
	var yaw := n.rotation.y
	n.rotation.y = 0.0
	var a := _aabb(n)
	n.rotation.y = yaw
	if a.size.x <= 0.0 or a.size.z <= 0.0:
		return
	if stretch_x:
		var sx: float = fit.x / a.size.x
		var sz: float = minf(max_s, fit.y / a.size.z)
		n.scale = Vector3(sx, sz, sz)
	else:
		var s: float = minf(max_s, minf(fit.x / a.size.x, fit.y / a.size.z))
		n.scale = Vector3(s, s, s)
