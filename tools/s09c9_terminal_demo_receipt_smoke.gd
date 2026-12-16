extends SceneTree
const Variants:=preload("res://combat/strategy/physical_source_variants.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const Terminal:=preload("res://combat/terminal_encounter.gd")
const Outcome:=preload("res://profile/core_outcome.gd")
const Ship:=preload("res://prototype/vanguard.tscn")
const Opening:=preload("res://combat/encounters/opening_waves.tres")
const Crimson:=preload("res://combat/encounters/crimson_nebula.tres")
const Hive:=preload("res://combat/encounters/hive.tres")
const Lab:=preload("res://rc/test_lab.gd")
const Field:=preload("res://combat/combat_field.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
var failures:=0
func check(ok:bool,message:String)->void:
	if not ok:failures+=1;printerr(message)
func _initialize()->void:
	call_deferred("_run")
func fixture(module:StringName)->CombatEncounter:
	var stock:CombatEncounter=Crimson if module==Demo.FLARE else (Hive if module==Demo.RELAY else Opening)
	var enc:=stock.duplicate(false) as CombatEncounter
	enc.enemies=stock.enemies.duplicate();enc.routes=stock.routes.duplicate();enc.clear_conditions=stock.clear_conditions.duplicate()
	enc.waves=[]
	var wave:=WaveDefinition.new();wave.id=&"intro"
	var clear:=WaveClear.new();clear.id=&"intro_clear";enc.clear_conditions.append(clear);wave.clear_id=clear.id
	if module!=Demo.WARDEN:Dynamic._rook(enc,wave,"demo","base",0.0,false)
	else:
		var def:EnemyDefinition=Opening.enemies.filter(func(e):return e.id==&"bastion")[0]
		var route:=FlightRoute.new();route.id=&"demo_path";route.points=PackedVector2Array([Vector2(184,-50),Vector2(184,250),Vector2(184,250),Vector2(184,250),Vector2(184,-50)]);route.travel_seconds=6.0;route.exits_on_completion=true
		enc.routes.append(route)
		var a:=SpawnEvent.new();a.id=&"demo";a.enemy_id=def.id;a.route_id=route.id;a.attack_at_seconds=2.65;a.attack_interval_seconds=4.5;a.core_open_seconds=2.8
		wave.spawns.append(a)
	enc.waves.append(wave);enc.waves.append(stock.waves.back())
	return enc
func drive(base:CombatEncounter,result:Dictionary,module:StringName,witness:bool,store:Node)->void:
	var before:=Pacing.signature(store.profile)
	var d:=Director.new(result.encounter);d.physical_equipment_recovery=true
	check(d.install_equipment_demo_gate(base,&"intro",&"demo",module,result.debit_q,store),"Exact real earlier terminal signature authority")
	var scene:=Sortie.new();scene._waves=d;scene.run.reset(3)
	if witness:scene._threats.demonstration_fired.connect(scene._launch_demonstration)
	d.reset()
	var safe:=Vector2(648,864);scene._previous_ship_position=safe
	for tick in range(1,901):
		var now:=tick/60.0;scene.run.advance(1.0/60)
		d.advance(now)
		for a in d.live_enemies.duplicate():
			if Field.CLASSIC.has_point(a.position) and d.can_damage(a):d.damage(a,a.health)
		d.resolve_specials();d.resolve_groups()
		scene._threats.advance(d.live_enemies,now,safe,safe)
		scene._advance_bolts(1.0/60,Field.CLASSIC,safe)
		scene.run.settle_core_contacts();d.resolve_clear()
		if d.terminal_scene()!=null and scene._manifest_safe_boundary():break
	check(d.terminal_scene()!=null and scene.run.is_alive(),"Real earlier source resolved to exact terminal")
	if d.terminal_scene()==null:scene.free();return
	var boss:=d.terminal_scene().instantiate() as Terminal
	var ship:=Ship.instantiate();root.add_child(ship);ship.set_physics_process(false)
	boss.ship=ship;boss.run=scene.run
	check(not boss.configure_demo_salvage_gate(d,null),"No unauthorized terminal demo gate")
	check(boss.configure_demo_salvage_gate(d,store),"Exact bound private Lab terminal gate")
	for audio in boss.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(boss);boss.set_physics_process(false)
	var target:=-1
	for part in boss.salvage_ids():
		if boss.salvage_ids()[part]==module:target=part
		else:boss.damage_part(part,boss.hp[part])
	check(target>=0,"Actual specific intact terminal module")
	boss.damage_part(0,boss.hp[0]);scene.run.advance(1.0/60);scene.run.settle_core_contacts(boss.core_destroyed());boss.resolve_step()
	check(boss.survivors==[target] and boss.final_hp[target]>0,"Actual intact survivor fact unchanged")
	if witness:
		check(boss.outcome==Terminal.Outcome.OFFER,"Actual witnessed intact module offered")
		boss.confirm_salvage(target)
		check(boss.confirmed_id==module and scene.run.pending_unlocks.has(module),"Actual terminal intact confirmation pending")
	else:
		check(boss.outcome==Terminal.Outcome.VICTORY and boss.confirmed_id.is_empty(),"Unwitnessed intact module not offered; victory still resolves")
		boss.confirm_salvage(target)
		check(not scene.run.pending_unlocks.has(module),"No fabricated terminal reward")
	check(Outcome.capture(boss,{},{}).is_empty() and Pacing.signature(store.profile)==before,"Candidate cannot enter existing campaign banking")
	var events:=d.equipment_demo_events()
	check(events.filter(func(e):return e.kind==&"committed").size()==(1 if witness else 0) and events.filter(func(e):return e.kind==&"terminal_recovered").size()==(1 if witness else 0),"Actual completed signature and intact terminal receipt count")
	boss.free();ship.free();scene.free()
func _run()->void:
	var cases:=0;var store:=Lab.fresh()
	check(store!=null,"Private Lab store")
	if store==null:quit(1);return
	for module in [Demo.WARDEN,Demo.FLARE,Demo.RELAY,Demo.RACK]:
		var base:=fixture(module);var result:=Variants.equipment_demo(base,&"intro",&"demo",module,4096)
		check(result.ok,"Exact terminal and actual earlier source "+str(result.get("reason","")))
		if not result.ok:continue
		for witness in [true,false]:drive(base,result,module,witness,store);cases+=1
	store.free()
	print("S09c9 actual terminal demonstration salvage cases=%d failures=%d"%[cases,failures])
	quit(failures)
