extends SceneTree
# Source-geometry contract, not a substitute for matching live contacts or frame review.
const WaveDirector = preload("res://combat/wave_director.gd")
const GravityCurve = preload("res://combat/encounters/gravity_curve.gd")
const WorldProjector = preload("res://combat/world_projector.gd")
const Horizon = preload("res://combat/encounters/event_horizon.tres")
const Colony = preload("res://combat/encounters/dead_colony.tres")

var failures := 0

func expect(value: bool, label: String) -> void:
	if not value:
		printerr(label)
		failures += 1

func _initialize() -> void:
	var waves := WaveDirector.new(Horizon)
	expect(waves.validation_errors.is_empty(), "T10 Horizon catalog validates")
	waves.reset()
	expect(waves.startup_projectors.size() == 2, "zero-warning horizon has two persistent endpoints")
	for mirrored in [false, true]:
		var expected := GravityCurve.new(mirrored).position_at(0.0)
		expect(waves.startup_projectors.any(func(projector: WorldProjector) -> bool:
			return projector.kind == WorldProjector.Kind.CURVE and projector.muzzle == expected),
			"sector fixture exists before stepping to cue")
	expect(waves.warning_curve == null, "startup fixture is not itself a warning or threat")
	var colony := WaveDirector.new(Colony)
	expect(colony.validation_errors.is_empty(), "T10 Colony catalog validates")
	colony.reset()
	var checked := 0
	# Source compilation only; never use this to prove playable wave transitions.
	for i in Colony.waves.size():
		colony.wave_index = i
		var wave = Colony.waves[i]
		colony._set_world_projectors(wave)
		for rail in wave.rails:
			var fixture := colony.rail_projector(rail)
			expect(fixture != null, "authored rail has keyed physical projector")
			if fixture != null:
				expect(fixture.muzzle == Vector2((rail.left + rail.right) * 0.5, 0), "projector at exact pressure lane entrance")
				expect(not fixture.id.is_empty(), "physical source identity independent of controller")
				checked += 1
	expect(checked > 0, "rail assertion exercised")
	print("R48b physical world fixtures rails=%d startup=%d failures=%d" % [checked, waves.startup_projectors.size(), failures])
	quit(1 if failures else 0)
