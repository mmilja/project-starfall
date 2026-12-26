extends SceneTree
const Proof := preload("res://combat/strategy/cyclic_pressure_proof.gd")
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

func staged_pressure_proof()->void:
	for row in [[0.0,5],[14.999,5],[15.0,6],[29.999,6],[30.0,7],[44.999,7],[45.0,8],[100.0,8]]:
		check(Proof.allowance(row[0])==row[1],"Time-dependent allowance")
	var hazards:=[]
	var minima:={}
	var periods:={}
	var source_periods:=[360,720,150,144,200,180,120,600]
	var contact:=[38,398,128,110,78,38,38,278]
	for i in 8:
		var id:=StringName("source%d"%i)
		var p:int=source_periods[i]
		var f:int=contact[i]
		minima[id]={"minimum":p,"first_completed":mini(p,f+20)}
		periods[id]=p
		hazards.append({"id":id,"channel":id,"span":Vector2i(f,f+3),"cue":f-15,"band":Vector2(350,355),"independent":true,"closure":false,"source":id})
	var proof:=Proof.prove(hazards,minima,periods,3600)
	check(proof.ok and proof.peak==8 and proof.sustainable_cells>0,"All-phase staged proof permits all eight only after witnessed survival")
	var early:=minima.duplicate(true)
	for id in early:early[id].first_completed=7200
	var invalid:=Proof.prove(hazards,early,periods,3600)
	check(not invalid.ok and String(invalid.reason).begins_with("Conditional"),"Do not assume higher allowance just because time has elapsed")
	var blocked:=hazards.duplicate(true)
	blocked[0].band=Vector2(0,720)
	check(not Proof.prove(blocked,minima,periods,3600).ok,"Even one unavoidable channel fails corridor proof")
	var short:=hazards.duplicate(true)
	short[0].cue=short[0].span.x-1
	check(not Proof.prove(short,minima,periods,3600).ok,"No shortened warning")
	# A once-only death at an arbitrary later phase is covered by a
	# conservative permanent reserve. It must not vanish at the original
	# finite tail boundary, nor be mistaken for an emitting live actor.
	var one:={"a":{"minimum":360,"first_completed":120}}
	var one_period:={"a":360}
	var death_hazard:={"id":&"death","channel":&"death","span":Vector2i(250,260),"cue":100,"band":Vector2(72,360),"independent":true,"closure":false,"source":&"","persistent_reserve":true}
	var late:={"id":&"late","channel":&"a","span":Vector2i(340,350),"cue":300,"band":Vector2(360,648),"independent":true,"closure":false,"source":&"a"}
	check(not Proof.prove([death_hazard,late],one,one_period,360).ok,"Persistent death reserve cannot vanish before a later repeat")
	death_hazard.band=Vector2(72,180)
	check(Proof.prove([death_hazard,late],one,one_period,360).ok,"Real conservative death reserve leaves a sustainable escape corridor")
	print("CYCLIC PHASE proof=",proof," early=",invalid)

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
	var low:=FlightRoute.new()
	low.points=PackedVector2Array([Vector2(-35,850),Vector2(-35,850),Vector2(130,850),Vector2(225,850),Vector2(-35,850)])
	low.travel_seconds=5.0;low.exits_on_completion=true
	var sweeper:=EnemyDefinition.new();sweeper.behavior=EnemyDefinition.Behavior.WRAITH;sweeper.radius=15.0
	var recovery:=Cycle.actor_return_path(low,sweeper)
	check(recovery[0]==low.points[-1] and recovery[-1]==low.points[0],"Low closed path preserves exact endpoints")
	check(Array(recovery).any(func(p):return p.y<0),"Low closed sweep actually returns to the top")
	check(Array(recovery).any(func(p):return p.x>=72 and p.x<=648 and p.y>=0 and p.y<500),"Same hull provides visible upper recovery opportunity")
	staged_pressure_proof()
	print("CYCLIC FLIGHT CONTRACT: failures=",failures)
	quit(0 if failures==0 else 1)
