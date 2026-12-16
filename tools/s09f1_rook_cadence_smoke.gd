extends SceneTree
const Opening:=preload("res://combat/encounters/opening_waves.tres")
const Variant:=preload("res://combat/strategy/physical_source_variants.gd")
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
	var stock:EnemyDefinition=Opening.enemies.filter(func(e):return e.id==&"rook")[0]
	enc.enemies.append(stock)
	var route:=FlightRoute.new();route.id=&"rook_path";route.travel_seconds=6.0;route.exits_on_completion=true
	var x:=536.0 if right else 184.0
	route.points=PackedVector2Array([Vector2(x,-50),Vector2(x,250),Vector2(x,250),Vector2(x,250),Vector2(x,-50)])
	enc.routes.append(route)
	var a:=SpawnEvent.new();a.id=&"rook";a.enemy_id=stock.id;a.route_id=route.id;a.attack_at_seconds=2.65
	var clear:=WaveClear.new();clear.id=&"clear"
	var w:=WaveDefinition.new();w.id=&"rook_wave";w.clear_id=clear.id;w.spawns.append(a)
	enc.clear_conditions.append(clear);enc.waves.append(w)
	return enc
func drive(result:Dictionary,right:bool,hit:bool)->void:
	var d:=Director.new(result.encounter);check(d.validation_errors.is_empty(),"Actual selected cadence source")
	var scene:=Sortie.new();scene._waves=d;scene.run.reset(8)
	scene._threats.lane_fired.connect(scene._launch_lane)
	var bolts:Array=[];scene.hostile_bolt_committed.connect(func(b):bolts.append(b))
	var x:=536.0 if right else 184.0
	var ship:=Vector2(x-9 if hit else (72.0 if right else 648.0),864)
	scene._previous_ship_position=ship;d.reset()
	var times:Array=[]
	scene._threats.lane_fired.connect(func(_at):times.append(scene._threats.emitting_source.committed_at))
	for tick in range(1,721):
		var now:=tick/60.0
		scene.run.advance(1.0/60.0);d.advance(now)
		scene._threats.advance(d.live_enemies,now,ship,ship)
		scene._advance_bolts(1.0/60.0,Rect2(0,0,720,960),ship)
		scene._previous_ship_position=ship;scene.run.settle_core_contacts()
	var clocks:Array=result.detail.clocks
	check(times.size()==clocks.size() and bolts.size()==clocks.size()*2 and scene.run.is_alive(),"Exactly finite actual volleys and live projectile pairs")
	for i in mini(times.size(),clocks.size()):check(absf(times[i]-clocks[i])<.018,"Real cadence clock")
	check(scene.run.core_unshielded_contacts==(clocks.size() if hit else 0),"Actual contact or dodge for every finite source volley")
	for b in bolts:check(b.threat_source.authored_id==&"rook" and b.velocity.y>0,"Real visible muzzle ownership")
	scene.free()
func verify()->void:
	var cases:=0
	for right in [false,true]:
		for base_mode in [Seed.NORMAL,Seed.EXPERT]:
			var base_source:=source(right)
			var base_control:=Variant.rook_cadence(base_source,&"rook_wave",&"rook",Seed.derive("1".repeat(32),base_mode),1,4096)
			check(base_control.ok,"Actual Normal/Expert stock control")
			if base_control.ok:
				for hit in [false,true]:drive(base_control,right,hit);cases+=1
		for mode in [Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]:
			var enc:=source(right);var before:=Pacing.signature(enc);var seed:=Seed.derive("1".repeat(32),mode)
			var control:=Variant.rook_cadence(enc,&"rook_wave",&"rook",seed,1,4096)
			check(control.ok,"Actual stock cadence control "+str(control.get("reason","")))
			if not control.ok:continue
			for mult in [1,2,3]:
				var result:=Variant.rook_cadence(enc,&"rook_wave",&"rook",seed,mult,4096)
				check(result.ok,"Mode-local legal finite cadence "+str(result.get("reason","")))
				if not result.ok:continue
				check(result.proof.duration==control.proof.duration and result.detail.clocks.size()==mult+1 and result.detail.clocks.front()==control.detail.clocks.front() and result.detail.clocks.back()==control.detail.clocks.back() and Pacing.signature(enc)==before,"Exact matched source time and actual extra clocks")
				check((result.debit_q>control.debit_q)==(mult>1) and not Variant.rook_cadence(enc,&"rook_wave",&"rook",seed,mult,result.debit_q-1).ok,"Extra cadence source debit; underpayment refused")
				for hit in [false,true]:drive(result,right,hit);cases+=1
			for normal in [Seed.NORMAL,Seed.EXPERT]:
				check(not Variant.rook_cadence(enc,&"rook_wave",&"rook",Seed.derive("1".repeat(32),normal),2,4096).ok,"No extra cadence in base mode")
	print("S09f1 actual finite Rook cadence cases=%d failures=%d"%[cases,failures])
	quit(1 if failures>0 else 0)
