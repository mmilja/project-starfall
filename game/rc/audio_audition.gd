extends Node
## Explicit Settings audition, not a gameplay event or settings authority.
## Reuses exact authored synthesizer and in-game local gain. No audio
## starts on creation/slider changes and no source, bus or profile mutates.
const Sfx := preload("res://rc/core_sfx.gd")
const WarningAudio := preload("res://rc/core_warning_audio.gd")
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const EFFECTS := &"Effects"
const WARNINGS := &"Warning Signals"
static var _samples: Dictionary = {}
var player: AudioStreamPlayer
var last_bus: StringName = &""
var play_count := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_player()

func _ensure_player() -> void:
	if is_instance_valid(player): return
	player = AudioStreamPlayer.new()
	player.name = "AuditionCue"
	player.max_polyphony = 1
	add_child(player)
	player.finished.connect(func():
		if not player.playing: player.stream = null)

func play(bus: StringName) -> bool:
	if bus != EFFECTS and bus != WARNINGS:
		return false
	_ensure_player()
	stop()
	var index := AudioServer.get_bus_index(bus)
	if index < 0 or AudioServer.is_bus_mute(index):
		return false
	# Lazy immutable samples avoid extra synthesis at Settings startup.
	if not _samples.has(bus):
		if bus == EFFECTS:
			_samples[bus] = Sfx._synth(Sfx.SPECS[&"shield"],&"shield")
		else:
			_samples[bus] = WarningAudio._synth(Enemy.Behavior.BROADSIDE)
	player.bus = bus
	player.stream = _samples[bus]
	player.volume_db = float(Sfx.SPECS[&"shield"][3]) if bus == EFFECTS else float(WarningAudio.SPECS[Enemy.Behavior.BROADSIDE][3])
	last_bus = bus
	play_count += 1
	player.play()
	return true

func stop() -> void:
	last_bus = &""
	if is_instance_valid(player):
		player.stop()
		player.stream = null

func _exit_tree() -> void:
	stop()
