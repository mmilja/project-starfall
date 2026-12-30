extends Node
## Presentation of already-emitted, visible special warning facts only.
## No attack, movement, timing, budget, collision or persistence authority.
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const RATE := 22050
const QUIET_GAP := .24
# Short original oscillator signals: soft rising repair, two-pulse mine
# caution, descending broadside alarm. All use the independent warning bus.
const SPECS := {
	Enemy.Behavior.MENDER: [0.18, 660.0, 900.0, -15.0, 1],
	Enemy.Behavior.MINE_LAYER: [0.22, 530.0, 770.0, -10.0, 2],
	Enemy.Behavior.BROADSIDE: [0.24, 1080.0, 570.0, -10.0, 3]
}
static var _shared_streams: Dictionary = {}
var streams: Dictionary = {}
var player: AudioStreamPlayer
var counts: Dictionary = {}
var last_source := -1
var _waves: Variant
var _run: Variant
var _field := Rect2()
var _seen: Dictionary = {}
var _last_at := -INF
var _last_priority := 0

func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.name = "SpecialWarningCue"
	player.bus = &"Warning Signals"
	add_child(player)
	if _shared_streams.is_empty():
		for behavior in SPECS:
			_shared_streams[behavior] = _synth(behavior)
	streams = _shared_streams.duplicate()

func bind(waves: Variant, run: Variant, field: Rect2) -> void:
	# The owning actual sortie binds after its own _ready has created the
	# director. No guessed timer is scheduled and no private source is read.
	if _waves != null and _waves.special_warning.is_connected(_on_special_warning):
		_waves.special_warning.disconnect(_on_special_warning)
	_waves = waves
	_run = run
	_field = field
	reset()
	if _waves != null:
		_waves.special_warning.connect(_on_special_warning)

static func _synth(behavior: int) -> AudioStreamWAV:
	var spec: Array = SPECS[behavior]
	var duration: float = spec[0]
	var f0: float = spec[1]
	var f1: float = spec[2]
	var n := ceili(duration * RATE)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var u := clampf(t / duration, 0.0, 1.0)
		var phase := TAU * (f0*t + (f1-f0)*t*t/(2.0*duration))
		var envelope := minf(t/.006,1.0)*pow(1.0-u,1.25)
		var signal_value := sin(phase)
		match behavior:
			Enemy.Behavior.MENDER:
				signal_value = .76*sin(phase)+.24*sin(phase*1.5)
			Enemy.Behavior.MINE_LAYER:
				envelope *= .30+.70*pow(absf(sin(TAU*u)),3.0)
				signal_value = .82*sin(phase)+.18*sin(phase*2.0)
			Enemy.Behavior.BROADSIDE:
				signal_value = .76*sin(phase+.42*sin(TAU*23*t))+.24*sin(phase*1.5)
		pcm.encode_s16(i*2,roundi(clampf(.46*envelope*signal_value,-1.0,1.0)*32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = pcm
	return stream

func _on_special_warning(behavior: int) -> void:
	if not SPECS.has(behavior) or _waves == null or _run == null or not _run.is_alive():
		return
	var now: float = _run.elapsed_time
	var live: Dictionary = {}
	var source := -1
	# The existing signal exposes behavior, not source identity. Resolve
	# only freshly marked, currently visible live actors. Consume hidden
	# marks too so their old cues cannot surface later after a reveal.
	for actor in _waves.live_enemies:
		live[actor.serial] = true
		if actor.definition.behavior != behavior or actor.spent or not is_finite(actor.next_attack_at):
			continue
		var attack_at: float = actor.next_attack_at
		var lead := attack_at - now
		if not is_equal_approx(actor.warned_attack_at,attack_at) or lead < 0.0 or lead > float(_waves.SPECIAL_WARNING)+.000001:
			continue
		if _seen.has(actor.serial) and is_equal_approx(float(_seen[actor.serial]),attack_at):
			continue
		_seen[actor.serial] = attack_at
		if actor.health <= 0 or actor.visibility < 1.0 or actor.withdrawing() or actor.returning() or not _field.has_point(actor.position):
			continue
		if behavior == Enemy.Behavior.MENDER:
			var recipient: Variant = _waves.repair_target(actor)
			if recipient == null or not _field.has_point(recipient.position):
				continue
		if source < 0:
			source = actor.serial
	# Keep the acknowledgement table bounded by live actor residency.
	for serial in _seen.keys():
		if not live.has(serial):
			_seen.erase(serial)
	if source >= 0 and not get_tree().paused:
		_play_warning(behavior,now,source)

func _play_warning(behavior: int, now: float, source: int) -> bool:
	var bus := AudioServer.get_bus_index(&"Warning Signals")
	if bus < 0 or AudioServer.is_bus_mute(bus) or not streams.has(behavior):
		return false
	var priority: int = SPECS[behavior][4]
	if now-_last_at < QUIET_GAP and priority <= _last_priority:
		return false
	_last_at = now
	_last_priority = priority
	player.stream = streams[behavior]
	player.volume_db = float(SPECS[behavior][3])
	player.play()
	counts[behavior] = int(counts.get(behavior,0))+1
	last_source = source
	return true

func reset() -> void:
	if is_instance_valid(player):
		player.stop()
		player.stream = null
	_seen.clear()
	counts.clear()
	last_source = -1
	_last_at = -INF
	_last_priority = 0

func _exit_tree() -> void:
	if _waves != null and _waves.special_warning.is_connected(_on_special_warning):
		_waves.special_warning.disconnect(_on_special_warning)
	_waves = null
	_run = null
	reset()
	streams.clear()
