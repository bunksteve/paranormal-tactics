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
	chk(G.furn.size() == 15, "furniture catalog built")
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
	var ev2: Array = play.apply_move(0, 5, 1)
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
			if b.ap > 0 and b.heat < 3 and play.tdist(b, G.ghost) <= 5 and play.los(b, G.ghost):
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
	print("RESULT %s (%d fails)" % ["OK" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
