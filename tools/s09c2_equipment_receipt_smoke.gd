extends SceneTree
const Variants:=preload("res://combat/strategy/physical_source_variants.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Crimson:=preload("res://combat/encounters/crimson_nebula.tres")
const Opening:=preload("res://combat/encounters/opening_waves.tres")
const Moved:=preload("res://combat/core_sector_rewards.gd")
const Lab:=preload("res://rc/test_lab.gd")
const Threat:=preload("res://combat/threat_source.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
var failures:=0
func check(ok:bool,message:String)->void:
	if not ok:failures+=1;printerr(message)
func _initialize()->void:
	call_deferred("_run")
func fixture(module:StringName)->CombatEncounter:
	var stock:CombatEncounter=Crimson if module==Demo.THREADBEAM else Opening
	var enc:=stock.duplicate(false) as CombatEncounter
	enc.requires_terminal=false;enc.enemies=stock.enemies.duplicate();enc.routes=stock.routes.duplicate();enc.clear_conditions=stock.clear_conditions.duplicate()
	enc.waves=[]
	var wave:=WaveDefinition.new();wave.id=&"intro"
	var clear:=WaveClear.new();clear.id=&"intro_clear";enc.clear_conditions.append(clear);wave.clear_id=clear.id
	Dynamic._rook(enc,wave,"demo","base",0.0,false)
	enc.waves.append(wave)
	for w in stock.waves:
		if w.id==(&"rook_lanes" if module==Demo.SPREADER else (&"split_signal" if module==Demo.THREADBEAM else &"bastion_lane")):enc.waves.append(w);break
	return enc
func drive(base:CombatEncounter,result:Dictionary,module:StringName,witness:bool,collect:bool,store:Node)->void:
	var profile_before:=Pacing.signature(store.profile)
	var d:=Director.new(result.encounter);d.physical_equipment_recovery=true
	if module in [Demo.CROSSLINE,Demo.THREADBEAM]:
		var bind:=Moved.bind(String(result.encounter.id),result.encounter,[])
		check(bind.ok,"Original moved carrier preserved")
		d.core_sector_rewards=bind.rows
	check(not d.install_equipment_demo_gate(base,&"intro",&"demo",module,result.debit_q,null),"Unverified activation refused")
	check(not d.install_equipment_demo_gate(base,&"intro",&"demo",module,result.debit_q-1,store),"Underpaid authority refused")
	check(d.install_equipment_demo_gate(base,&"intro",&"demo",module,result.debit_q,store),"Exact candidate Lab authority")
	check(not d.install_equipment_demo_gate(base,&"intro",&"demo",module,result.debit_q,store),"Duplicate activation refused")
	var scene:=Sortie.new();scene._waves=d;scene.run.reset(3)
	var range_tool:=RangeTool.new(scene.run,d);range_tool.physical_drop_origins=true
	if witness:scene._threats.demonstration_fired.connect(scene._launch_demonstration)
	scene.equipment_demonstration_beam_started.connect(func(b):check(not d.observe_equipment_beam_completion(b,scene._demo_beams),"Premature beam proof rejected"))
	scene.equipment_demonstration_committed.connect(func(m,source,index,bolts):check(not d.observe_equipment_demo(m,source,index,bolts,scene._bolts),"Duplicate actual proof rejected"))
	d.reset()
	check(not d.observe_equipment_demo(module,Threat.new(Threat.Kind.ENEMY_MUZZLE,&"demo",0,Vector2.ZERO,0.0),0,[],[]),"No real committed projectiles cannot mint proof")
	var source_serial:=-1;var carrier_serial:=-1
	var carrier_death:=Vector2.INF
	var carrier_id:=&"rook_carrier" if module==Demo.SPREADER else (&"signal_rook" if module==Demo.THREADBEAM else &"bastion")
	var safe:=Vector2(648,864);scene._previous_ship_position=safe
	for tick in range(1,2701):
		var now:=tick/60.0;scene.run.advance(1.0/60.0)
		d.advance(now)
		for a in d.live_enemies.duplicate():
			if a.spawn.id==&"demo":source_serial=a.serial
			if a.spawn.id==carrier_id:carrier_serial=a.serial
			if a.position.y>=0.0 and d.can_damage(a):
				if a.spawn.id==carrier_id:
					carrier_death=a.position
					check(not d._equipment_recovery_allowed(module,carrier_id,a.serial),"Live carrier cannot consume demo proof before lethal contact")
					if module==Demo.SPREADER:
						d._award_reward(&"rook_recovery",a.position,&"kill",carrier_id,a.serial)
						check(range_tool._capsules.is_empty(),"Direct fabricated recovery before lethal is refused")
				d.damage(a,a.health)
		d.resolve_specials();d.resolve_groups()
		scene._threats.advance(d.live_enemies,now,safe,safe)
		scene._advance_bolts(1.0/60.0,Rect2(0,0,720,960),safe)
		scene.run.settle_core_contacts()
		d.resolve_clear()
		# Actual falling capsule, actual swept collection near player
		# line. A miss continues offscreen instead of banking.
		var collector:=safe
		if not range_tool._capsules.is_empty():
			var capsule=range_tool._capsules[0]
			collector.x=clampf(capsule.position.x,72.0,648.0) if collect else (648.0 if capsule.position.x<360.0 else 72.0)
		range_tool._advance_capsules(1.0/60.0,Rect2(0,0,720,960),collector,collector)
		if d.wave_index>=d._encounter.waves.size() and range_tool._capsules.is_empty():break
	var events:=d.equipment_demo_events()
	var commits:=events.filter(func(e):return e.kind==&"committed")
	var rewards:=events.filter(func(e):return e.kind==&"recovered")
	var spawned:=range_tool.capsule_trace.filter(func(e):return e.id==module and e.outcome=="spawned")
	check(carrier_serial>=0 and source_serial>=0 and carrier_serial!=source_serial and carrier_death.is_finite(),"Actual later carrier died distinct from actual source")
	check(commits.size()==(Demo.count(module) if witness else 0) and rewards.size()==(1 if witness else 0),"Complete actual witness gates later lethal carrier")
	check(spawned.size()==(1 if witness else 0),"Only witnessed actual recovery spawns capsule")
	if witness and spawned.size()==1:check(spawned[0].position==carrier_death and rewards[0].serial==carrier_serial and rewards[0].demonstration_serial==source_serial,"Actual capsule origin and two serial provenance")
	check(scene.run.pending_unlocks.has(module)==(witness and collect),"Physical collected recovery pending, never grant on spawn or miss")
	check(Pacing.signature(store.profile)==profile_before,"No profile bank on actual Lab collection")
	d.reset();scene.run.reset(3)
	check(d.equipment_demo_events().is_empty() and scene.run.pending_unlocks.is_empty() and Pacing.signature(store.profile)==profile_before,"Retry clears proof and hypothetical inventory; no Lab bank")
	scene.free()
func _run()->void:
	var actual:=0
	var prior_cases:=0
	var store:=Lab.fresh()
	check(store!=null,"Private Lab store")
	if store==null:quit(1);return
	for module in [Demo.SPREADER,Demo.CROSSLINE,Demo.THREADBEAM]:
		var base:=fixture(module)
		var result:=Variants.equipment_demo(base,&"intro",&"demo",module,4096)
		check(result.ok,"Exact original carrier plus actual legal earlier source "+str(result.get("reason","")))
		if not result.ok:continue
		for mode in [[true,true],[true,false],[false,true]]:
			drive(base,result,module,mode[0],mode[1],store);actual+=1
			if module!=Demo.THREADBEAM:prior_cases+=1
	store.free()
	print("S09c2 actual demo recovery cases=%d failures=%d"%[prior_cases,failures])
	print("S09c4 combined actual demo recovery cases=%d failures=%d"%[actual,failures])
	quit(failures)
