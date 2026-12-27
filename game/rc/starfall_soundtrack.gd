extends Node
## Original score only. Audio state has no effect on simulation, input or saves.
const ROOT := "res://art/audio/rc7/"
const SECTORS := ["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]
const LEVEL_DB := -9.0
const FADE := 0.65
var players: Array[AudioStreamPlayer] = []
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
		add_child(p)
		players.append(p)

func select(sector: String, boss := false) -> void:
	var key := key_for(sector,boss)
	if key == current_key: return
	current_key = key
	# Headless tests still witness intended cue selection without decoding every loop.
	if DisplayServer.get_name() == "headless": return
	var stream := load(ROOT + key + ".ogg") as AudioStreamOggVorbis
	if stream == null:
		push_error("Missing Starfall score: " + key)
		return
	stream.loop = true
	if transition != null and transition.is_valid(): transition.kill()
	var old := players[active]
	active = 1 - active
	var next := players[active]
	next.stop()
	next.stream = stream
	next.volume_db = -50.0
	next.play()
	transition = create_tween().set_parallel(true)
	transition.tween_property(next,"volume_db",LEVEL_DB,FADE)
	transition.tween_property(old,"volume_db",-50.0,FADE)
	transition.chain().tween_callback(func(): old.stop(); old.stream = null)

func silence() -> void:
	current_key = ""
	if transition != null and transition.is_valid(): transition.kill()
	for p in players:
		p.stop()
		p.stream = null

func _exit_tree() -> void:
	if transition != null and transition.is_valid():transition.kill()
	for p in players:
		if is_instance_valid(p):p.stop()
