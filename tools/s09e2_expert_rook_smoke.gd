extends SceneTree
const Evasion:=preload("res://combat/strategy/evasive_family.gd")
const Compiler:=preload("res://combat/strategy/strategy_packet_compiler.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func _initialize()->void:
	call_deferred("verify")
func source(right:bool)->CombatEncounter:
	var enc:=CombatEncounter.new();enc.id=&"c21_internal_manifest"
	var clear:=WaveClear.new();clear.id=&"clear";enc.clear_conditions.append(clear)
	var w:=WaveDefinition.new();w.id=&"rook_wave";w.clear_id=clear.id
	Dynamic._rook(enc,w,"rook","base",0.0,right)
	enc.waves.append(w)
	return enc
func drive(result:Dictionary)->void:
	var d:=Director.new(result.encounter);check(d.validation_errors.is_empty(),"Real bounded source")
	var scene:=Sortie.new();scene._waves=d;scene.run.reset(5)
	scene._threats.lane_fired.connect(scene._launch_lane)
	var bolts:Array=[];scene.hostile_bolt_committed.connect(func(b):bolts.append(b))
	var path:=result.encounter.routes[0] as FlightRoute
	var tells:=0;var actual_points:={}
	var ship:=Vector2(360,864);scene._previous_ship_position=ship;d.reset()
	for tick in range(1,601):
		var now:=tick/60.0;scene.run.advance(1.0/60.0);d.advance(now)
		for a in d.live_enemies:
			var age:float=now-a.started_at
			check(a.position.is_equal_approx(path.position_at(age)),"Actual source path not runtime random motion")
			if not a.route.local_turn_tell(age).is_empty():tells+=1
			if absf(age-2.65)<.018 or absf(age-5.05)<.018:actual_points[roundi(age*60)]=a.position
		scene._threats.advance(d.live_enemies,now,ship,ship)
		scene._advance_bolts(1.0/60.0,Rect2(0,0,720,960),ship);scene._previous_ship_position=ship;scene.run.settle_core_contacts()
		if d.live_enemies.is_empty() and not bolts.is_empty() and scene._bolts.is_empty():break
	check(tells>0 and bolts.size()==4 and scene.run.is_alive(),"Real lateral tells and unchanged finite firing cadence")
	for b in bolts:
		check(b.threat_source.authored_id==&"rook","Actual moving Rook muzzle ownership")
		var at:=path.position_at(b.threat_source.committed_at)
		check(is_equal_approx(absf(b.threat_source.launch_anchor.x-at.x),9.0),"Actual shot follows moved hull")
	scene.free()
func verify()->void:
	var cases:=0
	for right in [false,true]:
		for mode in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN]:
			var enc:=source(right);var before:=Pacing.signature(enc);var seen:={}
			for n in range(1,65):
				var seed:=Seed.derive("%032x"%n,mode)
				var result:=Evasion.compile(enc,enc.id,&"rook_wave",&"rook",seed)
				check(result.ok,"Legal exact Expert Rook "+str(result.get("reason","")))
				if not result.ok:break
				if seen.has(result.variant):continue
				seen[result.variant]=true
				check(Evasion.verify(result,enc,enc.id,&"rook_wave",&"rook",seed) and Pacing.signature(enc)==before,"Exact seed replay and immutable base")
				var proposed:=Compiler.compile(enc,enc.id,&"rook_wave",seed,{"evasive":&"rook"},4096)
				check(proposed.ok and proposed.rows.size()==3 and Compiler.verify(proposed,enc,enc.id,&"rook_wave",seed,{"evasive":&"rook"},4096),"All three branches declared and priced in real grammar")
				if proposed.ok:check(not Compiler.compile(enc,enc.id,&"rook_wave",seed,{"evasive":&"rook"},proposed.debit_q-1).ok,"Underpaid alternate refused")
				drive(result);cases+=1
				if seen.size()==3:break
			check(seen.size()==3,"All mirrored Expert variants observed")
			check(not Evasion.compile(enc,enc.id,&"rook_wave",&"rook",Seed.derive("1".repeat(32),Seed.NORMAL)).ok,"No Normal Rook opt-in")
	print("S09e2 actual Expert Rook cases=%d failures=%d"%[cases,failures])
	quit(1 if failures>0 else 0)
