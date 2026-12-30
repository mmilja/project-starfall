extends Node
## Original score only. Audio state has no effect on simulation, input or saves.
const ROOT := "res://art/audio/rc7/"
const SECTORS := ["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]
const LEVEL_DB := -9.0
const SILENCE_DB := -80.0
const FADE := 0.65
const RESUME_FADE := 0.16
const HANDOFF_NONE := 0
const HANDOFF_MENU := 1
const HANDOFF_SORTIE := 2
# A bounded in-process cursor, never a persistent AudioStreamPlayer or file.
static var _menu_handoff_position := -1.0
static var _menu_handoff_owner := 0
var _handoff_role_value := HANDOFF_NONE
var _menu_cursor := -1.0
var _started_from := 0.0
var _awaiting_menu_seek := false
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
	_handoff_role_value = _handoff_role()
	set_process(false)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.name = "ScoreA" if i == 0 else "ScoreB"
		p.bus = &"Music"
		p.volume_db = SILENCE_DB
		add_child(p)
		players.append(p)

func _handoff_role() -> int:
	# Current RC7 actual Navigation and sortie score hosts only. Historical
	# entry paths and unowned standalone score nodes retain their old start.
	if not preload("res://rc/private_scope.gd").cyclic_active(): return HANDOFF_NONE
	var host := get_parent()
	if host == null or host.get_script() == null: return HANDOFF_NONE
	match host.get_script().resource_path:
		"res://ui/navigation.gd": return HANDOFF_MENU if not host.combat else HANDOFF_NONE
		"res://rc/sortie_score_player.gd": return HANDOFF_SORTIE
	return HANDOFF_NONE

func _process(_delta: float) -> void:
	if _handoff_role_value != HANDOFF_MENU or _menu_handoff_owner != get_instance_id() or current_key != "menu": return
	var playing_menu := players[active]
	if player_keys[active] == "menu" and playing_menu.playing:
		var position := playing_menu.get_playback_position()
		if is_finite(position) and position >= 0.0:
			# The mixer may not have acknowledged a new seek on its first
			# process frame. Do not lose the saved cursor to a transient zero.
			if _awaiting_menu_seek and position <= 0.0001 and _started_from > 0.0: return
			_awaiting_menu_seek = false
			_menu_cursor = position

func _playback_enabled() -> bool:
	# Most headless simulations witness cue selection without decoding every loop.
	return DisplayServer.get_name() != "headless"

func select(sector: String, boss := false) -> void:
	var key := key_for(sector,boss)
	if key == current_key: return
	current_key = key
	if _playback_enabled():
		if key != "menu" and _handoff_role_value != HANDOFF_NONE:
			# Starting a real sortie invalidates any menu transfer. A later
			# title after combat always starts from the original opening.
			_menu_handoff_position = -1.0
			_menu_handoff_owner = 0
			_menu_cursor = -1.0
			set_process(false)
		_select_audio(key)

func _select_audio(key: String) -> void:
	var slot := player_keys.find(key)
	var resumed_menu := false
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
		_started_from = 0.0
		if key == "menu" and _handoff_role_value == HANDOFF_MENU:
			if _menu_handoff_position >= 0.0 and stream.get_length() > 0.0:
				_started_from = fposmod(_menu_handoff_position,stream.get_length())
				resumed_menu = _started_from > 0.0
			_menu_handoff_position = -1.0
		next.play(_started_from)
	if transition != null and transition.is_valid(): transition.kill()
	active = slot
	if key == "menu" and _handoff_role_value == HANDOFF_MENU:
		_menu_handoff_owner = get_instance_id()
		_awaiting_menu_seek = resumed_menu
		_menu_cursor = _started_from if resumed_menu else players[active].get_playback_position()
		set_process(true)
	var outgoing := 1 - active
	# Interpolate power, not dB. A normal crossfade between two full-level
	# cues retains constant summed power (each is -3 dB at the midpoint).
	# Sampling the actual current gains also supports interruption/reversal
	# without a restart or instantaneous gain discontinuity.
	var start_in := _relative_power(active)
	var start_out := _relative_power(outgoing)
	transition = create_tween()
	transition.tween_method(_apply_fade.bind(active,start_in,start_out),0.0,1.0,RESUME_FADE if resumed_menu else FADE)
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
	if _menu_handoff_owner == get_instance_id():
		_menu_handoff_owner = 0
		_menu_handoff_position = -1.0
	_menu_cursor = -1.0
	_awaiting_menu_seek = false
	set_process(false)
	current_key = ""
	if transition != null and transition.is_valid(): transition.kill()
	transition = null
	for slot in players.size():
		players[slot].stop()
		players[slot].stream = null
		players[slot].volume_db = SILENCE_DB
		player_keys[slot] = ""

func _exit_tree() -> void:
	var handoff := _handoff_role_value == HANDOFF_MENU and _menu_handoff_owner == get_instance_id() and current_key == "menu" and _menu_cursor >= 0.0
	var position := _menu_cursor
	silence()
	if handoff:
		# The old scene retires both audio players. Only its last actual
		# playback position survives; the next real menu starts there.
		_menu_handoff_position = position
