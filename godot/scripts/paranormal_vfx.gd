extends RefCounted
class_name ParanormalVfx
# =====================================================================
# Paranormal VFX pass (TMM overnight, Dec 22 2026)
#  - Proton streams: per-buster multi-layer HDR ribbons (white-gold core,
#    orange-red sheath, crackling cyan arcs) from the Neutrona wand muzzle
#    to Slimer, with muzzle flare/sparks and impact sparks/light.
#  - Ghost trap: shader light cone, swirling capture sparks, flash +
#    floor shockwave ring, status LEDs.
#  - Equipment lights: proton pack cyclotron + power cell, wand indicator
#    + bargraph, PKE proximity pulse.
# All rigs are created lazily and keyed by owner so several busters can
# stream at once without node-name collisions.
# =====================================================================

const BEAM_SHADER := "res://shaders/proton_beam.gdshader"
const CONE_SHADER := "res://shaders/trap_cone.gdshader"
const RING_SHADER := "res://shaders/shockwave_ring.gdshader"

static var _beam_shader: Shader = null
static var _cone_shader: Shader = null
static var _ring_shader: Shader = null
static var _spark_tex: Texture2D = null

static func _shader(path: String) -> Shader:
	return load(path) as Shader

static func spark_texture() -> Texture2D:
	if _spark_tex != null:
		return _spark_tex
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in range(s):
		for x in range(s):
			var dx := (float(x) + 0.5) / float(s) * 2.0 - 1.0
			var dy := (float(y) + 0.5) / float(s) * 2.0 - 1.0
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	_spark_tex = ImageTexture.create_from_image(img)
	return _spark_tex

static func glow_material(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m

static func led_material(col: Color, energy: float) -> StandardMaterial3D:
	var m := glow_material(col, energy)
	m.albedo_color = col.darkened(0.55)
	return m

# ---------------------------------------------------------------- ribbons
# Crossed ribbon strip along local +Z, centered, length 1 (scaled by node z).
static func make_ribbon_mesh(width: float, sheets: int = 3, segs: int = 28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sh in range(sheets):
		var ang := PI * float(sh) / float(sheets)
		var ax := Vector3(cos(ang), sin(ang), 0.0) * width * 0.5
		for i in range(segs):
			var u0 := float(i) / float(segs)
			var u1 := float(i + 1) / float(segs)
			var z0 := u0 - 0.5
			var z1 := u1 - 0.5
			var a := Vector3(0, 0, z0) - ax
			var b := Vector3(0, 0, z0) + ax
			var c := Vector3(0, 0, z1) + ax
			var d := Vector3(0, 0, z1) - ax
			st.set_normal(Vector3(0, 1, 0))
			st.set_uv(Vector2(u0, 0.0)); st.add_vertex(a)
			st.set_uv(Vector2(u0, 1.0)); st.add_vertex(b)
			st.set_uv(Vector2(u1, 1.0)); st.add_vertex(c)
			st.set_uv(Vector2(u0, 0.0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, 1.0)); st.add_vertex(c)
			st.set_uv(Vector2(u1, 0.0)); st.add_vertex(d)
	return st.commit()

static func _ribbon(mesh: ArrayMesh, layer: float, intensity: float, seed: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var sm := ShaderMaterial.new()
	if _beam_shader == null:
		_beam_shader = _shader(BEAM_SHADER)
	sm.shader = _beam_shader
	sm.set_shader_parameter("layer", layer)
	sm.set_shader_parameter("intensity", intensity)
	sm.set_shader_parameter("seed", seed)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16384.0
	return mi

static func make_sparks(col: Color, amount: int, speed: float, spread: float, life: float, size: float, gravity: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = spread
	pm.initial_velocity_min = speed * 0.45
	pm.initial_velocity_max = speed
	pm.gravity = gravity
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	pm.damping_min = 0.5
	pm.damping_max = 1.5
	var grad := Gradient.new()
	grad.set_color(0, Color(col.r, col.g, col.b, 1.0))
	grad.set_color(1, Color(col.r * 0.6, col.g * 0.4, col.b * 0.3, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = spark_texture()
	m.emission_enabled = true
	m.emission = col
	m.emission_texture = spark_texture()
	m.emission_energy_multiplier = 3.0
	m.no_depth_test = false
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

# ---------------------------------------------------------------- proton stream
static func create_beam(parent: Node3D, key: String) -> Dictionary:
	var rig := Node3D.new()
	rig.name = "ProtonStream_" + key
	parent.add_child(rig)
	var seed := float(key.hash() % 1000) * 0.37
	var sheath := _ribbon(make_ribbon_mesh(0.17, 3), 1.0, 1.25, seed)
	var core := _ribbon(make_ribbon_mesh(0.075, 3), 0.0, 1.7, seed + 1.0)
	var arc_a := _ribbon(make_ribbon_mesh(0.05, 2), 2.0, 2.0, seed + 2.0)
	var arc_b := _ribbon(make_ribbon_mesh(0.04, 2), 2.0, 1.8, seed + 5.0)
	for r in [sheath, core, arc_a, arc_b]:
		rig.add_child(r)
	var muzzle_light := OmniLight3D.new()
	muzzle_light.light_color = Color(1.0, 0.62, 0.25)
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 2.2
	muzzle_light.shadow_enabled = false
	rig.add_child(muzzle_light)
	var hit_light := OmniLight3D.new()
	hit_light.light_color = Color(1.0, 0.55, 0.25)
	hit_light.light_energy = 0.0
	hit_light.omni_range = 2.2
	hit_light.shadow_enabled = false
	rig.add_child(hit_light)
	var flare := MeshInstance3D.new()
	var fs := SphereMesh.new()
	fs.radius = 0.028
	fs.height = 0.056
	flare.mesh = fs
	var fm := glow_material(Color(1.0, 0.8, 0.45), 3.0)
	flare.material_override = fm
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(flare)
	var impact := MeshInstance3D.new()
	var is_ := SphereMesh.new()
	is_.radius = 0.06
	is_.height = 0.12
	impact.mesh = is_
	var im := glow_material(Color(1.0, 0.7, 0.35), 3.0)
	im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	im.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	im.albedo_color = Color(1.0, 0.7, 0.35, 0.55)
	impact.material_override = im
	impact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(impact)
	var muzzle_sparks := make_sparks(Color(1.0, 0.75, 0.35), 18, 1.6, 35.0, 0.35, 0.05, Vector3(0, -1.5, 0))
	rig.add_child(muzzle_sparks)
	var hit_sparks := make_sparks(Color(1.0, 0.62, 0.25), 36, 2.2, 180.0, 0.45, 0.045, Vector3(0, -2.5, 0))
	rig.add_child(hit_sparks)
	var hit_sparks_blue := make_sparks(Color(0.35, 0.75, 1.0), 20, 2.0, 180.0, 0.4, 0.04, Vector3(0, -1.5, 0))
	rig.add_child(hit_sparks_blue)
	rig.visible = false
	return {
		"rig": rig, "sheath": sheath, "core": core, "arcs": [arc_a, arc_b],
		"muzzle_light": muzzle_light, "hit_light": hit_light,
		"flare": flare, "impact": impact,
		"muzzle_sparks": muzzle_sparks, "hit_sparks": hit_sparks, "hit_sparks_blue": hit_sparks_blue,
		"active": false, "t": 0.0, "seed": seed,
	}

static func beam_set_active(beam: Dictionary, on: bool) -> void:
	var rig: Node3D = beam.rig
	if not is_instance_valid(rig):
		return
	beam.active = on
	rig.visible = on
	for k in ["muzzle_sparks", "hit_sparks", "hit_sparks_blue"]:
		var p: GPUParticles3D = beam[k]
		p.emitting = on
	if not on:
		(beam.muzzle_light as OmniLight3D).light_energy = 0.0
		(beam.hit_light as OmniLight3D).light_energy = 0.0

static func _aim_ribbon(mi: MeshInstance3D, a: Vector3, b: Vector3, length: float, roll: float) -> void:
	var dir := b - a
	var up := Vector3.UP
	if absf(dir.normalized().dot(up)) > 0.98:
		up = Vector3.RIGHT
	var basis := Basis.looking_at(dir, up)
	basis = basis * Basis(Vector3(0, 0, 1), roll)
	basis = basis.scaled(Vector3(1.0, 1.0, length))
	mi.global_transform = Transform3D(basis, (a + b) * 0.5)

static func beam_update(beam: Dictionary, a: Vector3, b: Vector3, dt: float, power: float) -> void:
	var rig: Node3D = beam.rig
	if not is_instance_valid(rig) or not beam.active:
		return
	var length := a.distance_to(b)
	if length < 0.05:
		rig.visible = false
		return
	rig.visible = true
	beam.t = float(beam.t) + dt
	var t: float = beam.t
	var turb := 0.8 + 0.9 * power
	var dir := (b - a).normalized()
	for key in ["sheath", "core"]:
		var mi: MeshInstance3D = beam[key]
		_aim_ribbon(mi, a, b, length, 0.0)
		var sm := mi.material_override as ShaderMaterial
		sm.set_shader_parameter("beam_len", length)
		sm.set_shader_parameter("turbulence", turb)
	var arcs: Array = beam.arcs
	for i in range(arcs.size()):
		var mi2: MeshInstance3D = arcs[i]
		_aim_ribbon(mi2, a, b, length, t * (2.5 + float(i) * 1.3) + float(i) * 1.5)
		var sm2 := mi2.material_override as ShaderMaterial
		sm2.set_shader_parameter("beam_len", length)
		sm2.set_shader_parameter("turbulence", turb * 1.2)
	var flick := 0.8 + 0.2 * sin(t * 53.0 + float(beam.seed)) + 0.1 * sin(t * 97.0)
	var ml: OmniLight3D = beam.muzzle_light
	ml.global_position = a + dir * 0.05
	ml.light_energy = (1.3 + 0.7 * power) * flick
	var hl: OmniLight3D = beam.hit_light
	hl.global_position = b
	hl.light_energy = (1.5 + 0.8 * power) * (0.7 + 0.3 * sin(t * 41.0 + 1.0) + 0.15 * sin(t * 83.0))
	hl.light_color = Color(1.0, 0.55, 0.28).lerp(Color(0.45, 0.75, 1.0), 0.5 + 0.5 * sin(t * 17.0))
	var flare: MeshInstance3D = beam.flare
	flare.global_position = a
	var fsc := 0.9 + 0.25 * sin(t * 60.0) + 0.3 * power
	flare.scale = Vector3.ONE * fsc
	var impact: MeshInstance3D = beam.impact
	impact.global_position = b
	impact.scale = Vector3.ONE * (0.9 + 0.3 * sin(t * 37.0) + 0.25 * power)
	var ms: GPUParticles3D = beam.muzzle_sparks
	ms.global_position = a
	ms.global_transform.basis = Basis.looking_at(-dir, Vector3.UP) if absf(dir.dot(Vector3.UP)) < 0.98 else Basis.IDENTITY
	# particles emit along local +Y of the process material direction; aim them back along -dir
	var pm := ms.process_material as ParticleProcessMaterial
	pm.direction = -dir
	var hs: GPUParticles3D = beam.hit_sparks
	hs.global_position = b
	var hb: GPUParticles3D = beam.hit_sparks_blue
	hb.global_position = b
	var hpm := hs.process_material as ParticleProcessMaterial
	hpm.direction = -dir
	hpm.spread = 70.0
	var bpm := hb.process_material as ParticleProcessMaterial
	bpm.direction = -dir
	bpm.spread = 85.0

# ---------------------------------------------------------------- trap
static func _led(col: Color, radius: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 1.4
	s.radial_segments = 10
	s.rings = 5
	mi.mesh = s
	mi.material_override = led_material(col, 0.6)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func upgrade_trap(holder: Node3D, trap_node: Node3D, cone_origin_world: Vector3) -> void:
	var old_cone: MeshInstance3D = holder.get_meta("capture_cone", null)
	if old_cone != null and is_instance_valid(old_cone):
		old_cone.visible = false
		old_cone.queue_free()
	var cone := MeshInstance3D.new()
	cone.name = "CaptureConeVfx"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.85
	cm.bottom_radius = 0.10
	cm.height = 2.4
	cm.radial_segments = 40
	cm.rings = 12
	cm.cap_top = false
	cm.cap_bottom = false
	cone.mesh = cm
	if _cone_shader == null:
		_cone_shader = _shader(CONE_SHADER)
	var cmat := ShaderMaterial.new()
	cmat.shader = _cone_shader
	cmat.set_shader_parameter("energy", 0.0)
	cone.material_override = cmat
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone.extra_cull_margin = 16384.0
	holder.add_child(cone)
	cone.global_position = cone_origin_world + Vector3(0, 1.2, 0)
	cone.visible = false
	holder.set_meta("capture_cone", cone)
	holder.set_meta("vfx_cone_base", cone_origin_world)

	# swirling capture sparks rising out of the trap mouth
	var sw := GPUParticles3D.new()
	sw.name = "CaptureSwirl"
	sw.amount = 90
	sw.lifetime = 1.1
	sw.local_coords = true
	sw.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3(0, 1, 0)
	pm.emission_ring_height = 0.05
	pm.emission_ring_radius = 0.34
	pm.emission_ring_inner_radius = 0.12
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.9
	pm.initial_velocity_max = 1.8
	pm.gravity = Vector3(0, 0.4, 0)
	pm.angular_velocity_min = 0.0
	pm.angular_velocity_max = 0.0
	pm.orbit_velocity_min = 0.35
	pm.orbit_velocity_max = 0.7
	pm.radial_accel_min = -0.6
	pm.radial_accel_max = -0.2
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.95, 0.8, 1.0))
	grad.add_point(0.5, Color(0.45, 0.9, 1.0, 0.9))
	grad.set_color(grad.get_point_count() - 1, Color(0.3, 0.6, 1.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	sw.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.albedo_texture = spark_texture()
	qm.emission_enabled = true
	qm.emission = Color(0.7, 0.95, 1.0)
	qm.emission_texture = spark_texture()
	qm.emission_energy_multiplier = 3.2
	q.material = qm
	sw.draw_pass_1 = q
	sw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(sw)
	sw.global_position = cone_origin_world + Vector3(0, 0.03, 0)
	holder.set_meta("vfx_swirl", sw)

	# inward-falling energy motes (ectoplasm pulled down into the trap)
	var pull := GPUParticles3D.new()
	pull.name = "CapturePull"
	pull.amount = 50
	pull.lifetime = 0.9
	pull.local_coords = true
	pull.emitting = false
	var pm2 := ParticleProcessMaterial.new()
	pm2.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm2.emission_ring_axis = Vector3(0, 1, 0)
	pm2.emission_ring_height = 0.9
	pm2.emission_ring_radius = 0.75
	pm2.emission_ring_inner_radius = 0.55
	pm2.direction = Vector3(0, -1, 0)
	pm2.spread = 20.0
	pm2.initial_velocity_min = 0.6
	pm2.initial_velocity_max = 1.2
	pm2.gravity = Vector3(0, -1.2, 0)
	pm2.orbit_velocity_min = 0.4
	pm2.orbit_velocity_max = 0.8
	pm2.radial_accel_min = -2.0
	pm2.radial_accel_max = -1.0
	pm2.scale_min = 0.5
	pm2.scale_max = 1.0
	var grad2 := Gradient.new()
	grad2.set_color(0, Color(0.6, 1.0, 0.55, 0.9))
	grad2.set_color(1, Color(0.8, 1.0, 0.9, 0.0))
	var gt2 := GradientTexture1D.new()
	gt2.gradient = grad2
	pm2.color_ramp = gt2
	pull.process_material = pm2
	var q2 := QuadMesh.new()
	q2.size = Vector2(0.06, 0.06)
	q2.material = qm
	pull.draw_pass_1 = q2
	pull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(pull)
	pull.global_position = cone_origin_world + Vector3(0, 0.9, 0)
	holder.set_meta("vfx_pull", pull)

	# floor shockwave ring
	var ring := MeshInstance3D.new()
	ring.extra_cull_margin = 16384.0
	ring.name = "CaptureShockwave"
	var pl := PlaneMesh.new()
	pl.size = Vector2(1.0, 1.0)
	ring.mesh = pl
	if _ring_shader == null:
		_ring_shader = _shader(RING_SHADER)
	var rm := ShaderMaterial.new()
	rm.shader = _ring_shader
	rm.set_shader_parameter("energy", 0.0)
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	holder.add_child(ring)
	ring.global_position = Vector3(cone_origin_world.x, holder.global_position.y + 0.03, cone_origin_world.z)
	holder.set_meta("vfx_ring", ring)

	var flash := OmniLight3D.new()
	flash.name = "CaptureFlash"
	flash.light_color = Color(0.85, 0.95, 1.0)
	flash.light_energy = 0.0
	flash.omni_range = 6.0
	flash.shadow_enabled = false
	holder.add_child(flash)
	flash.global_position = cone_origin_world + Vector3(0, 0.5, 0)
	holder.set_meta("vfx_flash", flash)

	# status LEDs on the trap housing: trap body spans x -0.15..0.15, z -0.055..0.055,
	# top ~0.12 (doors). Put two small LEDs on the top plate beside the doors.
	var leds: Array = []
	var led_local := [Vector3(0.105, 0.126, 0.030), Vector3(0.105, 0.126, -0.030), Vector3(-0.128, 0.126, 0.0)]
	for i in range(led_local.size()):
		var led := _led(Color(1.0, 0.7, 0.15), 0.009)
		led.name = "TrapStatusLed_%d" % i
		trap_node.add_child(led)
		led.position = led_local[i]
		leds.append(led)
	holder.set_meta("vfx_leds", leds)
	holder.set_meta("vfx_state", "armed")
	holder.set_meta("vfx_t", 0.0)
	holder.set_meta("vfx_ring_t", -1.0)
	holder.set_meta("vfx_flash_t", -1.0)

static func trap_set_state(holder: Node3D, state: String) -> void:
	if holder == null or not is_instance_valid(holder):
		return
	holder.set_meta("vfx_state", state)
	holder.set_meta("vfx_t", 0.0)
	var cone: MeshInstance3D = holder.get_meta("capture_cone", null)
	var sw: GPUParticles3D = holder.get_meta("vfx_swirl", null)
	var pull: GPUParticles3D = holder.get_meta("vfx_pull", null)
	var sprung := state == "sprung"
	if cone != null:
		cone.visible = sprung
	if sw != null:
		sw.emitting = sprung
		if sprung:
			sw.restart()
	if pull != null:
		pull.emitting = sprung
		if sprung:
			pull.restart()

static func trap_burst(holder: Node3D) -> void:
	if holder == null or not is_instance_valid(holder):
		return
	holder.set_meta("vfx_ring_t", 0.0)
	holder.set_meta("vfx_flash_t", 0.0)

static func trap_tick(holder: Node3D, dt: float) -> void:
	if holder == null or not is_instance_valid(holder) or not holder.has_meta("vfx_state"):
		return
	var t: float = float(holder.get_meta("vfx_t", 0.0)) + dt
	holder.set_meta("vfx_t", t)
	var state := String(holder.get_meta("vfx_state", "armed"))
	var leds: Array = holder.get_meta("vfx_leds", [])
	var clight: OmniLight3D = holder.get_meta("capture_light", null)
	if state == "sprung":
		var grow := clampf(t / 0.25, 0.0, 1.0)
		var cone: MeshInstance3D = holder.get_meta("capture_cone", null)
		if cone != null:
			cone.visible = true
			var cmat := cone.material_override as ShaderMaterial
			cmat.set_shader_parameter("energy", grow * (0.9 + 0.1 * sin(t * 23.0)))
			cone.scale = Vector3(0.6 + 0.4 * grow, 0.3 + 0.7 * grow, 0.6 + 0.4 * grow)
			var base: Vector3 = holder.get_meta("vfx_cone_base", cone.global_position)
			cone.global_position = base + Vector3(0, 1.2 * cone.scale.y, 0)
		if clight != null:
			clight.light_energy = 3.0 * grow * (0.85 + 0.15 * sin(t * 31.0))
		for i in range(leds.size()):
			var m := (leds[i] as MeshInstance3D).material_override as StandardMaterial3D
			var ph := fmod(t * 9.0 + float(i) * 0.33, 1.0)
			var on := ph < 0.5
			m.emission = Color(1.0, 0.12, 0.06) if (i % 2 == 0) else Color(1.0, 0.9, 0.8)
			m.albedo_color = m.emission.darkened(0.5)
			m.emission_energy_multiplier = 5.0 if on else 0.4
	elif state == "spent":
		for led in leds:
			var m2 := (led as MeshInstance3D).material_override as StandardMaterial3D
			m2.emission = Color(1.0, 0.1, 0.05)
			m2.emission_energy_multiplier = 0.5
		if clight != null:
			clight.light_energy = 0.0
	else:
		# armed: slow amber blink on the first LED, steady dim green on the others
		for i in range(leds.size()):
			var m3 := (leds[i] as MeshInstance3D).material_override as StandardMaterial3D
			if i == 0:
				m3.emission = Color(1.0, 0.65, 0.1)
				m3.emission_energy_multiplier = 3.0 if fmod(t, 1.2) < 0.25 else 0.3
			else:
				m3.emission = Color(0.2, 1.0, 0.35)
				m3.emission_energy_multiplier = 1.8
			m3.albedo_color = m3.emission.darkened(0.55)
	# shockwave + flash decay
	var rt: float = float(holder.get_meta("vfx_ring_t", -1.0))
	var ring: MeshInstance3D = holder.get_meta("vfx_ring", null)
	if ring != null:
		if rt >= 0.0:
			rt += dt
			var u := rt / 0.7
			if u >= 1.0:
				ring.visible = false
				rt = -1.0
			else:
				ring.visible = true
				var sc := 0.4 + 3.2 * (1.0 - pow(1.0 - u, 2.0))
				ring.scale = Vector3(sc, 1.0, sc)
				(ring.material_override as ShaderMaterial).set_shader_parameter("energy", (1.0 - u) * 1.4)
			holder.set_meta("vfx_ring_t", rt)
		else:
			ring.visible = false
	var ft: float = float(holder.get_meta("vfx_flash_t", -1.0))
	var flash: OmniLight3D = holder.get_meta("vfx_flash", null)
	if flash != null:
		if ft >= 0.0:
			ft += dt
			var v := ft / 0.45
			if v >= 1.0:
				flash.light_energy = 0.0
				ft = -1.0
			else:
				flash.light_energy = 14.0 * pow(1.0 - v, 2.0)
			holder.set_meta("vfx_flash_t", ft)
		else:
			flash.light_energy = 0.0

# ---------------------------------------------------------------- equipment lights
static func _mesh_child(prop: Node3D, preferred: String) -> Node3D:
	var c := prop.get_node_or_null(preferred)
	if c is Node3D:
		return c
	if prop is MeshInstance3D:
		return prop
	for ch in prop.get_children():
		if ch is MeshInstance3D:
			return ch
	return prop

static func setup_pack_lights(pack: Node3D) -> void:
	if pack == null or pack.has_meta("vfx_cyclo"):
		return
	var host := _mesh_child(pack, "proton_pack")
	# cyclotron: 4 red lenses on the +Z face, clockwise from upper-left
	var org := Vector3(0.003, 0.2505, 0.0)  # proton_pack mesh node origin; LED coords below are in GLB grid space
	var pos := [Vector3(-0.030, 0.163, 0.103) - org, Vector3(0.036, 0.160, 0.103) - org, Vector3(0.036, 0.093, 0.103) - org, Vector3(-0.030, 0.095, 0.103) - org]
	var cyclo: Array = []
	for i in range(4):
		var led := MeshInstance3D.new()
		led.name = "CyclotronLed_%d" % i
		var cy := CylinderMesh.new()
		cy.top_radius = 0.0165
		cy.bottom_radius = 0.0165
		cy.height = 0.006
		cy.radial_segments = 16
		led.mesh = cy
		led.rotation.x = PI / 2.0
		led.material_override = led_material(Color(1.0, 0.08, 0.04), 0.3)
		led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(led)
		led.position = pos[i]
		cyclo.append(led)
	# power cell: 5 blue segments stacked vertically
	var cell: Array = []
	for j in range(5):
		var seg := MeshInstance3D.new()
		seg.name = "PowerCellLed_%d" % j
		var bm := BoxMesh.new()
		bm.size = Vector3(0.013, 0.009, 0.005)
		seg.mesh = bm
		seg.material_override = led_material(Color(0.2, 0.55, 1.0), 0.3)
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(seg)
		# upper-right +Z outer face (grid x 0.078, y 0.345..0.405, surface z ~0.078), converted to mesh-local
		seg.position = Vector3(0.078, 0.345 + 0.015 * float(j), 0.082) - org
		cell.append(seg)
	var lamp := OmniLight3D.new()
	lamp.name = "PackGlow"
	lamp.light_color = Color(1.0, 0.2, 0.1)
	lamp.light_energy = 0.25
	lamp.omni_range = 0.35
	lamp.shadow_enabled = false
	host.add_child(lamp)
	lamp.position = Vector3(0.003, 0.128, 0.16) - org
	pack.set_meta("vfx_cyclo", cyclo)
	pack.set_meta("vfx_cell", cell)
	pack.set_meta("vfx_lamp", lamp)

static func setup_wand_lights(wand: Node3D) -> void:
	if wand == null or wand.has_meta("vfx_wand_leds"):
		return
	var host := _mesh_child(wand, "Mesh")
	var ind := _led(Color(1.0, 0.25, 0.08), 0.011)
	ind.name = "WandStatusLed"
	host.add_child(ind)
	ind.position = Vector3(0.472, 0.064, 0.100)
	var bar: Array = []
	var cols := [Color(0.2, 1.0, 0.3), Color(0.55, 1.0, 0.2), Color(1.0, 0.7, 0.1), Color(1.0, 0.2, 0.08)]
	for i in range(4):
		var seg := MeshInstance3D.new()
		seg.name = "WandBarLed_%d" % i
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.008, 0.022)
		seg.mesh = bm
		seg.material_override = led_material(cols[i], 0.4)
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(seg)
		seg.position = Vector3(0.30 + 0.075 * float(i), 0.176, 0.0)
		bar.append(seg)
	var muz := Marker3D.new()
	muz.name = "wand_muzzle"
	host.add_child(muz)
	muz.position = Vector3(-0.952, -0.026, -0.002)
	wand.set_meta("vfx_wand_leds", {"ind": ind, "bar": bar, "cols": cols})
	wand.set_meta("wand_muzzle", muz)

static func wand_muzzle_position(buster: Node3D) -> Vector3:
	if buster != null and buster.has_meta("wand"):
		var wand: Node3D = buster.get_meta("wand")
		if is_instance_valid(wand):
			var muz: Node3D = wand.get_meta("wand_muzzle", null)
			if muz != null and is_instance_valid(muz):
				return muz.global_position
	return buster.global_position + Vector3(0, 1.0, 0)

static func update_equipment(buster: Node3D, t: float, heat: float, streaming: bool, aiming: bool) -> void:
	if buster == null:
		return
	var hf := clampf(heat / 3.0, 0.0, 1.0)
	if buster.has_meta("pack"):
		var pack: Node3D = buster.get_meta("pack")
		if is_instance_valid(pack) and pack.has_meta("vfx_cyclo"):
			var rate := 1.1 + 1.6 * hf + (2.2 if streaming else (0.6 if aiming else 0.0))
			var phase := fmod(t * rate, 4.0)
			var cyclo: Array = pack.get_meta("vfx_cyclo")
			var lit_any := 0.0
			for i in range(cyclo.size()):
				var d := fmod(phase - float(i) + 4.0, 4.0)
				var b := clampf(1.0 - d / 1.3, 0.0, 1.0)
				b = b * b
				var m := (cyclo[i] as MeshInstance3D).material_override as StandardMaterial3D
				m.emission_energy_multiplier = 0.25 + (3.2 + 1.6 * hf + (1.2 if streaming else 0.0)) * b
				lit_any = maxf(lit_any, b)
			var cell: Array = pack.get_meta("vfx_cell", [])
			var crate := 0.9 + 0.8 * hf + (0.8 if streaming else 0.0)
			var cp := fmod(t * crate, 1.0) * float(cell.size() + 1)
			for j in range(cell.size()):
				var on := cp >= float(j + 1)
				var m2 := (cell[j] as MeshInstance3D).material_override as StandardMaterial3D
				m2.emission_energy_multiplier = (2.8 + 1.2 * hf) if on else 0.25
			var lamp: OmniLight3D = pack.get_meta("vfx_lamp", null)
			if lamp != null:
				lamp.light_energy = 0.12 + 0.35 * lit_any + 0.15 * hf
	if buster.has_meta("wand"):
		var wand: Node3D = buster.get_meta("wand")
		if is_instance_valid(wand) and wand.has_meta("vfx_wand_leds"):
			var L: Dictionary = wand.get_meta("vfx_wand_leds")
			var level := hf
			if aiming:
				level = maxf(level, 0.45)
			if streaming:
				level = 1.0
			var blink_rate := 1.0 + 2.0 * level + (3.0 if streaming else 0.0)
			var on2 := fmod(t * blink_rate, 1.0) < (0.55 if not streaming else 0.8)
			var ind: MeshInstance3D = L.ind
			var im := ind.material_override as StandardMaterial3D
			var icol := Color(0.2, 1.0, 0.3).lerp(Color(1.0, 0.6, 0.1), clampf(level * 2.0, 0.0, 1.0)) if level < 0.5 else Color(1.0, 0.6, 0.1).lerp(Color(1.0, 0.12, 0.05), (level - 0.5) * 2.0)
			im.emission = icol
			im.albedo_color = icol.darkened(0.55)
			im.emission_energy_multiplier = (3.5 + 2.0 * level) if on2 else 0.3
			var bar: Array = L.bar
			var cols: Array = L.cols
			var lit := 1.0 + 3.0 * level
			if streaming:
				lit = 3.0 + fmod(t * 8.0, 1.2)
			for i in range(bar.size()):
				var m3 := (bar[i] as MeshInstance3D).material_override as StandardMaterial3D
				var on3 := lit > float(i) + 0.5
				m3.emission = cols[i]
				m3.emission_energy_multiplier = (2.6 + 2.0 * level) if on3 else 0.2

static func update_pke(buster: Node3D, t: float, proximity: float) -> void:
	if buster == null or not buster.has_meta("pke"):
		return
	var pke: Node3D = buster.get_meta("pke")
	if not is_instance_valid(pke) or not pke.visible:
		return
	var mats: Array = pke.get_meta("pke_light_mats", [])
	var speed := 5.0 + 16.0 * clampf(proximity, 0.0, 1.0)
	for i in range(mats.size()):
		var m := mats[i] as StandardMaterial3D
		if m == null:
			continue
		var wave := 0.5 + 0.5 * sin(t * speed + float(i) * 0.9)
		var chase := 1.0 if fmod(t * speed * 0.16 + float(i) / float(maxi(mats.size(), 1)), 1.0) < 0.5 else 0.35
		m.emission_energy_multiplier = 1.2 + (3.2 + 2.0 * proximity) * wave * chase
