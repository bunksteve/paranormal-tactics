extends Object
class_name UALRetarget

# Runtime retarget: maps the UAL standard-rig packs (65 bones, ActorCore/
# Mixamo-style snake_case) onto the Ludo squad rigs (Pelvis/Spine1..3, L_/R_
# chains) so the four busters get real movement from the packs Steve shipped
# (commit 9610c87). The two rigs bind their bones with different local axes
# (the packs rest T-posed, the Ludo rigs arms-down), which is what bent the
# idle forearms outward (Steve's Dec 21 report), so the conversion works by
# JOINT POSITIONS: every solved bone rotates so its mapped child joints land
# on the source pose's scaled offsets, and leaf bones (hands, toe balls)
# carry the source's world orientation so wrist and ankle rolls read right.
# Bones a clip never keys stay at the target's own rest. Root translation
# gets a height ratio; bones the target rig lacks (fingers, leaf bones,
# Winston's wrists) drop out.

# Cast v2 (Dunc, Dec 21): identical 24-bone Mixamo rig on all four busters.
# Chain runs Hips > Spine > Spine01 > Spine02 > neck (spine numbering reversed
# vs Mixamo's usual, per Dunc's README), lowercase neck, no fingers.
const BONE_MAP := {
	"pelvis": "Hips",
	# cast v2 spine chain runs Hips > Spine02 > Spine01 > Spine > neck, so the
	# lowest source spine lands on Spine02 and the top one on Spine
	"spine_01": "Spine02", "spine_02": "Spine01", "spine_03": "Spine",
	"neck_01": "neck", "Head": "Head",
	"clavicle_l": "LeftShoulder", "upperarm_l": "LeftArm", "lowerarm_l": "LeftForeArm", "hand_l": "LeftHand",
	"clavicle_r": "RightShoulder", "upperarm_r": "RightArm", "lowerarm_r": "RightForeArm", "hand_r": "RightHand",
	"thigh_l": "LeftUpLeg", "calf_l": "LeftLeg", "foot_l": "LeftFoot", "ball_l": "LeftToeBase",
	"thigh_r": "RightUpLeg", "calf_r": "RightLeg", "foot_r": "RightFoot", "ball_r": "RightToeBase",
}

static func _find_anim(n: Node) -> AnimationPlayer:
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

static func _find_skel(n: Node) -> Skeleton3D:
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is Skeleton3D:
			return cur
		for c in cur.get_children():
			stack.append(c)
	return null

static func _find_socket(n: Node, socket_name: String) -> Node3D:
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is Node3D and String(cur.name) == socket_name:
			return cur
		for c in cur.get_children():
			stack.append(c)
	return null

# The rig's native (non-ual) clip - the walk loop the Ludo models ship with.
static func native_clip(ap: AnimationPlayer) -> String:
	for nm in ap.get_animation_list():
		var name: String = String(nm)
		if not String(name).begins_with("ual/"):
			return String(name)
	return ""

# ancestor count of a bone (0 = root bone)
static func _depth(skel: Skeleton3D, bone_name: String) -> int:
	var i := skel.find_bone(bone_name)
	var d := 0
	while i >= 0:
		i = skel.get_bone_parent(i)
		if i >= 0:
			d += 1
	return d

# composed world REST position of one bone (no animation applied)
static func _joint_rest_pos(skel: Skeleton3D, joint: int) -> Vector3:
	if joint < 0:
		return Vector3.ZERO
	var chain: Array = []
	var j := joint
	while j >= 0:
		chain.push_front(j)
		j = skel.get_bone_parent(j)
	var q := Quaternion.IDENTITY
	var p := Vector3.ZERO
	for sj in chain:
		p = p + (q * skel.get_bone_rest(sj).origin)
		q = q * skel.get_bone_rest(sj).basis.get_rotation_quaternion()
	return p

# composed world position of a source bone at time t; empty track dicts read
# the pure rest pose (used for the root anchor)
static func _src_joint_pos(skel: Skeleton3D, src_rot: Dictionary, src_pos: Dictionary, src_anim: Animation, joint: int, t: float) -> Vector3:
	if joint < 0:
		return Vector3.ZERO
	var chain: Array = []
	var j := joint
	while j >= 0:
		chain.push_front(j)
		j = skel.get_bone_parent(j)
	var q := Quaternion.IDENTITY
	var p := Vector3.ZERO
	for sj in chain:
		var jn := String(skel.get_bone_name(sj))
		var org: Vector3 = (Vector3(src_anim.position_track_interpolate(src_pos[jn], t)) if src_pos.has(jn) else skel.get_bone_rest(sj).origin)
		p = p + (q * org)
		if sj == joint:
			break
		var loc: Quaternion
		if src_rot.has(jn):
			loc = Quaternion(src_anim.rotation_track_interpolate(src_rot[jn], t))
		else:
			loc = skel.get_bone_rest(sj).basis.get_rotation_quaternion()
		q = q * loc
	return p

# track index of a bone's rotation track in an animation (-1 if none)
static func track_idx(anim: Animation, bone: String) -> int:
	for i in range(anim.get_track_count()):
		var tp := anim.track_get_path(i)
		if anim.track_get_type(i) == Animation.TYPE_ROTATION_3D and tp.get_subname_count() > 0 and String(tp.get_subname(0)) == bone:
			return i
	return -1

# world rotation and position of one bone at time t, composed root-first from
# the animation's rotation tracks (rest pose for untracked bones)
static func _world_at(skel: Skeleton3D, anim: Animation, joint: int, t: float) -> Dictionary:
	if joint < 0:
		return {"q": Quaternion.IDENTITY, "p": Vector3.ZERO}
	var chain: Array = []
	var j := joint
	while j >= 0:
		chain.push_front(j)
		j = skel.get_bone_parent(j)
	var q := Quaternion.IDENTITY
	var p := Vector3.ZERO
	for sj in chain:
		var bn := String(skel.get_bone_name(sj))
		var org: Vector3 = skel.get_bone_rest(sj).origin
		var pti := -1
		for i in range(anim.get_track_count()):
			var tp := anim.track_get_path(i)
			if anim.track_get_type(i) == Animation.TYPE_POSITION_3D and tp.get_subname_count() > 0 and String(tp.get_subname(0)) == bn:
				pti = i
				break
		if pti >= 0:
			org = Vector3(anim.position_track_interpolate(pti, t))
		p = p + (q * org)
		if sj == joint:
			break
		var ti := track_idx(anim, bn)
		var loc: Quaternion = (Quaternion(anim.rotation_track_interpolate(ti, t)) if ti >= 0 else skel.get_bone_rest(sj).basis.get_rotation_quaternion())
		q = q * loc
	return {"q": q, "p": p}

# shortest-arc rotation carrying direction v onto u
static func _swing(v: Vector3, u: Vector3) -> Quaternion:
	var d: float = v.dot(u)
	if d > 0.99999:
		return Quaternion.IDENTITY
	if d < -0.99999:
		var axis := v.cross(Vector3.UP)
		if axis.length() < 0.01:
			axis = v.cross(Vector3.RIGHT)
		return Quaternion(axis.normalized(), PI)
	return Quaternion(v.cross(u).normalized(), acos(clampf(d, -1.0, 1.0)))

# Horn's quaternion method: least-squares rotation mapping every vs[i] onto
# us[i] (used where a bone has several mapped children, i.e. the pelvis)
static func _horn(vs: Array, us: Array) -> Quaternion:
	var Sxx := 0.0
	var Sxy := 0.0
	var Sxz := 0.0
	var Syx := 0.0
	var Syy := 0.0
	var Syz := 0.0
	var Szx := 0.0
	var Szy := 0.0
	var Szz := 0.0
	for i in range(vs.size()):
		var v: Vector3 = vs[i]
		var u: Vector3 = us[i]
		Sxx += v.x * u.x
		Sxy += v.x * u.y
		Sxz += v.x * u.z
		Syx += v.y * u.x
		Syy += v.y * u.y
		Syz += v.y * u.z
		Szx += v.z * u.x
		Szy += v.z * u.y
		Szz += v.z * u.z
	# Horn's N matrix, quaternion ordered (w, x, y, z), row-major
	var m := [
		Sxx + Syy + Szz, Syz - Szy, Szx - Sxz, Sxy - Syx,
		Syz - Szy, Sxx - Syy - Szz, Sxy + Syx, Szx + Sxz,
		Szx - Sxz, Sxy + Syx, -Sxx + Syy - Szz, Syz + Szy,
		Sxy - Syx, Szx + Sxz, Syz + Szy, -Sxx - Syy + Szz,
	]
	var q := Vector4(1.0, 0.0, 0.0, 0.0)
	for it in range(48):
		var nq := Vector4(
			m[0] * q.x + m[1] * q.y + m[2] * q.z + m[3] * q.w,
			m[4] * q.x + m[5] * q.y + m[6] * q.z + m[7] * q.w,
			m[8] * q.x + m[9] * q.y + m[10] * q.z + m[11] * q.w,
			m[12] * q.x + m[13] * q.y + m[14] * q.z + m[15] * q.w)
		var l: float = nq.length()
		if l < 0.000001:
			return Quaternion.IDENTITY
		q = nq / l
	return Quaternion(q.y, q.z, q.w, q.x)

# scale ratio between a pack skeleton and a rig, averaged over the limb
# segment lengths (robust to where each skeleton puts its origin)
static func limb_ratio(skel: Skeleton3D, ps: Skeleton3D) -> float:
	var seg_pairs := [["thigh_l", "calf_l"], ["calf_l", "foot_l"], ["upperarm_l", "lowerarm_l"], ["lowerarm_l", "hand_l"]]
	var rsum := 0.0
	var rcount := 0
	for sp in seg_pairs:
		var sa: int = ps.find_bone(sp[0])
		var sb: int = ps.find_bone(sp[1])
		var ta: int = skel.find_bone(BONE_MAP.get(sp[0], "")) if BONE_MAP.has(sp[0]) else -1
		var tb: int = skel.find_bone(BONE_MAP.get(sp[1], "")) if BONE_MAP.has(sp[1]) else -1
		if sa < 0 or sb < 0 or ta < 0 or tb < 0:
			continue
		var pl: float = (_joint_rest_pos(ps, sb) - _joint_rest_pos(ps, sa)).length()
		var rl: float = (_joint_rest_pos(skel, tb) - _joint_rest_pos(skel, ta)).length()
		if pl > 0.0001:
			rsum += rl / pl
			rcount += 1
	return (rsum / rcount) if rcount > 0 else 1.0

# bones whose pose the rig keeps as its own when opts has legs_rest: the
# pack's idle stance (thigh angled ~20 deg forward, weight shift) reads as
# broken hips on the short diorama rigs, so the idle takes arms/torso from
# the pack and leaves the legs at the rig's own rest
const LEG_BONES := ["thigh_l", "calf_l", "foot_l", "ball_l", "toe_l", "thigh_r", "calf_r", "foot_r", "ball_r", "toe_r"]

# bones of the torso chain: their orientation comes from the chain
# continuation (the next spine/neck/head bone), never from limb attachments
const SPINE_BONES := ["spine_01", "spine_02", "spine_03", "spine", "chest", "upperchest"]

static func retarget(buster: Node3D, pack_paths: Array, wanted: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var ap: AnimationPlayer = _find_anim(buster)
	var skel: Skeleton3D = _find_skel(buster)
	if ap == null or skel == null:
		return {"added": 0, "error": "no animation player or skeleton on the rig"}
	# How skeleton tracks address this rig: read the prefix off the native
	# walk clip's own tracks so new clips land on the same node path.
	var prefix := ""
	var native: String = native_clip(ap)
	if native != "":
		var w: Animation = ap.get_animation(native)
		for i in range(w.get_track_count()):
			var p := String(w.track_get_path(i))
			if ":" in p:
				prefix = p.substr(0, p.find(":"))
				break
	if prefix == "":
		var rn: Node = ap.get_node(ap.root_node)
		prefix = String(rn.get_path_to(skel))
	# Effective map: only bones this rig actually has.
	var map := {}
	for src in BONE_MAP:
		if skel.find_bone(BONE_MAP[src]) >= 0:
			map[src] = BONE_MAP[src]
	if map.is_empty():
		return {"added": 0, "error": "no bone overlap with the pack rig"}
	var map_r := {}   # target bone name -> source bone name
	for src in map:
		map_r[map[src]] = src
	var legs_rest: bool = opts.get("legs_rest", false)
	var lib: AnimationLibrary
	if ap.has_animation_library("ual"):
		lib = ap.get_animation_library("ual")
	else:
		lib = AnimationLibrary.new()
		ap.add_animation_library("ual", lib)
	var added := 0
	var missing: Array = []
	# scale ratio, from limb segment lengths
	var ratio := 1.0
	for pack_path in pack_paths:
		var pack_scene: PackedScene = load(pack_path)
		if pack_scene == null:
			missing.append(pack_path)
			continue
		var inst: Node = pack_scene.instantiate()
		var ps: Skeleton3D = _find_skel(inst)
		var pa: AnimationPlayer = _find_anim(inst)
		if ps == null or pa == null:
			inst.free()
			missing.append(pack_path)
			continue
		ratio = limb_ratio(skel, ps)
		for clip in wanted:
			# Godot's GLTF importer strips the "_Loop" suffix from animation
			# names (turning it into the loop flag), so the pack exposes
			# "Idle", "Idle_Torch", "Idle_FoldArms" - look up both spellings
			# and keep the pack's original name on our side.
			var candidates: Array = [clip]
			if String(clip).ends_with("_Loop"):
				candidates.append(String(clip).trim_suffix("_Loop"))
				candidates.append(String(clip).trim_suffix("_loop"))
			var src_anim: Animation = null
			for nm in pa.get_animation_list():
				if candidates.has(String(nm)):
					src_anim = pa.get_animation(nm)
					break
			if src_anim == null:
				missing.append(clip)
				continue
			var anim: Animation = src_anim.duplicate() as Animation
			var clip_legs_rest: bool = legs_rest and String(clip).begins_with("Idle")
			# pass 1: keep only mapped rotation tracks (+ the pelvis position
			# track, whose values pass 2 re-anchors), on the rig's own paths.
			for i in range(anim.get_track_count() - 1, -1, -1):
				var tpath := anim.track_get_path(i)
				var bone := String(tpath.get_subname(0)) if tpath.get_subname_count() > 0 else ""
				var ttype := anim.track_get_type(i)
				if bone == "" or not map.has(bone):
					anim.remove_track(i)
					continue
				var new_path: String = prefix + ":" + String(map[bone])
				if ttype == Animation.TYPE_ROTATION_3D:
					if clip_legs_rest and (LEG_BONES.has(bone) or bone == "pelvis"):
						anim.remove_track(i)
					else:
						anim.track_set_path(i, NodePath(new_path))
				elif ttype == Animation.TYPE_POSITION_3D and bone == "pelvis":
					anim.track_set_path(i, NodePath(new_path))
				else:
					anim.remove_track(i)
			# pass 2: joint-position retarget (see header comment)
			var src_rot := {}   # source bone -> source rotation track idx
			var src_pos := {}   # source bone -> source position track idx
			var tgt_rot := {}   # source bone -> converted track idx in anim
			for i in range(src_anim.get_track_count()):
				var tp := src_anim.track_get_path(i)
				if tp.get_subname_count() == 0:
					continue
				var bn := String(tp.get_subname(0))
				if not map.has(bn):
					continue
				var tt := src_anim.track_get_type(i)
				if tt == Animation.TYPE_ROTATION_3D:
					src_rot[bn] = i
				elif tt == Animation.TYPE_POSITION_3D:
					src_pos[bn] = i
			for i in range(anim.get_track_count()):
				if anim.track_get_type(i) != Animation.TYPE_ROTATION_3D:
					continue
				var tp := anim.track_get_path(i)
				if tp.get_subname_count() == 0:
					continue
				var bn := String(tp.get_subname(0))
				if map_r.has(bn):
					tgt_rot[map_r[bn]] = i
			# records for every mapped bone (tracked or not: untracked
			# intermediates still anchor their children at their own rest)
			var recs := {}
			for src_bn in map:
				var si: int = ps.find_bone(src_bn)
				var di: int = skel.find_bone(map[src_bn])
				if si < 0 or di < 0:
					continue
				var kids: Array = []
				for j in range(ps.get_bone_count()):
					if ps.get_bone_parent(j) == si:
						var cn := String(ps.get_bone_name(j))
						if not map.has(cn) or skel.find_bone(map[cn]) < 0:
							continue
						if SPINE_BONES.has(src_bn) and not (SPINE_BONES.has(cn) or cn.begins_with("neck") or cn.begins_with("head")):
							continue
						kids.append(cn)
				var open_end := false
				for j2 in range(ps.get_bone_count()):
					if ps.get_bone_parent(j2) == si and not map.has(String(ps.get_bone_name(j2))):
						open_end = true
						break
				recs[src_bn] = {"si": si, "di": di, "kids": kids, "tracked": src_rot.has(src_bn), "open_end": open_end}
			var order: Array = recs.keys()
			order.sort_custom(func(a: String, c: String) -> bool:
				return _depth(ps, a) < _depth(ps, c))
			# rest anchors for the root's translation scaling
			var srest_w := Vector3.ZERO
			var drest_w := Vector3.ZERO
			var root_bn: String = order[0] if order.size() > 0 else ""
			if root_bn != "":
				srest_w = _src_joint_pos(ps, {}, {}, src_anim, recs[root_bn]["si"], 0.0)
				drest_w = _joint_rest_pos(skel, recs[root_bn]["di"])
				# drop every mapped bone's copied position track except the
				# root: non-root bone positions come from the rig's own rest
				# offsets, driven by rotations only. Keeping the source-scale
				# values made playback teleport bones to source-frame
				# positions (the flared-forearm look).
				var drop := []
				for i in range(anim.get_track_count()):
					if anim.track_get_type(i) != Animation.TYPE_POSITION_3D:
						continue
					var tp := anim.track_get_path(i)
					var bn2 := String(tp.get_subname(0)) if tp.get_subname_count() > 0 else ""
					if bn2 != "" and recs.has(bn2) and bn2 != root_bn:
						drop.push_back(i)
				drop.sort()
				drop.reverse()
				for i in drop:
					anim.remove_track(i)
			for bn in order:
				var rec: Dictionary = recs[bn]
				var tti: int = (tgt_rot[bn] if tgt_rot.has(bn) else -1) if rec["tracked"] else -1
				var n_keys := anim.track_get_key_count(tti) if tti >= 0 else 0
				# source chain root-first, up to the skeleton's topmost ancestor
				var s_chain: Array = []
				var j: int = rec["si"]
				while j >= 0:
					s_chain.push_front(j)
					j = ps.get_bone_parent(j)
				# rig parent chain root-first (excludes the bone itself)
				var t_chain_p: Array = []
				var pj: int = skel.get_bone_parent(rec["di"])
				while pj >= 0:
					t_chain_p.push_front(pj)
					pj = skel.get_bone_parent(pj)
				for k in range(n_keys):
					var t: float = anim.track_get_key_time(tti, k)
					# source world rotation and position of this bone at t
					var rs := Quaternion.IDENTITY
					var sp := Vector3.ZERO
					var bsi: int = rec["si"]
					for sj in s_chain:
						var jn := String(ps.get_bone_name(sj))
						var org: Vector3 = (Vector3(src_anim.position_track_interpolate(src_pos[jn], t)) if src_pos.has(jn) else ps.get_bone_rest(sj).origin)
						sp = sp + (rs * org)
						if sj == bsi:
							break
						var loc: Quaternion
						if src_rot.has(jn):
							loc = Quaternion(src_anim.rotation_track_interpolate(src_rot[jn], t))
						else:
							loc = ps.get_bone_rest(sj).basis.get_rotation_quaternion()
						rs = rs * loc
					# rig playback state of the parent chain at t
					var wq := Quaternion.IDENTITY
					for tj in t_chain_p:
						var pn := String(skel.get_bone_name(tj))
						var ploc: Quaternion
						if map_r.has(pn) and tgt_rot.has(map_r[pn]):
							ploc = Quaternion(anim.rotation_track_interpolate(tgt_rot[map_r[pn]], t))
						else:
							ploc = skel.get_bone_rest(tj).basis.get_rotation_quaternion()
						wq = wq * ploc
					# solve this bone's world rotation
					var world_q: Quaternion
					if rec["kids"].is_empty() or rec.get("open_end", false):
						# leaf, or the chain continues past the map (a neck under
						# the last spine bone): carry the source's world orientation
						# over instead of aiming at the limb kids
						world_q = rs
					else:
						var vs: Array = []
						var us: Array = []
						for cn in rec["kids"]:
							var ci: int = ps.find_bone(cn)
							var tci: int = skel.find_bone(map[cn])
							var v: Vector3 = skel.get_bone_rest(tci).origin
							var u: Vector3 = (_src_joint_pos(ps, src_rot, src_pos, src_anim, ci, t) - sp) * ratio
							if v.length() < 0.0001 or u.length() < 0.0001:
								continue
							vs.append(v.normalized())
							us.append(u.normalized())
						if vs.size() == 1:
							world_q = _swing(vs[0], us[0])
						elif vs.size() > 1:
							world_q = _horn(vs, us)
						else:
							world_q = rs
						if not world_q.is_finite() or world_q.length() < 0.5:
							world_q = rs
					var local_q: Quaternion = (wq.inverse() * world_q) if not t_chain_p.is_empty() else world_q
					if tti >= 0:
						anim.track_set_key_value(tti, k, local_q)
				# root translation: re-anchor at the rig's own rest height so
				# the body neither sinks nor floats (keys at their own times)
				if bn == root_bn and src_pos.has(bn):
					var pos_tti := -1
					for i in range(anim.get_track_count()):
						var tp := anim.track_get_path(i)
						if anim.track_get_type(i) == Animation.TYPE_POSITION_3D and tp.get_subname_count() > 0 and String(tp.get_subname(0)) == map[bn]:
							pos_tti = i
							break
					if pos_tti >= 0:
						for k in range(anim.track_get_key_count(pos_tti)):
							var t: float = anim.track_get_key_time(pos_tti, k)
							var anchored: Vector3 = drest_w + (_src_joint_pos(ps, src_rot, src_pos, src_anim, recs[bn]["si"], t) - srest_w) * ratio
							anim.track_set_key_value(pos_tti, k, anchored)
			# arms-down tuck for the plain standing idles: every standing idle
			# in these packs holds the upper arms ~25 deg off vertical with
			# bent elbows (the library's house style), which reads as "arms
			# held up" on these short-limbed rigs at slice scale. Rotate each
			# upper arm toward straight-down in world space; the children
			# follow rigidly, so the elbow bend survives, and the leftover
			# sway is amplified so the idle reads alive at game scale.
			if clip_legs_rest:
				var sway_gain := 2.0
				var hang_target := deg_to_rad(12.0)
				for ua in ["upperarm_l", "upperarm_r"]:
					var child_src: String = "lowerarm_l" if String(ua) == "upperarm_l" else "lowerarm_r"
					if not tgt_rot.has(ua) or not recs.has(ua) or not map.has(child_src):
						continue
					var ua_tti: int = tgt_rot[ua]
					var ua_di: int = recs[ua]["di"]
					var el_di: int = skel.find_bone(map[child_src])
					var chain: Array = []
					var pj2: int = skel.get_bone_parent(ua_di)
					while pj2 >= 0:
						chain.push_front(pj2)
						pj2 = skel.get_bone_parent(pj2)
					var n_k: int = anim.track_get_key_count(ua_tti)
					if n_k < 1:
						continue
					var tucks: Array = []
					var theta0: float = -1.0
					for k2 in range(n_k):
						var t2: float = anim.track_get_key_time(ua_tti, k2)
						var sp2: Vector3 = _world_at(skel, anim, ua_di, t2)["p"]
						var ep2: Vector3 = _world_at(skel, anim, el_di, t2)["p"]
						var d2: Vector3 = ep2 - sp2
						if d2.length() < 0.0001:
							tucks.append(Quaternion.IDENTITY)
							continue
						d2 = d2.normalized()
						var th2: float = d2.angle_to(Vector3(0, -1, 0))
						if theta0 < 0.0:
							theta0 = th2
							if theta0 > deg_to_rad(40.0):
								break
						var target: float = clampf(hang_target + (th2 - theta0) * sway_gain, deg_to_rad(2.0), deg_to_rad(40.0))
						var delta: float = th2 - target
						var nax: Vector3 = d2.cross(Vector3(0, -1, 0))
						if delta <= 0.0001 or nax.length() < 0.0001:
							tucks.append(Quaternion.IDENTITY)
						else:
							tucks.append(Quaternion(nax.normalized(), delta))
					if theta0 < 0.0 or theta0 > deg_to_rad(40.0):
						continue
					for k2 in range(n_k):
						var t3: float = anim.track_get_key_time(ua_tti, k2)
						var wq3 := Quaternion.IDENTITY
						for tj3 in chain:
							var pn3 := String(skel.get_bone_name(tj3))
							var ploc3: Quaternion
							if map_r.has(pn3) and tgt_rot.has(map_r[pn3]):
								ploc3 = Quaternion(anim.rotation_track_interpolate(tgt_rot[map_r[pn3]], t3))
							else:
								ploc3 = skel.get_bone_rest(tj3).basis.get_rotation_quaternion()
							wq3 = wq3 * ploc3
						var loc3: Quaternion = Quaternion(anim.rotation_track_interpolate(ua_tti, k2))
						anim.track_set_key_value(ua_tti, k2, wq3.inverse() * (tucks[k2] * (wq3 * loc3)))
			anim.loop_mode = Animation.LOOP_LINEAR if wanted[clip] else Animation.LOOP_NONE
			if lib.has_animation(clip):
				lib.remove_animation(clip)
			lib.add_animation(clip, anim)
			added += 1
		inst.free()
	return {"added": added, "missing": missing}


# ---- proton wand (Dunc's v3, Dec 21, Steve-approved) ----
# Grip-origin, tip along -Z, sized for the 1.0-unit rigs. The GLB landed with
# its basecolor JPEG shredded mid-file (the normal + metalRough PNGs survived,
# re-pointed), so PROVISIONAL_WAND_MATERIAL flat-shades it in the squad's
# gunmetal recolor until Dunc re-exports with intact textures.
const PROVISIONAL_WAND_MATERIAL := false
const WAND_SCENE := "res://models/proton_wand_v3.glb"
# Dunc's v3 wand is authored ~1.9 units long (muzzle at -X, cable-port rear at
# +X), centered at the origin, while the hand socket aims the node's -Z. At
# scale 1.0 it rode as a ~2m beam sideways across each buster (Steve's Dec 22
# screenshot); 0.28 brings it to a ~0.5m prop and the mesh rotation points the
# muzzle along the aim.
const WAND_SCALE := 0.28
# mesh shift along the node's aim axis: raw +0.35 (the grip area) x scale
const WAND_GRIP_Z := -0.098
# [hand bone, grip distance down the bone]: Winston's rig has no wrist bones,
# so his wand rides the forearm leaf (palm sits ~0.17 down the bone).
# Cast v2 carries authored socket nodes: the wand grips at hand_wand_socket
# (Ray's is his LEFT hand, the others' right — locked by Dunc), so placement
# no longer rides wrist-bone math. The aim still rides the forearm line (the
# hand axis flips skyward mid-walk, which pointed the wand at the ceiling).
const WAND_SOCKET := "hand_wand_socket"
const WAND_FOREARM := {"Peter": "RightForeArm", "Ray": "LeftForeArm", "Egon": "RightForeArm", "Winston": "RightForeArm"}
# The squad rigs carry the source mocap's own baked wand geometry (weighted to
# prop bones bone_24..bone_31, hanging static at the right hip); collapse it so
# the new wand is the only one.
const WAND_OLD_BONES := ["bone_24", "bone_25", "bone_26", "bone_27", "bone_28", "bone_29", "bone_30", "bone_31"]

# Poses where the forearm line reads wrong: Peter's crossed-arms idle leaves
# the forearm pointing across the chest, so the wand hangs down-forward there
# instead of spearing out sideways. Keys are converted (ual/) clip names.
const WAND_TIP_OVERRIDE := {"ual/Idle_FoldArms_Loop": Vector3(0.0, -1.0, 0.35)}

static func update_wand(n: Node3D) -> void:
	if not n.has_meta("wand"):
		return
	var wand: Node3D = n.get_meta("wand")
	if not is_instance_valid(wand):
		return
	var sock_path: NodePath = n.get_meta("wand_socket", NodePath())
	var socket: Node3D = n.get_node_or_null(sock_path) if sock_path != NodePath() else null
	if socket == null:
		return
	var cur := ""
	var ap: AnimationPlayer = _find_anim(n)
	if ap != null:
		cur = String(ap.current_animation)
	var sock_basis: Basis = socket.global_transform.basis.orthonormalized()
	var char_basis: Basis = n.global_transform.basis.orthonormalized()
	# hand_wand_socket local -Z is the authored wand tip direction.
	var sock_dir: Vector3 = (-sock_basis.z).normalized()
	var bname: String = String(n.get_meta("wand_buster_name", ""))
	# +1.0 for Right-handed (Peter/Egon/Winston): wand crosses from Right hip (-X) to Left chest (+X)
	# -1.0 for Left-handed (Ray): mirrored across from Left hip (+X) to Right chest (-X)
	var side: float = -1.0 if bname == "Ray" else 1.0
	var dir: Vector3 = sock_dir
	if cur != "" and WAND_TIP_OVERRIDE.has(cur):
		dir = (char_basis * WAND_TIP_OVERRIDE[cur]).normalized()
	elif cur in ["Aim", "ual/Pistol_Aim_Neutral"]:
		# Two-handed firing brace: muzzle locked cleanly forward and slightly upward toward target
		var aim_dir := (char_basis * Vector3(side * 0.12, 0.20, 0.97).normalized()).normalized()
		dir = sock_dir.lerp(aim_dir, 0.90).normalized()
	elif cur in ["Idle", "Observe"]:
		# Iconic Ghostbusters two-handed diagonal stance across waist/mid-chest, angled ~24 deg upward
		var iconic_dir := (char_basis * Vector3(side * 0.54, 0.42, 0.73).normalized()).normalized()
		dir = iconic_dir
	elif cur == "Walk":
		# Natural diagonal ready carry while moving
		var walk_dir := (char_basis * Vector3(side * 0.36, 0.20, 0.91).normalized()).normalized()
		dir = sock_dir.lerp(walk_dir, 0.80).normalized()
	elif cur in ["Interact", "Kneel", "Yes"]:
		var act_dir := (char_basis * Vector3(side * 0.32, 0.16, 0.93).normalized()).normalized()
		dir = sock_dir.lerp(act_dir, 0.75).normalized()
	# Two-handed stances (Idle / Aim): run the barrel straight from the rear grip
	# (hand_wand_socket) through the front support hand (hand_support_target), so the
	# forward barrel sits dead centre in the support palm (Steve: "hands don't quite
	# hold the barrels"). Only when the support hand is ahead of the grip along the
	# barrel (>= 8 cm) and within a natural two-hand span.
	if cur in ["Idle", "Aim", "Walk", "Stomp"]:
		var sup_path: NodePath = n.get_meta("wand_support", NodePath())
		var support: Node3D = n.get_node_or_null(sup_path) if sup_path != NodePath() else null
		if support == null:
			support = _find_socket(n, "hand_support_target")
			if support != null:
				n.set_meta("wand_support", support.get_path())
		if support != null:
			var to_support: Vector3 = support.global_position - socket.global_position
			var span := to_support.length()
			if span > 0.08 and span < 0.40:
				dir = to_support / span
	# Firing (Stream / wrangle): the Aim clip holds the wand up beside the head,
	# and the grip->support line then runs up-and-across (~46 deg off forward,
	# ~28 deg up), so from the tactical back camera the barrel reads as stuck
	# straight up in the air (Steve, Dec 22). While firing, swing the barrel
	# from the rear grip straight at Slimer instead; the grip stays pinned to
	# hand_wand_socket, so the wand never leaves the hand.
	if n.has_meta("wand_aim_target"):
		var tgt: Vector3 = n.get_meta("wand_aim_target")
		var to_tgt: Vector3 = tgt - socket.global_transform.origin
		if to_tgt.length() > 0.05:
			dir = to_tgt.normalized()
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.98:
		up = Vector3.RIGHT
	var pos: Vector3 = socket.global_transform.origin
	wand.global_transform = Transform3D(Basis.looking_at(dir, up), pos)
	# Keep Proton Pack locked to pack_socket (top_level so it never distorts grounding AABB)
	if n.has_meta("pack") and n.has_meta("pack_socket"):
		var pk: Node3D = n.get_meta("pack")
		var psock: Node3D = n.get_node_or_null(n.get_meta("pack_socket"))
		if is_instance_valid(pk) and psock != null:
			var pbasis: Basis = psock.global_transform.basis.orthonormalized()
			pk.global_transform = Transform3D(pbasis, psock.global_transform.origin)
	# Keep PKE Meter locked to dominant hand during Scan + pulse its emissive lights
	if n.has_meta("pke"):
		var pke: Node3D = n.get_meta("pke")
		if is_instance_valid(pke) and pke.visible:
			var pke_dir: Vector3 = (char_basis * Vector3(side * 0.12, 0.28, 0.95).normalized()).normalized()
			pke.global_transform = Transform3D(Basis.looking_at(pke_dir, Vector3.UP), pos)
			# PKE pulse is driven by slice_play via ParanormalVfx.update_pke (proximity-aware)

static func attach_wand(n: Node3D, buster_name: String) -> bool:
	var f_bone: String = WAND_FOREARM.get(buster_name, "")
	var skel: Skeleton3D = _find_skel(n)
	if skel == null or f_bone == "" or skel.find_bone(f_bone) < 0:
		return false
	var socket: Node3D = _find_socket(n, WAND_SOCKET)
	if socket == null:
		return false
	if n.has_meta("wand"):
		return true
	var ps: PackedScene = load(WAND_SCENE)
	if ps == null:
		return false
	var wand: Node3D = ps.instantiate()
	wand.name = "wand_prop"
	var wmesh: Node3D = wand.get_node_or_null("Mesh")
	if wmesh:
		# scale AND the axis correction live on the mesh child, never on the
		# wand node: update_wand() rewrites the wand's global transform every
		# frame, which wipes any scale parked on the node itself (the wands
		# rode full-size again, Steve's Dec 22 second screenshot)
		wmesh.rotation = Vector3(0.0, -PI / 2.0, 0.0)
		wmesh.scale = Vector3.ONE * WAND_SCALE
		# grip, not balance point: the raw mesh is centered, so the fist held
		# the middle with the tail running past the shoulder. The grip area
		# sits ~0.35 raw units back of center, so shift the mesh forward until
		# the grip lands in the hand: muzzle ~0.36 out front, tail ~0.17 behind
		wmesh.position = Vector3(0.0, 0.0, WAND_GRIP_Z)
	n.add_child(wand)
	wand.top_level = true
	# top-level still: update_wand() parks the grip at Dunc's hand_wand_socket
	# every frame and aims along the forearm line, so the walk cycle can't
	# fling the tip at the ceiling.
	n.set_meta("wand", wand)
	n.set_meta("wand_buster_name", buster_name)
	n.set_meta("wand_forearm", f_bone)
	n.set_meta("wand_socket", socket.get_path())
	n.set_meta("wand_grip", 0.0)
	ParanormalVfx.setup_wand_lights(wand)
	update_wand(n)
	if PROVISIONAL_WAND_MATERIAL:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.24, 0.25, 0.27)
		m.metallic = 0.15
		m.roughness = 0.65
		var stack: Array = [wand]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			if cur is MeshInstance3D:
				(cur as MeshInstance3D).material_override = m
			for kid in cur.get_children():
				stack.append(kid)
	# collapse the baked wand only where the source export actually has it
	# (Peter's 32-bone rig; Egon/Ray lack the chain, Winston's bone_27+ are fingers)
	if skel.find_bone("bone_24") >= 0:
		for bn in WAND_OLD_BONES:
			var bi := skel.find_bone(bn)
			if bi >= 0:
				skel.set_bone_pose_scale(bi, Vector3.ONE * 0.001)
	return true


# ---- proton pack + PKE meter v2 (Duncan's approved props) ----
const PACK_SCENE := "res://models/proton_pack.glb"
const PACK_SCALE := 0.72
const PACK_LIFT_Y := -0.05   # was -0.14 (Steve, Dec 22: raise packs ~0.09 onto the shoulder blades)
const PKE_SCENE := "res://models/pke_meter_v2.glb"
const PKE_SCALE := 1.25

static func attach_pack(n: Node3D) -> bool:
	if n.has_meta("pack"):
		return true
	var psock: Node3D = _find_socket(n, "pack_socket")
	if psock == null:
		return false
	var ps: PackedScene = load(PACK_SCENE)
	if ps == null:
		return false
	var pack: Node3D = ps.instantiate()
	pack.name = "pack_prop"
	# Scale lives on child nodes so top-level global_transform sync never wipes it
	for ch in pack.get_children():
		if ch is Node3D:
			(ch as Node3D).scale = Vector3.ONE * PACK_SCALE
			# raised +0.09 from the old -0.14 so the pack rides the upper/mid
			# back across the shoulder blades instead of sagging to the waist
			# (Steve, Dec 22). Cyclotron / power-cell LEDs are children of the
			# proton_pack mesh, so they ride up with it.
			(ch as Node3D).position = Vector3(0.0, PACK_LIFT_Y, 0.0)
	n.add_child(pack)
	pack.top_level = true
	n.set_meta("pack", pack)
	n.set_meta("pack_socket", psock.get_path())
	var pbasis: Basis = psock.global_transform.basis.orthonormalized()
	pack.global_transform = Transform3D(pbasis, psock.global_transform.origin)
	ParanormalVfx.setup_pack_lights(pack)
	return true

static func attach_pke(n: Node3D) -> bool:
	if n.has_meta("pke"):
		return true
	var ps: PackedScene = load(PKE_SCENE)
	if ps == null:
		return false
	var pke: Node3D = ps.instantiate()
	pke.name = "pke_prop"
	for ch in pke.get_children():
		if ch is Node3D:
			(ch as Node3D).scale = Vector3.ONE * PKE_SCALE
			(ch as Node3D).rotation = Vector3(deg_to_rad(-20.0), PI, 0.0)
	# Prepare emissive materials on Duncan's 8 PKE light meshes for live blinking
	var light_mats: Array = []
	var st: Array = [pke]
	while not st.is_empty():
		var cur: Node = st.pop_back()
		if cur is MeshInstance3D:
			var nm := String(cur.name)
			if nm.begins_with("Light_"):
				var mi := cur as MeshInstance3D
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var em := StandardMaterial3D.new()
				em.emission_enabled = true
				if nm.contains("Amber"):
					em.albedo_color = Color(1.0, 0.72, 0.15)
					em.emission = Color(1.0, 0.68, 0.12)
				elif nm.contains("Wing") or nm.contains("Crown"):
					em.albedo_color = Color(0.25, 1.0, 0.45)
					em.emission = Color(0.25, 1.0, 0.45)
				else:
					em.albedo_color = Color(0.35, 1.0, 0.65)
					em.emission = Color(0.30, 1.0, 0.55)
				em.emission_energy_multiplier = 2.4
				mi.material_override = em
				light_mats.append(em)
		for k in cur.get_children():
			st.append(k)
	pke.set_meta("pke_light_mats", light_mats)
	pke.visible = false
	n.add_child(pke)
	pke.top_level = true
	n.set_meta("pke", pke)
	return true

static func set_pke_active(n: Node3D, active: bool) -> void:
	if n == null:
		return
	var wand: Node3D = n.get_meta("wand") if n.has_meta("wand") else null
	var pke: Node3D = n.get_meta("pke") if n.has_meta("pke") else null
	if wand != null and is_instance_valid(wand):
		wand.visible = not active
	if pke != null and is_instance_valid(pke):
		pke.visible = active
		var ap: AnimationPlayer = _find_anim(pke)
		if ap != null:
			if active:
				var scan_nm: String = "Scan" if ap.has_animation("Scan") else ("Scan_Loop" if ap.has_animation("Scan_Loop") else "")
				if ap.has_animation("Open"):
					ap.play("Open")
					if scan_nm != "":
						ap.get_animation(scan_nm).loop_mode = Animation.LOOP_LINEAR
						ap.queue(scan_nm)
				elif scan_nm != "":
					ap.get_animation(scan_nm).loop_mode = Animation.LOOP_LINEAR
					ap.play(scan_nm)
			else:
				if ap.has_animation("Close"):
					ap.play("Close")

static func _pulse_pke_lights(pke: Node3D) -> void:
	var mats: Array = pke.get_meta("pke_light_mats", [])
	if mats.is_empty():
		return
	var t: float = float(Time.get_ticks_msec()) * 0.008
	for i in range(mats.size()):
		var m := mats[i] as StandardMaterial3D
		if m != null:
			var wave: float = 0.5 + 0.5 * sin(t + float(i) * 0.9)
			m.emission_energy_multiplier = 0.8 + 2.8 * wave
