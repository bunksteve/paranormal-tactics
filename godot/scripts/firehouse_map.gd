extends Control
# Live 1F Admin Manhattan dispatch map. Drawn into a SubViewport so the
# wall CRT can stay dim while Janine's lamp pool remains the hero.

signal pin_clicked(pin_id: String)

const MAP_TEX := "res://assets/firehouse/screens/admin_map.png"

var cadence := 1.0
var _t := 0.0
var _map: Texture2D
var _pins := [
	{"id": "pke2", "label": "PKE-2", "uv": Vector2(0.30, 0.46), "kind": "pke"},
	{"id": "lib04", "label": "LIB-04", "uv": Vector2(0.50, 0.62), "kind": "job"},
	{"id": "sedgwick", "label": "SEDGWICK", "uv": Vector2(0.62, 0.42), "kind": "job"},
	{"id": "hq", "label": "HQ-01", "uv": Vector2(0.36, 0.78), "kind": "hq"},
]
var _route := [
	Vector2(0.36, 0.78),
	Vector2(0.40, 0.70),
	Vector2(0.46, 0.66),
	Vector2(0.52, 0.58),
	Vector2(0.58, 0.50),
	Vector2(0.62, 0.42),
]
var hover_pin := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_map = load(MAP_TEX)
	set_anchors_preset(Control.PRESET_FULL_RECT)

func set_cadence(v: float) -> void:
	cadence = v

func _process(delta: float) -> void:
	_t += delta * cadence
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := _pin_at(event.position)
		if id != "":
			pin_clicked.emit(id)
			accept_event()
	elif event is InputEventMouseMotion:
		hover_pin = _pin_at(event.position)

func _pin_at(pos: Vector2) -> String:
	var sz := size
	if sz.x < 2.0 or sz.y < 2.0:
		return ""
	for p in _pins:
		var c: Vector2 = p.uv * sz
		if pos.distance_to(c) <= 18.0:
			return str(p.id)
	return ""

func _draw() -> void:
	var sz := size
	if sz.x < 2.0:
		return
	# Dim the painted map so the CRT stays dark glass.
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.01, 0.015, 0.02, 1.0))
	if _map:
		draw_texture_rect(_map, Rect2(Vector2.ZERO, sz), false, Color(0.62, 0.78, 0.86, 0.92))
	_draw_route(sz)
	for p in _pins:
		_draw_pin(p, sz)

func _draw_route(sz: Vector2) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for uv in _route:
		pts.append(uv * sz)
	if pts.size() < 2:
		return
	# Base dashed route.
	for i in range(pts.size() - 1):
		draw_line(pts[i], pts[i + 1], Color(0.25, 0.55, 0.62, 0.35), 1.5, true)
	# Animated Ecto-1 bead traveling HQ -> Sedgwick.
	var travel := fmod(_t * 0.18, 1.0)
	var pos := _point_on_route(pts, travel)
	draw_circle(pos, 4.5, Color(0.95, 0.82, 0.28, 0.9))
	draw_circle(pos, 8.0, Color(0.95, 0.82, 0.28, 0.18))
	# Soft trail.
	for k in range(6):
		var u := clampf(travel - float(k) * 0.025, 0.0, 1.0)
		var tp := _point_on_route(pts, u)
		draw_circle(tp, 2.2, Color(0.85, 0.7, 0.25, 0.28 - k * 0.04))

func _point_on_route(pts: PackedVector2Array, u: float) -> Vector2:
	var segs := pts.size() - 1
	var f := clampf(u, 0.0, 0.999) * float(segs)
	var i := int(f)
	var local := f - float(i)
	return pts[i].lerp(pts[i + 1], local)

func _draw_pin(p: Dictionary, sz: Vector2) -> void:
	var c: Vector2 = p.uv * sz
	var kind: String = p.kind
	var pulse := 0.55 + 0.45 * sin(_t * (2.4 if kind == "pke" else 1.6) + c.x * 0.01)
	var col := Color(0.95, 0.62, 0.22, 0.9)
	if kind == "pke":
		col = Color(0.35, 0.85, 0.95, 0.9)
	elif kind == "hq":
		col = Color(0.45, 0.9, 0.55, 0.9)
	var r := 7.0 + pulse * 5.0
	draw_arc(c, r, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.35 + 0.35 * pulse), 1.4, true)
	draw_arc(c, r * 0.55, 0.0, TAU, 20, Color(col.r, col.g, col.b, 0.55), 1.2, true)
	draw_circle(c, 3.0, col)
	if hover_pin == str(p.id):
		draw_arc(c, r + 4.0, 0.0, TAU, 28, Color(0.95, 0.85, 0.4, 0.8), 1.5, true)
	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, c + Vector2(10, -8), str(p.label), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.75, 0.88, 0.9, 0.85))
