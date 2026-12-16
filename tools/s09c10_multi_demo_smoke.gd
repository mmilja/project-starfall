extends SceneTree
const Variants:=preload("res://combat/strategy/physical_source_variants.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const Terminal:=preload("res://combat/terminal_encounter.gd")
const Ship:=preload("res://prototype/vanguard.tscn")
const Opening:=preload("res://combat/encounters/opening_waves.tres")
const Moved:=preload("res://combat/core_sector_rewards.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Field:=preload("res://combat/combat_field.gd")
const Lab:=preload("res://rc/test_lab.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
var failures:=0
func check(ok:bool,message:String)->void:
	if not ok:failures+=1;printerr(message)
func _initialize()->void:
	call_deferred("_run")
func fixture()->CombatEncounter:
	var enc:=Opening.duplicate(false) as CombatEncounter
	enc.enemies=Opening.enemies.duplicate();enc.routes=Opening.routes.duplicate();enc.clear_conditions=Opening.clear_conditions.duplicate()
	enc.waves=[]
	for i in 3:
		var w:=WaveDefinition.new();w.id=StringName("intro_%d"%i)
		var clear:=WaveClear.new();clear.id=StringName("intro_clear_%d"%i);enc.clear_conditions.append(clear);w.clear_id=clear.id
		if i<2:Dynamic._rook(enc,w,"demo_%d"%i,"base",0.0,i==1)
		else:
			var def:EnemyDefinition=Opening.enemies.filter(func(e):return e.id==&"bastion")[0]
			var route:=FlightRoute.new();route.id=&"demo_2_path";route.points=PackedVector2Array([Vector2(184,-50),Vector2(184,250),Vector2(184,250),Vector2(184,250),Vector2(184,-50)]);route.travel_seconds=6.0;route.exits_on_completion=true
			enc.routes.append(route)
			var a:=SpawnEvent.new();a.id=&"demo_2";a.enemy_id=def.id;a.route_id=route.id;a.attack_at_seconds=2.65;a.attack_interval_seconds=4.5;a.core_open_seconds=2.8
			w.spawns.append(a)
		enc.waves.append(w)
	for w in Opening.waves:
		if w.id in [&"rook_lanes",&"bastion_lane",&"iron_warden"]:enc.waves.append(w)
	return enc
func drive(base:CombatEncounter,actual:CombatEncounter,specs:Array,witnesses:Array,store:Node)->void:
	var d:=Director.new(actual);d.physical_equipment_recovery=true
	var bind:=Moved.bind("orbital_defense",actual,[])
	check(bind.ok,"Original moved and authored sources")
	d.core_sector_rewards=bind.rows
	check(not d.install_equipment_demo_gates(base,[specs[0],specs[0]],store),"Duplicate source/module refused")
	check(not d.install_equipment_demo_gates(base,[specs[0]],store),"Incomplete composition refused")
	check(not d.install_equipment_demo_gates(base,specs,null),"No unauthorized bank or lab")
	check(d.install_equipment_demo_gates(base,specs,store),"Exact atomic three-gate composition")
	var scene:=Sortie.new();scene._waves=d;scene.run.reset(3)
	var range_tool:=RangeTool.new(scene.run,d);range_tool.physical_drop_origins=true
	scene._threats.demonstration_fired.connect(func(at,m,i):
		if m in witnesses:scene._launch_demonstration(at,m,i))
	d.reset()
	var safe:=Vector2(648,864);scene._previous_ship_position=safe
	for tick in range(1,6001):
		var now:=tick/60.0;scene.run.advance(1.0/60)
		d.advance(now)
		for a in d.live_enemies.duplicate():
			if Field.CLASSIC.has_point(a.position) and d.can_damage(a):d.damage(a,a.health)
		d.resolve_specials();d.resolve_groups();d.resolve_controllers()
		scene._threats.advance(d.live_enemies,now,safe,safe)
		scene._advance_bolts(1.0/60,Field.CLASSIC,safe)
		scene.run.settle_core_contacts()
		d.resolve_clear()
		var collector:=safe
		if not range_tool._capsules.is_empty():collector.x=clampf(range_tool._capsules[0].position.x,72.0,648.0)
		range_tool._advance_capsules(1.0/60.0,Field.CLASSIC,collector,collector)
		if d.terminal_scene()!=null and scene._manifest_safe_boundary() and range_tool._capsules.is_empty():break
	for module in [Demo.SPREADER,Demo.CROSSLINE]:check(scene.run.pending_unlocks.has(module)==(module in witnesses),"Distinct actual physical recovery cannot borrow another signature "+str(module))
	check(d.terminal_scene()!=null and scene.run.is_alive(),"Real terminal reached")
	if d.terminal_scene()!=null:
		var boss:=d.terminal_scene().instantiate() as Terminal
		var ship:=Ship.instantiate();root.add_child(ship);ship.set_physics_process(false)
		boss.ship=ship;boss.run=scene.run;check(boss.configure_demo_salvage_gate(d,store),"Actual bound terminal in multi-gate attempt")
		for audio in boss.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
		root.add_child(boss);boss.set_physics_process(false)
		var target:=-1
		for part in boss.salvage_ids():
			if boss.salvage_ids()[part]==Demo.WARDEN:target=part
			else:boss.damage_part(part,boss.hp[part])
		boss.damage_part(0,boss.hp[0]);scene.run.advance(1.0/60);scene.run.settle_core_contacts(boss.core_destroyed());boss.resolve_step()
		boss.confirm_salvage(target)
		check(boss.survivors==[target] and scene.run.pending_unlocks.has(Demo.WARDEN)==(Demo.WARDEN in witnesses),"Actual terminal receipt independent of ordinary recovered modules")
		boss.free();ship.free()
	d.reset();check(d.equipment_demo_events().is_empty(),"Reset all independent receipts")
	scene.free()
func _run()->void:
	var store:=Lab.fresh();check(store!=null,"Private Lab store")
	if store==null:quit(1);return
	var before:=Pacing.signature(store.profile)
	var base:=fixture();var actual:=base;var specs:Array=[]
	for i in 3:
		var module:StringName=[Demo.SPREADER,Demo.CROSSLINE,Demo.WARDEN][i]
		var wave:=StringName("intro_%d"%i);var owner:=StringName("demo_%d"%i)
		var result:=Variants.equipment_demo(actual,wave,owner,module,4096)
		check(result.ok,"Exact successive paid source "+str(result.get("reason","")))
		if not result.ok:store.free();quit(1);return
		specs.append({"wave":wave,"owner":owner,"module":module,"available":result.debit_q})
		actual=result.encounter
	var cases:=0
	for witnesses in [[Demo.SPREADER,Demo.CROSSLINE,Demo.WARDEN],[Demo.CROSSLINE]]:
		drive(base,actual,specs,witnesses,store);cases+=1
	check(Pacing.signature(store.profile)==before,"No multi-gate Lab profile bank")
	store.free()
	print("S09c10 actual multi-demo composition cases=%d failures=%d"%[cases,failures])
	quit(failures)
