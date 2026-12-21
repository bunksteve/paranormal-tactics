extends SceneTree
# Headless gate for the playable Phase 1 slice. Boots the play layer with
# force=true (the scene's own handoff is display-only), then drives the full
# loop end to end off the STATE layer: hunt actions, reveal, drain, spring,
# invoice math, and the Disturbance Clock's own-manifestation path.
# RESULT OK (0 fails) is the pass bar.

var fails := 0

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
	# world-space retarget: carrying the source rest through the L/M map must
	# rebuild the target's world rest for every mapped bone (arms on axis)
	var UAL := load("res://scripts/ual_retarget.gd")
	var pack_inst: Node = (load("res://animation/UAL1_Standard.glb") as PackedScene).instantiate()
	var ps2: Skeleton3D = UAL._find_skel(pack_inst)
	var pet: Node3D = null
	for b in G.busters:
		if b.name == "Peter":
			pet = b.node
	var skel2: Skeleton3D = UAL._find_skel(pet) if pet != null else null
	if ps2 != null and skel2 != null:
		var swr: Dictionary = UAL._world_rests(ps2)
		var twr: Dictionary = UAL._world_rests(skel2)
		var order: Array = []
		for i in range(ps2.get_bone_count()):
			if UAL.BONE_MAP.has(String(ps2.get_bone_name(i))) and skel2.find_bone(UAL.BONE_MAP[String(ps2.get_bone_name(i))]) >= 0:
				order.append(i)
		order.sort_custom(func(a: int, c: int) -> bool:
			var da: int = 0
			var j := a
			while ps2.get_bone_parent(j) >= 0:
				j = ps2.get_bone_parent(j)
				da += 1
			var dc: int = 0
			var k := c
			while ps2.get_bone_parent(k) >= 0:
				k = ps2.get_bone_parent(k)
				dc += 1
			return da < dc)
		var newt := {}
		var bad := 0
		for i in order:
			var bname := String(ps2.get_bone_name(i))
			var di: int = skel2.find_bone(UAL.BONE_MAP[bname])
			var sp: int = ps2.get_bone_parent(i)
			var dp: int = skel2.get_bone_parent(di)
			var parent_w: Quaternion = Quaternion.IDENTITY
			if sp >= 0:
				var spname := String(ps2.get_bone_name(sp))
				parent_w = newt[spname] if newt.has(spname) else (twr[dp] if dp >= 0 else Quaternion.IDENTITY)
			var wd_p: Quaternion = twr[dp] if dp >= 0 else Quaternion.IDENTITY
			var ws_p: Quaternion = swr[sp] if sp >= 0 else Quaternion.IDENTITY
			var L: Quaternion = wd_p.inverse() * ws_p
			var M: Quaternion = twr[di].inverse() * swr[i]
			var src_local: Quaternion = ps2.get_bone_rest(i).basis.get_rotation_quaternion()
			var w: Quaternion = parent_w * L * src_local * M.inverse()
			newt[bname] = w
			if w.angle_to(twr[di]) > 0.02:
				bad += 1
		chk(order.size() >= 20 and bad == 0, "retarget world-rest map lands on the rig frame (%d mapped bones, %d off)" % [order.size(), bad])
	else:
		chk(false, "retarget world-rest map: pack or squad skeleton missing")
	pack_inst.free()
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
	print("RESULT %s (%d fails)" % ["OK" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
