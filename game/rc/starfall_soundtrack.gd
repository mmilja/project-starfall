extends Node
## Original score only. Audio state has no effect on simulation, input or saves.
const ROOT := "res://art/audio/rc7/"
const SECTORS := ["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]
const LEVEL_DB := -9.0
const SILENCE_DB := -80.0
const FADE := 0.65
var players: Array[AudioStreamPlayer] = []
var player_keys: Array[String] = ["", ""]
var active := 0
var current_key := ""
var transition: Tween

static func key_for(sector: String, boss := false) -> String:
	if sector not in SECTORS: return "menu"
	return sector + ("_boss" if boss else "")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.name = "ScoreA" if i == 0 else "ScoreB"
		p.bus = &"Music"
		p.volume_db = SILENCE_DB
		add_child(p)
		players.append(p)

func _playback_enabled() -> bool:
	# Most headless simulations witness cue selection without decoding every loop.
	return DisplayServer.get_name() != "headless"

func select(sector: String, boss := false) -> void:
	var key := key_for(sector,boss)
	if key == current_key: return
	current_key = key
	if _playback_enabled(): _select_audio(key)

func _select_audio(key: String) -> void:
	var slot := player_keys.find(key)
	if slot < 0:
		slot = player_keys.find("")
		# Retain the two bounded players. A third, different request waits for
		# the current fade to retire a stream instead of cutting an audible cue.
		# The most recent request wins, and a reversal can reuse either stream.
		if slot < 0: return
		var stream := load(ROOT + key + ".ogg") as AudioStreamOggVorbis
		if stream == null:
			push_error("Missing Starfall score: " + key)
			current_key = player_keys[active]
			return
		stream.loop = true
		var next := players[slot]
		next.stream = stream
		next.volume_db = SILENCE_DB
		player_keys[slot] = key
		next.play()
	if transition != null and transition.is_valid(): transition.kill()
	active = slot
	var outgoing := 1 - active
	# Interpolate power, not dB. A normal crossfade between two full-level
	# cues retains constant summed power (each is -3 dB at the midpoint).
	# Sampling the actual current gains also supports interruption/reversal
	# without a restart or instantaneous gain discontinuity.
	var start_in := _relative_power(active)
	var start_out := _relative_power(outgoing)
	transition = create_tween()
	transition.tween_method(_apply_fade.bind(active,start_in,start_out),0.0,1.0,FADE)
	transition.tween_callback(_finish_fade.bind(active,key))

func _relative_power(slot: int) -> float:
	if player_keys[slot].is_empty(): return 0.0
	return pow(db_to_linear(players[slot].volume_db - LEVEL_DB),2.0)

static func _power_db(power: float) -> float:
	return maxf(SILENCE_DB, LEVEL_DB + linear_to_db(sqrt(maxf(0.0,power)))) if power > 0.0 else SILENCE_DB

func _apply_fade(fraction: float, incoming: int, start_in: float, start_out: float) -> void:
	players[incoming].volume_db = _power_db(lerpf(start_in,1.0,fraction))
	players[1-incoming].volume_db = _power_db(lerpf(start_out,0.0,fraction))

func _finish_fade(incoming: int, key: String) -> void:
	var outgoing := 1 - incoming
	players[outgoing].stop()
	players[outgoing].stream = null
	player_keys[outgoing] = ""
	transition = null
	if current_key != key and not current_key.is_empty(): _select_audio(current_key)

func silence() -> void:
	current_key = ""
	if transition != null and transition.is_valid(): transition.kill()
	transition = null
	for slot in players.size():
		players[slot].stop()
		players[slot].stream = null
		players[slot].volume_db = SILENCE_DB
		player_keys[slot] = ""

func _exit_tree() -> void:
	silence()
