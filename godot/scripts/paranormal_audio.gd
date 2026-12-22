extends Node
# =====================================================================
# PARANORMAL AUDIO (Steve's GB SFX pack, Dec 22 2026)
# Ambient music bed, Proton Pack startup / shutdown / vent, Neutrona Wand
# ignite + streaming loop, PKE Meter tiers, Ghost Trap deploy / open /
# close, and the original Slimer vocalizations. slice_play.gd attaches one
# of these as a child and calls the cue functions below; every cue is a
# no-op (with one warning) if its .ogg is missing, so audio never breaks
# the game.
# =====================================================================

const AUDIO_DIR := "res://assets/audio/"
const CLIPS := [
	"music_ambient", "pack_startup", "pack_shutdown", "pack_vent",
	"wand_ignite", "wand_stream_loop",
	"pke_low", "pke_mid", "pke_high", "pke_full",
	"trap_deploy", "trap_open", "trap_close", "trap_beep",
	"slimer_reveal", "slimer_move", "slimer_hit", "slimer_taunt", "slimer_capture",
]
const LOOPING := ["music_ambient", "wand_stream_loop"]

const MUSIC_DB := -16.0
const MUSIC_FADE_IN := 3.0
const SFX_VOICES := 8
const STREAM_DB := -3.0
const STREAM_FADE_OUT := 0.22
const PACK_STAGGER := 0.55

var streams: Dictionary = {}
var missing: Array = []
var music: AudioStreamPlayer
var sfx_pool: Array = []
var sfx_next := 0
var stream_players: Dictionary = {}   # buster index -> AudioStreamPlayer
var stream_tweens: Dictionary = {}
var pke_player: AudioStreamPlayer
var slimer_player: AudioStreamPlayer
var music_tween: Tween
var muted := false
var mission_serial := 0
var log_history: Array = []           # cue names in play order (verification)


func _ready() -> void:
	name = "ParanormalAudio"
	for c in CLIPS:
		var path: String = AUDIO_DIR + c + ".ogg"
		var s: Resource = null
		if ResourceLoader.exists(path):
			s = load(path)
		if s == null or not (s is AudioStream):
			missing.append(c)
			push_warning("ParanormalAudio: missing audio " + path)
			continue
		if c in LOOPING and s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		streams[c] = s
	music = _mk_player("Music", MUSIC_DB)
	for i in range(SFX_VOICES):
		sfx_pool.append(_mk_player("Sfx%d" % i, 0.0))
	pke_player = _mk_player("Pke", -1.0)
	slimer_player = _mk_player("Slimer", -1.0)


func _mk_player(nm: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = nm
	p.volume_db = db
	add_child(p)
	return p


func _exit_tree() -> void:
	# Release stream references so a headless quit doesn't report leaked resources.
	stop_all()
	for p in _all_players():
		p.stream = null
	streams.clear()


func _all_players() -> Array:
	var out: Array = [music, pke_player, slimer_player]
	out.append_array(sfx_pool)
	for k in stream_players.keys():
		out.append(stream_players[k])
	return out


func loaded_count() -> int:
	return streams.size()


func _note(cue: String) -> void:
	log_history.append(cue)
	if log_history.size() > 200:
		log_history.pop_front()


# ---------------------------------------------------------------- one-shots
func play_sfx(clip: String, db: float = 0.0, pitch: float = 1.0, delay: float = 0.0) -> void:
	if delay > 0.0:
		var serial := mission_serial
		await get_tree().create_timer(delay).timeout
		if serial != mission_serial:
			return
	if not streams.has(clip):
		return
	_note(clip)
	var p: AudioStreamPlayer = sfx_pool[sfx_next]
	# Prefer an idle voice so overlapping cues don't cut each other off.
	for i in range(SFX_VOICES):
		var cand: AudioStreamPlayer = sfx_pool[(sfx_next + i) % SFX_VOICES]
		if not cand.playing:
			p = cand
			break
	sfx_next = (sfx_pool.find(p) + 1) % SFX_VOICES
	p.stream = streams[clip]
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


func play_pke(tier: String) -> void:
	var clip := "pke_" + tier
	if not streams.has(clip):
		return
	_note(clip)
	pke_player.stop()
	pke_player.stream = streams[clip]
	pke_player.pitch_scale = 1.0
	pke_player.play()


func play_slimer(which: String, db: float = -1.0) -> void:
	var clip := "slimer_" + which
	if not streams.has(clip):
		return
	_note(clip)
	# Movement grunts shouldn't chop off a reveal roar mid-way; otherwise the
	# newest vocalization wins.
	if which == "move" and slimer_player.playing:
		play_sfx(clip, db - 3.0, randf_range(0.95, 1.05))
		return
	slimer_player.stop()
	slimer_player.stream = streams[clip]
	slimer_player.volume_db = db
	slimer_player.pitch_scale = randf_range(0.97, 1.03) if which == "move" else 1.0
	slimer_player.play()


# ---------------------------------------------------------------- music
func start_music() -> void:
	if not streams.has("music_ambient"):
		return
	_note("music_ambient")
	if music_tween != null and music_tween.is_valid():
		music_tween.kill()
	if not music.playing or music.stream != streams["music_ambient"]:
		music.stream = streams["music_ambient"]
		music.volume_db = MUSIC_DB - 40.0
		music.play()
	music_tween = create_tween()
	music_tween.tween_property(music, "volume_db", MUSIC_DB, MUSIC_FADE_IN)


# ---------------------------------------------------------------- mission cues
func mission_start(packs: int = 3) -> void:
	start_music()
	for i in range(maxi(1, packs)):
		play_sfx("pack_startup", -2.0, 0.97 + 0.03 * float(i), 0.4 + PACK_STAGGER * float(i))


func victory_shutdown(packs: int = 3) -> void:
	stop_all_streams()
	for i in range(maxi(1, packs)):
		play_sfx("pack_shutdown", -2.0, 1.0 - 0.025 * float(i), 0.3 + 0.45 * float(i))


func vent() -> void:
	play_sfx("pack_vent", -2.0, randf_range(0.98, 1.02))


func trap_deploy() -> void:
	play_sfx("trap_deploy", -1.0)


func trap_spring(caught: bool) -> void:
	play_sfx("trap_open", 0.0)
	if caught:
		play_sfx("slimer_capture", -1.0, 1.0, 0.15)


func trap_close(caught: bool) -> void:
	play_sfx("trap_close", -1.0)
	if not caught:
		play_sfx("trap_beep", -6.0, 1.0, 0.1)


# ---------------------------------------------------------------- proton streams
func _stream_player(bi: int) -> AudioStreamPlayer:
	if not stream_players.has(bi):
		stream_players[bi] = _mk_player("Stream%d" % bi, STREAM_DB)
	return stream_players[bi]


func stream_start(bi: int) -> void:
	play_sfx("wand_ignite", -1.0, 0.97 + 0.025 * float(bi % 4))
	if not streams.has("wand_stream_loop"):
		return
	var p := _stream_player(bi)
	if stream_tweens.has(bi) and stream_tweens[bi] != null and (stream_tweens[bi] as Tween).is_valid():
		(stream_tweens[bi] as Tween).kill()
	_note("wand_stream_loop")
	# Slight pitch offsets keep several busters firing together from phasing.
	var active := 0
	for k in stream_players.keys():
		if (stream_players[k] as AudioStreamPlayer).playing:
			active += 1
	p.pitch_scale = 1.0 if active == 0 and not p.playing else randf_range(0.96, 1.04)
	p.stream = streams["wand_stream_loop"]
	p.volume_db = STREAM_DB - 18.0
	if not p.playing:
		p.play(0.3)
	var tw := create_tween()
	tw.tween_property(p, "volume_db", STREAM_DB, 0.12)
	stream_tweens[bi] = tw


func stream_stop(bi: int) -> void:
	if not stream_players.has(bi):
		return
	var p: AudioStreamPlayer = stream_players[bi]
	if not p.playing:
		return
	if stream_tweens.has(bi) and stream_tweens[bi] != null and (stream_tweens[bi] as Tween).is_valid():
		(stream_tweens[bi] as Tween).kill()
	var tw := create_tween()
	tw.tween_property(p, "volume_db", STREAM_DB - 40.0, STREAM_FADE_OUT)
	tw.tween_callback(p.stop)
	stream_tweens[bi] = tw


func stop_all_streams() -> void:
	for k in stream_players.keys():
		if stream_tweens.has(k) and stream_tweens[k] != null and (stream_tweens[k] as Tween).is_valid():
			(stream_tweens[k] as Tween).kill()
		(stream_players[k] as AudioStreamPlayer).stop()


func stream_playing(bi: int) -> bool:
	return stream_players.has(bi) and (stream_players[bi] as AudioStreamPlayer).playing


# ---------------------------------------------------------------- mute / reset
func toggle_mute() -> bool:
	muted = not muted
	var idx := AudioServer.get_bus_index("Master")
	if idx >= 0:
		AudioServer.set_bus_mute(idx, muted)
	_note("mute_on" if muted else "mute_off")
	return muted


func stop_all() -> void:
	mission_serial += 1
	if music_tween != null and music_tween.is_valid():
		music_tween.kill()
	if music:
		music.stop()
	for p in sfx_pool:
		(p as AudioStreamPlayer).stop()
	if pke_player:
		pke_player.stop()
	if slimer_player:
		slimer_player.stop()
	stop_all_streams()


# _restart: silence everything (cancelling staggered pack cues still pending),
# then replay the mission-start music + pack startup.
func reset() -> void:
	stop_all()
	log_history.clear()
	mission_start(3)
