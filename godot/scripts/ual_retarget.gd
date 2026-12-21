extends Object
class_name UALRetarget

# Runtime retarget: maps the UAL standard-rig packs (65 bones, ActorCore/
# Mixamo-style snake_case) onto the Ludo squad rigs (Pelvis/Spine1..3, L_/R_
# chains) so the four busters get real movement from the packs Steve shipped
# (commit 9610c87). Rest poses differ, so every rotation track is carried
# through a WORLD-frame rest map: each bone's pose delta is re-expressed from
# the source rig's world rest frame into the target rig's, which keeps limb
# deltas on their own axes even when the two rigs bind their chains
# differently (the local-rest shortcut twisted the arms; Steve's Dec 21 ask).
# Root translation gets a height ratio; bones the target rig lacks (fingers,
# leaf bones, Winston's wrists) drop out. Proportions still differ, so hands
# may sit a touch off.

const BONE_MAP := {
	"pelvis": "Pelvis",
	"spine_01": "Spine1", "spine_02": "Spine2", "spine_03": "Spine3",
	"neck_01": "Neck", "Head": "Head",
	"clavicle_l": "L_Collar", "upperarm_l": "L_Shoulder", "lowerarm_l": "L_Elbow", "hand_l": "L_Wrist",
	"clavicle_r": "R_Collar", "upperarm_r": "R_Shoulder", "lowerarm_r": "R_Elbow", "hand_r": "R_Wrist",
	"thigh_l": "L_Hip", "calf_l": "L_Knee", "foot_l": "L_Ankle", "ball_l": "L_Foot",
	"thigh_r": "R_Hip", "calf_r": "R_Knee", "foot_r": "R_Ankle", "ball_r": "R_Foot",
}

static func _find_anim(n: Node) -> AnimationPlayer:
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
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

# World rest rotation for every bone, composed down the parent chain. The
# correction math works in world space so cross-rig bind differences cancel.
static func _world_rests(skel: Skeleton3D) -> Dictionary:
	var out := {}
	for i in range(skel.get_bone_count()):
		var local_q: Quaternion = skel.get_bone_rest(i).basis.get_rotation_quaternion()
		var p := skel.get_bone_parent(i)
		out[i] = (out[p] * local_q) if (p >= 0 and out.has(p)) else local_q
	return out

# The rig's native (non-ual) clip - the walk loop the Ludo models ship with.
static func native_clip(ap: AnimationPlayer) -> String:
	for nm in ap.get_animation_list():
		var name: String = String(nm)
		if not String(name).begins_with("ual/"):
			return String(name)
	return ""

static func retarget(buster: Node3D, pack_paths: Array, wanted: Dictionary) -> Dictionary:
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
	var lib: AnimationLibrary
	if ap.has_animation_library("ual"):
		lib = ap.get_animation_library("ual")
	else:
		lib = AnimationLibrary.new()
		ap.add_animation_library("ual", lib)
	var added := 0
	var missing: Array = []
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
		# world-frame rest map + root ratio. For each mapped bone the pose
		# delta D_s (relative to the source rest frame) becomes
		# D_t = M * D_s * M^-1 with M = Wd_rest(bone)^-1 * Ws_rest(bone), and
		# the track value transforms as local_t = L * local_s * M^-1 with
		# L = Wd_rest(parent)^-1 * Ws_rest(parent).
		var sw := _world_rests(ps)
		var tw := _world_rests(skel)
		var corr_l := {}
		var corr_m := {}
		for src in map:
			var si: int = ps.find_bone(src)
			var di: int = skel.find_bone(map[src])
			if si < 0 or di < 0:
				continue
			var sp: int = ps.get_bone_parent(si)
			var dp: int = skel.get_bone_parent(di)
			var wd_p: Quaternion = tw[dp] if dp >= 0 else Quaternion.IDENTITY
			var ws_p: Quaternion = sw[sp] if sp >= 0 else Quaternion.IDENTITY
			corr_l[src] = wd_p.inverse() * ws_p
			corr_m[src] = (tw[di].inverse() * sw[si]).inverse()
		var ri: int = ps.find_bone("pelvis")
		var di2: int = skel.find_bone(map["pelvis"]) if map.has("pelvis") else -1
		var ratio := 1.0
		var drest := Vector3.ZERO
		var srest := Vector3.ZERO
		if ri >= 0 and di2 >= 0:
			drest = skel.get_bone_rest(di2).origin
			srest = ps.get_bone_rest(ri).origin
			ratio = drest.length() / maxf(srest.length(), 0.0001)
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
			for i in range(anim.get_track_count() - 1, -1, -1):
				var tpath := anim.track_get_path(i)
				var bone := String(tpath.get_subname(0)) if tpath.get_subname_count() > 0 else ""
				var ttype := anim.track_get_type(i)
				if bone == "" or not map.has(bone):
					anim.remove_track(i)
					continue
				var new_path: String = prefix + ":" + String(map[bone])
				if ttype == Animation.TYPE_ROTATION_3D:
					anim.track_set_path(i, NodePath(new_path))
					var ql: Quaternion = corr_l[bone]
					var qm: Quaternion = corr_m[bone]
					for k in range(anim.track_get_key_count(i)):
						var v: Quaternion = anim.track_get_key_value(i, k)
						anim.track_set_key_value(i, k, ql * v * qm)
				elif ttype == Animation.TYPE_POSITION_3D and bone == "pelvis":
					anim.track_set_path(i, NodePath(new_path))
					for k in range(anim.track_get_key_count(i)):
						var pv: Vector3 = anim.track_get_key_value(i, k)
						anim.track_set_key_value(i, k, drest + (pv - srest) * ratio)
				else:
					anim.remove_track(i)
			anim.loop_mode = Animation.LOOP_LINEAR if wanted[clip] else Animation.LOOP_NONE
			if lib.has_animation(clip):
				lib.remove_animation(clip)
			lib.add_animation(clip, anim)
			added += 1
		inst.free()
	return {"added": added, "missing": missing}
