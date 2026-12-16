extends "r32_integrated_candidate_smoke.gd"
## RC2 frozen diagnostic: actual Lab source + input physics. No gameplay or save changes.
const Ref := preload("res://combat/pressure/authored_reference.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Pricing := preload("res://combat/pressure/quarter_pricing.gd")
const Density := preload("res://combat/pressure/bullet_campaign_library.gd")
const NormalEntries := [3,6,8,8,9,9]
const NormalFinishes := [8,8,9,9,10,10]
const RankLabels := ["low","expected","high","rare"]

func mark_count(row:Dictionary,key:String)->void:
	row[key]=int(row.get(key,0))+1

func static_source(scene:Sortie)->Dictionary:
	var base:=scene.private_rc2_manifest()
	var dense:=scene.full_bullet_manifest()
	var source:=base if dense.is_empty() else dense
	check(not base.is_empty() and Dynamic.verify(base) and (dense.is_empty() or Density.verify(dense)), "Validated actual manifest")
	var catalog:=Catalog.new(scene.encounter)
	check(catalog.errors.is_empty(),"Actual source catalog")
	var wave_rows:Array=[]
	for i in scene.encounter.waves.size():
		var wave:=scene.encounter.waves[i]
		var actors:Array=[]
		var groups:Array=[]
		var roles:={}
		for spawn in wave.spawns:
			var enemy:EnemyDefinition=catalog.enemies[spawn.enemy_id]
			var route:FlightRoute=catalog.routes[spawn.route_id]
			var role:String=EnemyDefinition.Behavior.keys()[enemy.behavior]
			mark_count(roles,role)
			actors.append({"id":spawn.id,"enemy":spawn.enemy_id,"role":role,"at":spawn.at_seconds,"health":enemy.health,"travel":route.travel_seconds,"exits":route.exits_on_completion,"control":spawn.controlled_attack_id,"protects":spawn.protected_spawn_ids,"reinforces":spawn.reinforcement_ids,"jammer":spawn.jammer_source_id})
		for group in wave.groups:
			groups.append({"coordinator":group.coordinator,"escorts":group.escorts,"first_cue":group.first_cue,"lead":group.lead,"rest":group.rest})
		var receipt:Dictionary=source.receipts[i]
		var price:Dictionary={}
		if wave.terminal_encounter==null:
			var facts:=Ref.wave_facts(wave,catalog)
			var original:bool=base.wave_map.has(i) and (dense.is_empty() or not dense.evidence.has(wave.id))
			price=Pricing.price(facts.rows,facts.links) if original else Dynamic.new_price(wave,catalog)
			check(price.ok and price.total==receipt.debit_q,"Actual source price parity "+String(wave.id))
		wave_rows.append({"id":wave.id,"kind":receipt.kind,"q":receipt.debit_q,"start_q":receipt.start_q,"end_q":receipt.end_q,"price":price,"actors":actors,"roles":roles,"groups":groups})
	return {"q":source.total_q,"gates":source.gates,"waves":wave_rows,"density_overlap_ticks":dense.get("overlap_ticks",0),"signature":source.source_signature}

func record_play(scene:Sortie,mouse:bool,rank:int)->Dictionary:
	var occupancy:={}
	var events:Array=[]
	var sources:={}
	var waves:=scene._waves
	var sample:=func(s:Sortie,_tick:int):
		var wave_id:String=String(s.encounter.waves[waves.wave_index].id)
		if not occupancy.has(wave_id):occupancy[wave_id]={"ticks":0,"occupied":0,"quiet":0,"max_quiet":0,"peak_channels":0,"peak_bolts":0}
		var row:Dictionary=occupancy[wave_id]
		var count:=int(not s._bolts.is_empty())+int(waves.warning_curve!=null)+int(waves.current_rail()!=null)+int(not waves.mines.is_empty())+int(s._terminal!=null)
		for actor in waves.live_enemies:
			if actor.position.y>=0 and actor.position.y<=s._ship.position.y and actor.visibility>=1.0:count+=1
		row.ticks+=1
		row.occupied+=int(count>0)
		row.quiet=0 if count>0 else row.quiet+1
		row.max_quiet=maxi(row.max_quiet,row.quiet)
		row.peak_channels=maxi(row.peak_channels,count)
		row.peak_bolts=maxi(row.peak_bolts,s._bolts.size())
	var killed:=func(w:int,id:StringName,_pos:Vector2):events.append({"type":"kill","wave":w,"source":id,"t":snappedf(scene.run.elapsed_time,.001)})
	var priority:=func(w:StringName,id:StringName,before:bool):events.append({"type":"priority","wave":w,"source":id,"before_attack":before,"t":snappedf(scene.run.elapsed_time,.001)})
	var linked:=func(id:StringName,_at:Vector2,time:float):events.append({"type":"linked_attack","wave":waves.wave_index,"source":id,"t":snappedf(time,.001)})
	var objective:=func(w:StringName,id:StringName,event:StringName,_serial:int,_opening:int,attack:StringName):events.append({"type":event,"wave":w,"source":id,"attack":attack,"t":snappedf(scene.run.elapsed_time,.001)})
	var bolt:=func(projectile):
		var source=projectile.threat_source
		check(source!=null and source.is_valid(),"Actual named bolt source")
		if source!=null:
			var key:="%s:%s"%[waves.wave_index,source.authored_id]
			if not sources.has(key):events.append({"type":"first_bolt","wave":waves.wave_index,"source":source.authored_id,"t":snappedf(scene.run.elapsed_time,.001)})
			mark_count(sources,key)
	waves.authored_enemy_defeated.connect(killed)
	waves.priority_defeated.connect(priority)
	waves.linked_fired.connect(linked)
	waves.objective_fact.connect(objective)
	scene.hostile_bolt_committed.connect(bolt)
	var row:=play_row(scene,mouse,rank,"careful",26000,false,false,false,true,&"",sample)
	waves.authored_enemy_defeated.disconnect(killed)
	waves.priority_defeated.disconnect(priority)
	waves.linked_fired.disconnect(linked)
	waves.objective_fact.disconnect(objective)
	scene.hostile_bolt_committed.disconnect(bolt)
	row["per_wave"]=occupancy
	row["events"]=events
	row["bolt_sources"]=sources
	var recovery_events:Array=[]
	for fact in scene._manifest_recovery.trace:
		if fact.has("removed"):
			recovery_events.append({"id":fact.id,"removed":fact.removed})
		elif fact.get("outcome")==Drop.Outcome.OFFERED:
			recovery_events.append({"id":fact.id,"source_actor":fact.get("source_actor",""),"source_wave":fact.source_wave,"offer_wave":fact.offer_wave,"proof":fact.proof})
	row["recovery_events"]=recovery_events
	row["capsule_events"]=scene._range.capsule_trace
	return row

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	if lab==null:check(false,"Private source scope");quit(1);return
	var before:Dictionary=lab.profile.duplicate(true)
	var selected_mode:=OS.get_environment("S01_MODE")
	var quick:=OS.get_environment("S01_QUICK")=="1"
	var rows:=0
	var sources:=0
	for m in Lab.DISPLAY_MODES.size():
		var mode:String=Lab.DISPLAY_MODES[m]
		if not selected_mode.is_empty() and mode!=selected_mode:continue
		var expert:=mode in ["Expert","Expert Bullet Hell"]
		for i in Session.CHAIN.size():
			if quick and i>0:continue
			var route:String=Session.CHAIN[i]
			var entry:int=ER.ENTRIES[i] if expert else NormalEntries[i]
			var finish:int=ER.EXPECTED[i] if expert else NormalFinishes[i]
			var ranks:=[maxi(1,entry-2),entry,15 if expert else 10,30 if expert else 20]
			var seed:=Seed.derive("%032x"%(19001+m*100+i),Seed.EXPERT if expert else Seed.NORMAL)
			var expected_q:=-1
			var expected_signature:=""
			for r in ranks.size():
				if quick and r!=1:continue
				for mouse in [false,true]:
					if quick and mouse:continue
					var scene:=Lab.mount_current(lab,mode,route,ranks[r],Fit.current_draft(lab)) as Sortie
					if scene==null:check(false,"Actual Lab mount");quit(1);return
					if expert:scene._expert_foundation._diagnostic_seed=seed
					else:scene._normal_campaign._diagnostic_seed=seed
					root.add_child(scene);await quiet(scene)
					check(scene.run.primary_tier==ranks[r] and scene.run.primary_tier_cap==(30 if expert else 20) and scene.is_private_lab(),"Actual rank and mode")
					var source:=static_source(scene)
					if expected_q<0:
						expected_q=source.q;expected_signature=source.signature;sources+=1
						print("S01 source ",JSON.stringify({"mode":mode,"route":route,"seed":seed.root,"source":source}))
					else:check(source.q==expected_q and source.signature==expected_signature,"Same root source identity independent of rank and input")
					var row:=record_play(scene,mouse,ranks[r])
					check(row.source_q==expected_q and not scene._victory_saved and lab.profile==before and live.profile==untouched,"Real ledger and nonbanking authority")
					row["mode"]=mode;row["rank_class"]=RankLabels[r];row["configured_entry"]=entry;row["expected_finish"]=finish
					print("S01 row ",JSON.stringify(row));rows+=1
					await close_scene(scene)
	check(rows>0 and sources>0,"Actual samples collected")
	lab.free()
	print("S01 actual rows=%d sources=%d failures=%d"%[rows,sources,failures])
	quit(int(failures>0))
