extends SceneTree
const Compiler:=preload("res://combat/strategy/strategy_packet_compiler.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const Hive:=preload("res://combat/encounters/hive.tres")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func _initialize()->void:
	call_deferred("verify")
func fixture(right:bool)->Dictionary:
	var enc:=CombatEncounter.new();enc.id=&"c21_internal_manifest"
	var clear:=WaveClear.new();clear.id=&"clear"
	var w:=WaveDefinition.new();w.id=&"command_wave";w.clear_id=clear.id
	enc.clear_conditions.append(clear);enc.waves.append(w)
	Dynamic._rook(enc,w,"early_port","base",0.0,right)
	Dynamic._rook(enc,w,"early_starboard","base",0.0,not right)
	Dynamic._rook(enc,w,"late_port","base",8.0,right)
	Dynamic._rook(enc,w,"late_starboard","base",8.0,not right)
	var signal_def:EnemyDefinition=Hive.enemies.filter(func(e):return e.id==&"signal")[0]
	enc.enemies.append(signal_def)
	var route:=FlightRoute.new();route.id=&"command_path";route.travel_seconds=16.0;route.exits_on_completion=true
	route.points=PackedVector2Array([Vector2(350,150),Vector2(350,210),Vector2(350,210),Vector2(350,210),Vector2(350,-60)])
	enc.routes.append(route)
	var a:=SpawnEvent.new();a.id=&"commander";a.enemy_id=signal_def.id;a.route_id=route.id;w.spawns.append(a)
	var policy:={"owner":&"commander","members":[&"early_port",&"early_starboard",&"late_port",&"late_starboard"],"orders":[
		{"id":&"synchronize","kind":&"sync","warning":1.65,"commit":1.95,"expiry":4.0,"targets":[{"id":&"early_port","at":2.8},{"id":&"early_starboard","at":2.8}]},
		{"id":&"alternate","kind":&"alternate","warning":9.65,"commit":9.95,"expiry":12.0,"targets":[{"id":&"late_port","at":10.7},{"id":&"late_starboard","at":11.2}]}
	]}
	return {"enc":enc,"wave":w,"policy":policy}
func drive(result:Dictionary,f:Dictionary,kill:float,commits:int)->void:
	var d:=Director.new(result.encounter);d.reset()
	check(d.install_commander_orders({f.wave.id:f.policy}),"Actual finite two-order commander")
	var scene:=Sortie.new();scene._waves=d;scene.run.reset(5)
	scene._threats.lane_fired.connect(scene._launch_lane)
	var shots:Dictionary={};var bolts:Array=[]
	scene.hostile_bolt_committed.connect(func(b):bolts.append(b))
	scene._threats.lane_fired.connect(func(_at):
		var source=scene._threats.emitting_source
		if not shots.has(source.authored_id):shots[source.authored_id]=[]
		shots[source.authored_id].append(source.committed_at))
	var killed:=false;var ship:=Vector2(360,864);scene._previous_ship_position=ship
	for tick in range(1,1201):
		var now:=tick/60.0
		scene.run.advance(1.0/60.0);d.advance(now)
		for a in d.live_enemies.duplicate():
			if a.spawn.id==&"commander" and kill>=0 and now>=kill and not killed:d.damage(a,a.health);killed=not d.live_enemies.has(a)
		scene._threats.advance(d.live_enemies,now,ship,ship)
		scene._advance_bolts(1.0/60.0,Rect2(0,0,720,960),ship);scene._previous_ship_position=ship;scene.run.settle_core_contacts()
	var events:=d.commander_events()
	var actual:=events.filter(func(e):return e.state==&"committed")
	check(actual.size()==commits and (kill<0 or killed),"Actual owner priority decides later orders only")
	var first:=2.8 if commits>=1 else 2.65
	var second_port:=10.7 if commits>=2 else 10.65
	var second_starboard:=11.2 if commits>=2 else 10.65
	check(shots.size()==4 and is_equal_approx(shots.get(&"early_port",[0])[0],first) and is_equal_approx(shots.get(&"early_starboard",[0])[0],first),"First actual synchronized or base volley")
	check(is_equal_approx(shots.get(&"late_port",[0])[0],second_port) and is_equal_approx(shots.get(&"late_starboard",[0])[0],second_starboard),"Later actual alternate or base volley")
	check(bolts.size()==16 and scene.run.is_alive(),"Real finite volleys without extra owner shots")
	for b in bolts:check(b.threat_source.authored_id!=&"commander","Actual recipient-owned projectile")
	scene.free()
func verify()->void:
	var cases:=0
	for right in [false,true]:
		for mode in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN]:
			var f:=fixture(right);var before:=Pacing.signature(f.enc);var seed:=Seed.derive("1".repeat(32),mode)
			var result:=Compiler.expert_order_chain(f.enc,f.enc.id,f.wave.id,seed,f.policy,4096)
			check(result.ok,"Exact distinct order chain "+str(result.get("reason","")))
			if not result.ok:continue
			check(result.rows.size()==4 and Compiler.verify_expert_order_chain(result,f.enc,f.enc.id,f.wave.id,seed,f.policy,4096) and Pacing.signature(f.enc)==before,"Four legal paid branches, exact source unchanged")
			check(not Compiler.expert_order_chain(f.enc,f.enc.id,f.wave.id,seed,f.policy,result.debit_q-1).ok,"Unpaid chain rejected")
			check(not Compiler.expert_order_chain(f.enc,f.enc.id,f.wave.id,Seed.derive("1".repeat(32),Seed.NORMAL),f.policy,4096).ok,"Normal cannot opt in")
			for row in [[1.0,0],[5.0,1],[10.0,2],[-1.0,2]]:drive(result,f,row[0],row[1]);cases+=1
	print("S09e3 actual Expert command chains=%d failures=%d"%[cases,failures])
	quit(1 if failures>0 else 0)
