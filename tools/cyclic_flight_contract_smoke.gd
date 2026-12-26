extends SceneTree
const Cycle := preload("res://combat/strategy/cyclic_flight.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func actor(id: StringName) -> SpawnEvent:
	var value:=SpawnEvent.new()
	value.id=id
	return value

func _initialize() -> void:
	var wave := WaveDefinition.new()
	var lone := actor(&"rook")
	var leader := actor(&"leader")
	var escort := actor(&"escort")
	var panel := actor(&"panel")
	panel.demo_rail_panel_for=&"rail"
	wave.spawns=[lone,leader,escort,panel]
	var group := WaveDefinition.Group.new()
	group.coordinator=leader.id
	group.escorts=[escort.id]
	wave.groups=[group]
	check(Cycle.completion(wave,lone,false)==Cycle.Completion.REPEAT,"Standalone same-model actor repeats")
	check(Cycle.completion(wave,leader,false)==Cycle.Completion.FORMATION_RETREAT,"Actual coordinator relationship")
	check(Cycle.completion(wave,escort,false)==Cycle.Completion.FORMATION_RETREAT,"Actual escort relationship")
	check(Cycle.completion(wave,escort,true)==Cycle.Completion.REPEAT,"Required escort never leaves")
	escort.reward_id=&"reward"
	check(Cycle.completion(wave,escort,false)==Cycle.Completion.REPEAT,"Reward escort never leaves")
	check(Cycle.completion(wave,panel,false)==Cycle.Completion.DEMONSTRATION_PANEL,"Explicit panel only")
	var routes := [
		PackedVector2Array([Vector2(540,-45), Vector2(540,230), Vector2(550,250), Vector2(620,880), Vector2(760,1010)]),
		PackedVector2Array([Vector2(184,-50),Vector2(184,250),Vector2(254,320),Vector2(184,-50)]),
		PackedVector2Array([Vector2(-45,340),Vector2(360,340),Vector2(765,340)]),
		PackedVector2Array([Vector2(275,340)]),
		PackedVector2Array([Vector2(200,100),Vector2(210,300)])
	]
	for points: PackedVector2Array in routes:
		var route:=FlightRoute.new()
		route.points=points
		route.travel_seconds=5.6
		var path:=Cycle.return_path(route,18.0)
		var seconds:=Cycle.return_seconds(path)
		check(path[0].is_equal_approx(points[-1]),"No jump at end of outbound path")
		check(path[-1].is_equal_approx(points[0]),"Same original entry before next cycle")
		check(Cycle.return_position(path,0.0).is_equal_approx(points[-1]),"First return sample")
		check(Cycle.return_position(path,seconds).is_equal_approx(points[0]),"Last return sample")
		check(seconds>=Cycle.MIN_RECOVERY_SECONDS,"Recovery interval")
		var previous:=path[0]
		for tick in range(1,roundi(seconds*60.0)+1):
			var at:=Cycle.return_position(path,tick/60.0)
			check(previous.distance_to(at)<=Cycle.RETURN_SPEED/60.0+.01,"Continuous bounded-speed return")
			previous=at
		if not points[0].is_equal_approx(points[-1]):
			check(Array(path).any(func(p):return p.y<0),"Return travels above combat field")
	print("CYCLIC FLIGHT CONTRACT: failures=",failures)
	quit(0 if failures==0 else 1)
