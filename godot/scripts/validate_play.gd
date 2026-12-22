extends SceneTree
# Headless gate for the playable Phase 1 slice. Boots the play layer with
# force=true (the scene's own handoff is display-only), then drives the full
# loop end to end off the STATE layer: hunt actions, reveal, drain, spring,
# invoice math, and the Disturbance Clock's own-manifestation path.
# RESULT OK (0 fails) is the pass bar.

var fails := 0
const UalRetarget := preload("res://scripts/ual_retarget.gd")

func chk(cond: bool, label: String) -> void:
	if cond:
		print("PASS " + label)
	else:
		fails += 1
		print("FAIL " + label)

func _init() -> void:
	_run()

func _run() -> void:
	var scene := load("res://scenes/sedgewick3d.tscn") as PackedScene
	var inst := scene.instantiate()
	root.add_child(inst)
	for i in range(80):
		await process_frame
	var play: Node = inst.get_node("Play")
	if play:
		play.begin_play(inst, true)
	for i in range(30):
		await process_frame
	chk(play != null and play.get("playing"), "play layer booted (forced)")
	if play == null or not play.get("playing"):
		print("RESULT FAIL (%d fails)" % fails)
		quit(1)
		return
	var G: Dictionary = play.get("G")
	chk(G.mode == "hunt" and G.mode_action == "move", "starts in hunt/move")
	chk(G.busters.size() == 4, "four busters spawned")
	chk(G.furn.size() == 11, "furniture catalog built (11 props; the piano is on the painted stage, off the board)")
	chk(G.hunt.residual.size() == 2, "two residual reads seeded")
	var hide: Dictionary = G.hunt.hide
	var in_cand := false
	for c in play.HIDE_CANDIDATES:
		if c[0] == hide.x and c[1] == hide.y:
			in_cand = true
	chk(in_cand, "hide spot drawn from the locked candidates")
	# move: Peter to (4,8) — legal, clear
	var ev: Array = play.apply_move(0, 4, 8)
	chk(ev.size() > 0 and G.busters[0].ap == 1, "move consumed an AP")
	chk(G.busters[0].x == 4 and G.busters[0].y == 8, "buster moved to (4,8)")
	var ev2: Array = play.apply_move(0, 7, 1)
	chk(ev2.size() == 1 and ev2[0].kind == "status", "move into the buffet refused")
	var ev3: Array = play.apply_scan(0, 5, 5)
	chk(G.busters[0].ap == 0, "second action spends the last AP")
	chk(G.hunt.scans == 1 and G.hunt.clock >= play.CLOCK_SCAN, "scan logged and pushed the clock")
	play.apply_end_turn()
	chk(G.round == 2 and G.hunt.round == 2, "end turn advanced both rounds")
	chk(G.busters[0].ap == 2, "APs refreshed")
	# reveal via inspection at the hide spot
	var spot: Dictionary = play.free_near(hide)
	G.busters[1].x = spot.x
	G.busters[1].y = spot.y
	var ev4: Array = play.apply_inspect(1, hide.x, hide.y)
	chk(G.mode == "combat" and G.ghost.revealed, "inspect on the hide spot reveals")
	chk(G.round == 1, "combat round starts at 1")
	# drain: stream with the squad until springable (<= 25)
	var guard := 0
	while G.ghost.stam > 25 and G.mode == "combat" and guard < 80:
		guard += 1
		var fired := false
		for bi in range(4):
			var b: Dictionary = G.busters[bi]
			if b.ap > 0 and b.heat >= 3:
				play.apply_vent(bi)
			if b.ap > 0 and b.heat < 3 and play.tdist(b, G.ghost) <= play.STREAM_RANGE and play.los(b, G.ghost):
				play.apply_stream(bi)
				fired = true
		if not fired:
			# gate cheat: re-stage Ray adjacent so the drain never stalls
			var g2: Dictionary = play.free_near({"x": G.ghost.x, "y": G.ghost.y})
			G.busters[1].x = g2.x
			G.busters[1].y = g2.y
			G.busters[1].ap = 2
			G.busters[1].heat = 0
	chk(G.ghost.stam <= 25, "drained to springable stamina (<= 25)")
	chk(G.mode == "combat", "still in combat at spring time")
	# trap placement: free tile adjacent to the ghost, buster adjacent to it
	var gs: Dictionary = {"x": G.ghost.x, "y": G.ghost.y}
	var placed := false
	for d in play.DIR4:
		var tx: int = gs.x + d[0]
		var ty: int = gs.y + d[1]
		if not play._walkable(tx, ty):
			continue
		for d2 in play.DIR4:
			var wx: int = tx + d2[0]
			var wy: int = ty + d2[1]
			if (wx == gs.x and wy == gs.y) or not play._walkable(wx, wy):
				continue
			G.busters[3].x = wx
			G.busters[3].y = wy
			G.busters[3].ap = 2
			var ev5: Array = play.apply_trap(3, tx, ty)
			if G.traps.size() == 1:
				placed = true
			break
		if placed:
			break
	chk(placed, "trap deployed next to the ghost")
	play.apply_spring()
	chk(G.ghost.caught and G.mode == "over", "trap sprung at <= 25 (100%)")
	var inv: Dictionary = play.compute_invoice()
	chk(inv.fee > 0, "invoice fee computed")
	chk(inv.total >= 0, "invoice total sane: %d" % inv.total)
	# fresh game: the Disturbance Clock path (he manifests on his own)
	play._restart()
	var G2: Dictionary = play.get("G")
	chk(G2.mode == "hunt" and not G2.ghost.revealed, "restart resets to hunt")
	for r in range(20):
		if G2.mode == "combat":
			break
		play.apply_end_turn()
	chk(G2.mode == "combat" and G2.ghost.revealed, "Disturbance Clock fills and he manifests on his own")
	# --- Steve's Dec 20 playtest fixes ---
	# stream range: refused past the range, lands in range
	var far_b: Dictionary = G2.busters[3]
	var gpos: Dictionary = {"x": G2.ghost.x, "y": G2.ghost.y}
	var g0: int = G2.ghost.stam
	far_b.x = play.PLAY_MIN_X
	far_b.y = play.PLAY_MIN_Y
	# pin the ghost to the far corner so the refusal check is deterministic
	G2.ghost.x = play.PLAY_MAX_X
	G2.ghost.y = play.PLAY_MAX_Y
	far_b.ap = 2
	far_b.heat = 0
	var evf: Array = play.apply_stream(3)
	chk(evf.size() == 1 and evf[0].kind == "status", "stream refused past range %d" % play.STREAM_RANGE)
	G2.ghost.x = gpos.x
	G2.ghost.y = gpos.y
	var ng: Dictionary = play.free_near(gpos)
	far_b.x = ng.x
	far_b.y = ng.y
	far_b.ap = 2
	far_b.heat = 0
	play.apply_stream(3)
	chk(G2.ghost.stam <= g0 - 25, "close-range stream lands (−25 or better)")
	# ghost stays inside the playable rect no matter how the room moves him
	var inr := true
	for r3 in range(30):
		if G2.mode == "over":
			break
		play.apply_end_turn()
		if G2.ghost.x < play.PLAY_MIN_X or G2.ghost.x > play.PLAY_MAX_X or G2.ghost.y < play.PLAY_MIN_Y or G2.ghost.y > play.PLAY_MAX_Y:
			inr = false
	chk(inr, "ghost stays inside the playable rect across 30 turns")
	# inspect labels match the painted props: a table is a table, never the phantom piano
	var tblf: Dictionary = {}
	for f2 in G2.furn:
		if f2.t == "table" and not (f2.tiles[0][0] == G2.hunt.hide.x and f2.tiles[0][1] == G2.hunt.hide.y):
			tblf = f2
			break
	var es := {}
	if not tblf.is_empty():
		for d5 in play.DIR8:
			var cand := {"x": tblf.tiles[0][0] + d5[0], "y": tblf.tiles[0][1] + d5[1]}
			if play._walkable(cand.x, cand.y):
				es = cand
				break
	if tblf.is_empty() or es.is_empty():
		chk(true, "inspect-label check skipped (no staging tile)")
	else:
		var eb: Dictionary = G2.busters[2]
		eb.x = es.x
		eb.y = es.y
		eb.ap = 2
		play.apply_inspect(2, tblf.tiles[0][0], tblf.tiles[0][1])
		var parsed: String = play.log_rtl.get_parsed_text()
		chk("round table" in parsed and not ("grand piano" in parsed), "inspect label matches the painted prop")
	# HUD panels and action bar built
	chk(play.hud != null and play.mode_btns.size() == 4 and play.mission_rtl != null, "HUD panels and action bar built")
	# tile availability overlays + per-action counts (the prototype readout)
	var n_vis: int = 0
	for q in play.overlay_pool:
		if q.visible:
			n_vis += 1
	chk(n_vis > 0, "move tiles paint on the floor at hunt start (per-action overlay)")
	var btn0: String = String(play.mode_btns[0].text)
	chk(btn0.contains("×"), "action buttons carry per-action tile counts (" + btn0.replace("\n", " / ") + ")")
	# joint-position retarget: the mapped idle must put the rig's arm segments
	# where the pack puts its own (forearm hanging down, not flared out;
	# Steve's Dec 21 report)
	var UAL := load("res://scripts/ual_retarget.gd")
	var pack_inst: Node = (load("res://animation/UAL1_Standard.glb") as PackedScene).instantiate()
	var ps2: Skeleton3D = UAL._find_skel(pack_inst)
	var pa2: AnimationPlayer = UAL._find_anim(pack_inst)
	var pet2: Node3D = null
	for b in G.busters:
		if b.name == "Peter":
			pet2 = b.node
	var skel2: Skeleton3D = UAL._find_skel(pet2) if pet2 != null else null
	var arm_ok := false
	var arm_note := "pack or squad skeleton missing"
	if ps2 != null and skel2 != null and pa2 != null:
		var res2: Dictionary = UAL.retarget(pet2, ["res://animation/UAL1_Standard.glb"], {"Idle": true}, {"legs_rest": true})
		if res2.get("added", 0) >= 1:
			var ap2: AnimationPlayer = UAL._find_anim(pet2)
			var anim2: Animation = ap2.get_animation("ual/Idle")
			var src2: Animation = pa2.get_animation("Idle")
			var se: Dictionary = UAL._world_at(ps2, src2, ps2.find_bone("lowerarm_l"), 0.0)
			var sh: Dictionary = UAL._world_at(ps2, src2, ps2.find_bone("hand_l"), 0.0)
			var sd: Vector3 = (sh["p"] - se["p"]).normalized()
			var te: Dictionary = UAL._world_at(skel2, anim2, skel2.find_bone("LeftForeArm"), 0.0)
			var th: Dictionary = UAL._world_at(skel2, anim2, skel2.find_bone("LeftHand"), 0.0)
			var td: Vector3 = (th["p"] - te["p"]).normalized()
			var ang: float = rad_to_deg(td.angle_to(sd))
			# upper arm direction too, plus the arm hangs down and keeps the
			# rig's own length (a correct retarget copies segment directions,
			# not lengths)
			var ts_: Dictionary = UAL._world_at(skel2, anim2, skel2.find_bone("LeftArm"), 0.0)
			var ss_: Dictionary = UAL._world_at(ps2, src2, ps2.find_bone("upperarm_l"), 0.0)
			var se_: Dictionary = UAL._world_at(ps2, src2, ps2.find_bone("lowerarm_l"), 0.0)
			var tud: Vector3 = (te["p"] - ts_["p"]).normalized()
			var sud: Vector3 = (se_["p"] - ss_["p"]).normalized()
			var uang: float = rad_to_deg(tud.angle_to(sud))
			var hang_ok: bool = th["p"].y < ts_["p"].y
			var arm_len: float = (UAL._joint_rest_pos(skel2, skel2.find_bone("LeftForeArm")) - UAL._joint_rest_pos(skel2, skel2.find_bone("LeftArm"))).length() + (UAL._joint_rest_pos(skel2, skel2.find_bone("LeftHand")) - UAL._joint_rest_pos(skel2, skel2.find_bone("LeftForeArm"))).length()
			var stretch_rel: float = (th["p"] - ts_["p"]).length() / maxf(arm_len, 0.0001)
			# the tucked idle: the retarget hangs the upper arms near vertical
			# (~12 deg) instead of copying the pack's ~25 deg splay, keeps the
			# elbow bend, and amplifies the sway
			var hang_deg: float = rad_to_deg(((te["p"] - ts_["p"]).normalized()).angle_to(Vector3(0, -1, 0)))
			var bend_rig: float = 180.0 - rad_to_deg(((te["p"] - ts_["p"]).normalized()).angle_to(((th["p"] - te["p"]).normalized())))
			var bend_src: float = 180.0 - rad_to_deg(((se_["p"] - ss_["p"]).normalized()).angle_to(((sh["p"] - se_["p"]).normalized())))
			var bend_dev: float = absf(bend_rig - bend_src)
			arm_ok = hang_deg < 18.0 and bend_dev < 8.0 and hang_ok and stretch_rel < 1.15
			arm_note = "hang %.1f deg, bend dev %.1f deg, hang %s, stretch %.2f" % [hang_deg, bend_dev, "ok" if hang_ok else "UP", stretch_rel]
			# legs_rest: the idle keeps the rig's own straight legs (the pack's
			# weight-shift stance read as broken hips on the short rigs)
			var tdir: Vector3 = (UAL._world_at(skel2, anim2, skel2.find_bone("LeftLeg"), 0.0)["p"] - UAL._world_at(skel2, anim2, skel2.find_bone("LeftUpLeg"), 0.0)["p"]).normalized()
			var trest: Vector3 = (UAL._joint_rest_pos(skel2, skel2.find_bone("LeftLeg")) - UAL._joint_rest_pos(skel2, skel2.find_bone("LeftUpLeg"))).normalized()
			var lang: float = rad_to_deg(tdir.angle_to(trest))
			arm_ok = arm_ok and lang < 10.0
			arm_note += ", legs %.1f deg from rest" % lang
			# torso direction: the converted spine must lean the way the pack's
			# own spine does; the old collar-aimed solve hunched it ~40 deg
			var p3: Dictionary = UAL._world_at(ps2, src2, ps2.find_bone("spine_03"), 0.0)
			var nk: Dictionary = UAL._world_at(ps2, src2, ps2.find_bone("neck_01"), 0.0)
			var r3: Dictionary = UAL._world_at(skel2, anim2, skel2.find_bone("Spine"), 0.0)
			var tn: Dictionary = UAL._world_at(skel2, anim2, skel2.find_bone("neck"), 0.0)
			var torso_deg: float = rad_to_deg(((tn["p"] - r3["p"]).normalized()).angle_to(((nk["p"] - p3["p"]).normalized())))
			arm_ok = arm_ok and torso_deg < 10.0
			arm_note += ", torso %.1f deg" % torso_deg
			# the idle must actually articulate. A key-write bug froze every
			# solved joint at one pose while this gate still passed (it only
			# read t=0, and the loop closes so pose(t=0) == pose(t=end)).
			# Sample three times: the rig's forearm direction must track the
			# pack's at each sample and must move between samples.
			var motion_ok := true
			var moved_deg := 0.0
			var moved_src := 0.0
			var prev_dir: Vector3 = Vector3.ZERO
			var prev_src: Vector3 = Vector3.ZERO
			for mt in [0.0, anim2.length * 0.25, anim2.length * 0.5]:
				var re2: Dictionary = UAL._world_at(skel2, anim2, skel2.find_bone("LeftForeArm"), mt)
				var rw2: Dictionary = UAL._world_at(skel2, anim2, skel2.find_bone("LeftHand"), mt)
				var rd2: Vector3 = (rw2["p"] - re2["p"]).normalized()
				var se2: Dictionary = UAL._world_at(ps2, src2, ps2.find_bone("lowerarm_l"), mt)
				var sw2: Dictionary = UAL._world_at(ps2, src2, ps2.find_bone("hand_l"), mt)
				var sd2: Vector3 = (sw2["p"] - se2["p"]).normalized()
				if prev_src != Vector3.ZERO:
					moved_src = maxf(moved_src, rad_to_deg(sd2.angle_to(prev_src)))
				prev_src = sd2
				var ad2: float = rad_to_deg(rd2.angle_to(sd2))
				if prev_dir != Vector3.ZERO:
					moved_deg = maxf(moved_deg, rad_to_deg(rd2.angle_to(prev_dir)))
				prev_dir = rd2
				# the tuck intentionally swings the whole arm ~13 deg inward, so
				# the rig may sit that far off the untucked pack pose; the
				# per-sample check only catches a grossly wrong mapping
				if ad2 >= 20.0:
					motion_ok = false
					arm_note += ", forearm %.1f deg off pack at t=%.2f" % [ad2, mt]
			# frozen build: rig motion ~0 while the pack sways; correct build
			# tracks the pack's own motion, so compare against the source's
			# travel rather than a fixed floor
			motion_ok = motion_ok and (moved_src <= 1.0 or moved_deg >= moved_src * 0.4)
			arm_ok = arm_ok and motion_ok
			arm_note += ", loop motion %.1f/%.1f deg" % [moved_deg, moved_src]
	pack_inst.free()
	chk(arm_ok, "mapped idle puts the forearm where the pack does (" + arm_note + ")")
	# UI pass 4: comm window, bounded fading status line, bar breathing room
	var logpnl: Panel = play.get("log_bg")
	chk(logpnl != null and play.get("comm_chip") != null and play.get("comm_name") != null and play.get("comm_latest") != null, "comm window header present (chip, name, latest report)")
	if logpnl != null:
		var chip: ColorRect = play.get("comm_chip")
		var hrtl: RichTextLabel = play.get("log_rtl")
		chk(chip.position.x >= 0 and chip.position.y >= 0 and chip.position.x + chip.size.x <= logpnl.size.x and chip.position.y + chip.size.y <= logpnl.size.y, "portrait chip inside the comm panel")
		chk(hrtl.position.y > chip.position.y + chip.size.y and hrtl.position.y + hrtl.size.y <= logpnl.size.y, "history sits under the comm header, inside the panel")
	var stl: Label = play.get("status_label")
	chk(stl.size.x == 720 and stl.position.x == 280 and stl.position.y == 588, "status line bounded off the left play area")
	var big := "X".repeat(200)
	play.set_status(big)
	chk(play.status_label.text != big, "long report text routes to the comm window, not the board")
	chk(play.log_rtl.get_parsed_text().contains("XXXXX"), "routed report lands in the comm history")
	var barp: Panel = play.get("bar_panel")
	chk(barp != null, "action bar tracked")
	if barp != null:
		var r1bottom := 0.0
		var r2top := 99999.0
		var eheight := 0.0
		for ch2 in barp.get_children():
			if ch2 is Button:
				var bt: Button = ch2
				if bt.position.y <= 40.0:
					r1bottom = maxf(r1bottom, bt.position.y + bt.size.y)
					if bt.text.begins_with("E · END TURN"):
						eheight = bt.size.y
				else:
					r2top = minf(r2top, bt.position.y)
		chk(eheight >= 50.0 and eheight <= 60.0, "action bar rows sized to their true two-line height (the old 32px row overhung row 2)")
		chk(r2top - r1bottom >= 8.0, "clear gap between the bar rows (End button breathing room)")
	play.set_status("fade test")
	var a0: float = play.status_label.modulate.a
	await create_timer(4.5).timeout
	var a1: float = play.status_label.modulate.a
	chk(a0 > 0.9 and a1 < 0.2, "status line fades out instead of sitting on the play")
	# proton wand: one on each buster's hand, baked source wand collapsed
	for b in G.busters:
		var bname: String = String(b.name)
		var bnode: Node3D = b.node
		var bskel: Skeleton3D = UalRetarget._find_skel(bnode)
		if bnode != null:
			UalRetarget.update_wand(bnode)
		var ok: bool = bnode != null and bnode.has_meta("wand")
		var min_y := 999.0
		var wmax := 0.0
		if ok:
			# descend for real: the old loop seeded the stack and never pushed
			# children, so min_y stayed 999 and "above floor" passed vacuously
			# while the prop rode whatever size it liked
			var st: Array = [bnode.get_meta("wand")]
			while not st.is_empty():
				var cn: Node = st.pop_back()
				if cn is MeshInstance3D:
					var mi := cn as MeshInstance3D
					var wab: AABB = mi.global_transform * mi.get_aabb()
					min_y = minf(min_y, wab.position.y)
					wmax = maxf(wmax, wab.size.x)
					wmax = maxf(wmax, wab.size.y)
					wmax = maxf(wmax, wab.size.z)
				for c2 in cn.get_children():
					st.push_back(c2)
			# the prop is a ~0.5m wand on a ~1m buster; a full-size ride read
			# as a 2m beam (the re-aim used to wipe the scale every frame)
			var wmesh2: Node3D = bnode.get_meta("wand").get_node_or_null("Mesh")
			if wmesh2 == null or absf(wmesh2.position.z - UalRetarget.WAND_GRIP_Z) > 0.02 or absf(wmesh2.scale.x - UalRetarget.WAND_SCALE) > 0.02:
				print("WANDGRIP ", bname, " mesh_pos=", str(wmesh2.position) if wmesh2 != null else "missing")
				ok = false
			if wmax <= 0.01 or wmax >= 0.75:
				print("WANDSIZE ", bname, " wmax=", wmax, " min_y=", min_y)
			ok = ok and min_y > -0.02 and wmax > 0.01 and wmax < 0.75
		if bskel != null and bskel.find_bone("bone_24") >= 0:
			for old_bn in UalRetarget.WAND_OLD_BONES:
				var bi2 := bskel.find_bone(old_bn)
				if bi2 >= 0:
					var sc: Vector3 = bskel.get_bone_pose_scale(bi2)
					ok = ok and sc.length() < 0.01
		chk(ok, "proton wand riding %s (mesh present, above floor, baked wand collapsed)" % bname)
	# the v2 rigs ship only a static rest clip, so the pack's walk must be
	# wired on every buster or movers glide (Steve's Dec 22 report)
	var walk_ok := true
	for b in G.busters:
		var bap: AnimationPlayer = b.get("anim")
		var why := ""
		if bap == null:
			why = "no player"
		elif not bap.has_animation("ual/Walk_Formal_Loop"):
			why = "no walk clip (have %s)" % ", ".join(bap.get_animation_list())
		elif String(b.node.get_meta("walk_anim", "")) != "ual/Walk_Formal_Loop":
			why = "meta=%s" % String(b.node.get_meta("walk_anim", ""))
		if why != "":
			walk_ok = false
			print("  walk gap on %s: %s" % [String(b.name), why])
	chk(walk_ok, "pack walk wired on every buster (the v2 rigs ship none of their own)")
	print("RESULT %s (%d fails)" % ["OK" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
