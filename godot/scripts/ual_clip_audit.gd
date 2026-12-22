extends SceneTree
# CLIP AUDIT - the intake gate for candidate animations. Run headless:
#   Godot --headless --path . --script scripts/ual_clip_audit.gd
# For every wired clip on every rig it samples the pose at four points and
# reports pelvis height, ankle height (floor breach), torso lean, forearm
# elevation (the wand-sky check), and flags anything that would look wrong
# in play BEFORE it reaches a build. Wire only clips that audit clean, or
# wire them with the damping/overrides the flags call for.
const UalRetarget := preload("res://scripts/ual_retarget.gd")
const PACKS := ["res://animation/UAL1_Standard.glb", "res://animation/UAL2_Standard.glb"]
const AUDIT := {
	"peter": ["Idle_Loop", "Idle_FoldArms_Loop", "Idle_Torch_Loop", "Pistol_Aim_Neutral", "Yes", "Interact", "Fixing_Kneeling"],
	"ray": ["Idle_Loop", "Idle_Torch_Loop", "Pistol_Aim_Neutral", "Yes", "Interact", "Fixing_Kneeling"],
	"egon": ["Idle_Loop", "Idle_Torch_Loop", "Pistol_Aim_Neutral", "Yes", "Interact", "Fixing_Kneeling"],
	"winston": ["Idle_Loop", "Idle_Torch_Loop", "Pistol_Aim_Neutral", "Yes", "Interact", "Fixing_Kneeling"],
}
func _init() -> void:
	print("CLIP AUDIT (pelvis/ankle/head in model units, lean/fup degrees)")
	for rig in AUDIT:
		var n: Node3D = (load("res://models/%s.glb" % rig) as PackedScene).instantiate()
		root.add_child(n)
		var skel: Skeleton3D = UalRetarget._find_skel(n)
		var clips: Dictionary = {}
		for c in AUDIT[rig]:
			clips[c] = true
		var wired: Dictionary = UalRetarget.retarget(n, PACKS, clips, {"legs_rest": true})
		var ap: AnimationPlayer = UalRetarget._find_anim(n)
		var rest_pel: float = skel.get_bone_global_rest(skel.find_bone("Hips")).origin.y
		var rest_head: float = skel.get_bone_global_rest(skel.find_bone("Head")).origin.y
		var rest_ank: float = skel.get_bone_global_rest(skel.find_bone("RightFoot")).origin.y
		print("-- %s (rest pelv=%.3f head=%.3f ank=%.3f) converted=%d" % [rig, rest_pel, rest_head, rest_ank, int(wired.get("added", 0))])
		for clip in AUDIT[rig]:
			var cn: String = "ual/" + clip
			if not ap.has_animation(cn):
				print("%s %-20s MISSING" % [rig, clip])
				continue
			var a: Animation = ap.get_animation(cn)
			ap.play(cn)
			var pel_min := 999.0
			var ank_min := 999.0
			var head_min := 999.0
			var lean_max := 0.0
			var f_up_max := -1.0
			for f in [0.0, 0.33, 0.66, 0.95]:
				ap.seek(f * a.length, true)
				await process_frame
				await process_frame
				var pel: Vector3 = skel.get_bone_global_pose(skel.find_bone("Hips")).origin
				var hd: Vector3 = skel.get_bone_global_pose(skel.find_bone("Head")).origin
				pel_min = minf(pel_min, pel.y)
				head_min = minf(head_min, hd.y)
				for abn in ["LeftFoot", "RightFoot"]:
					var bi2: int = skel.find_bone(abn)
					if bi2 >= 0:
						ank_min = minf(ank_min, skel.get_bone_global_pose(bi2).origin.y)
				var s3: Vector3 = skel.get_bone_global_pose(skel.find_bone("Spine")).origin
				lean_max = maxf(lean_max, rad_to_deg(acos(clampf((s3 - pel).normalized().y, -1.0, 1.0))))
				var ebi: int = skel.find_bone("RightForeArm")
				var wbi: int = skel.find_bone("RightHand")
				var fdir: Vector3
				if wbi >= 0:
					fdir = skel.get_bone_global_pose(wbi).origin - skel.get_bone_global_pose(ebi).origin
				else:
					fdir = skel.get_bone_global_pose(ebi).basis.y
				f_up_max = maxf(f_up_max, fdir.normalized().y)
			var flags: Array = []
			if ank_min < rest_ank - 0.05:
				flags.append("floor_breach")
			if head_min < 0.55 * rest_head:
				flags.append("deep_fold")
			if f_up_max > 0.30:
				flags.append("wand_sky")
			if pel_min < rest_pel - 0.12:
				flags.append("pelvis_drop")
			print("%s %-20s pelv=%+.3f ank=%+.3f head=%+.3f lean=%3.0f fup=%+.2f %s" % [rig, clip, pel_min, ank_min, head_min, lean_max, f_up_max, ",".join(flags) if not flags.is_empty() else "ok"])
		n.free()
	quit()
