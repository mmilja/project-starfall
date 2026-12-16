extends SceneTree

const ThreatSource := preload("res://combat/threat_source.gd")
const Director := preload("res://combat/wave_director.gd")
const Threats := preload("res://combat/enemy_threats.gd")
const Enemy := preload("res://combat/encounters/enemy_definition.gd")

var failures := 0

func expect(value: bool, label: String) -> void:
	if not value:
		printerr(label)
		failures += 1

func _initialize() -> void:
	var source := ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE, &"rook", 7, Vector2(220, 180), 2.4)
	var left: ThreatSource = source.at_muzzle(Vector2(211, 180))
	var right: ThreatSource = source.at_muzzle(Vector2(229, 180))
	expect(left.is_valid() and right.is_valid(), "valid twin shots")
	expect(left != right and left.launch_anchor != right.launch_anchor and source.launch_anchor == Vector2(220, 180), "independent exact origins")
	expect(left.authored_id == &"rook" and right.instance_serial == 7 and left.committed_at == 2.4, "authored source and commitment copied")
	expect(not ThreatSource.new(ThreatSource.Kind.WORLD_FIXTURE, &"", 0, Vector2.ZERO, 0).is_valid(), "anonymous source rejected by audit")
	var actual := _actual_rook()
	expect(actual > 0, "authored live Rook muzzle actually committed")
	print("R48a exact source snapshots and actual Rook emissions=%d failures=%d" % [actual, failures])
	quit(1 if failures else 0)

func _actual_rook() -> int:
	var encounter: CombatEncounter = load("res://combat/encounters/opening_waves.tres")
	var director := Director.new(encounter)
	var threats := Threats.new()
	var witnessed: Array[ThreatSource] = []
	threats.lane_fired.connect(func(at: Vector2):
		var source := threats.emitting_source
		if source == null:
			expect(false, "anonymous actual Rook launch")
			return
		var actors := director.live_enemies.filter(func(e): return e.serial == source.instance_serial)
		expect(source.is_valid() and source.kind == ThreatSource.Kind.ENEMY_MUZZLE and actors.size() == 1, "actual source identity")
		if actors.size() == 1:
			var actor = actors[0]
			expect(actor.spawn.id == source.authored_id and at == actor.position + Vector2(0, actor.radius) and at == source.launch_anchor, "actual live Rook muzzle position")
		witnessed.append(source))
	director.reset()
	for frame in range(1, 1500):
		var time := frame / 60.0
		director.advance(time)
		for enemy in director.live_enemies.duplicate():
			if enemy.definition.behavior != Enemy.Behavior.ROOK and director.can_damage(enemy):
				director.damage(enemy, enemy.health)
		threats.advance(director.live_enemies, time, Vector2(360, 864), Vector2(360, 864))
		director.resolve_clear()
		if not witnessed.is_empty():
			expect(threats.emitting_source == null, "synchronous metadata cleared after launch")
			break
	for link in threats.lane_fired.get_connections(): threats.lane_fired.disconnect(link.callable)
	return witnessed.size()
