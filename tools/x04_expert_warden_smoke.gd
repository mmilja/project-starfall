extends "x03_expert_spreader_smoke.gd"

const ExpertWarden := preload("res://shared/expert_warden_profile.gd")
const BastionScene := preload("res://combat/command_bastion.tscn")

func heavy_sample(tier:int, release_at:=-1,release_ticks:=12,total:=300,x:=360.0)->Dictionary:
	var gun:=Cannon.new()
	gun.deep_profile_enabled=true
	gun.warden_profile_enabled=true
	gun.expert_warden_enabled=tier>10
	gun.module_id=ExpertWarden.MODULE
	var seen:={}
	var emitted:Array[Dictionary]=[]
	var peak:=0
	var last_count:=0
	for tick in total:
		if release_at>=0 and tick>=release_at and tick<release_at+release_ticks:Input.action_release(&"primary_fire")
		else:Input.action_press(&"primary_fire")
		gun.advance(STEP,Transform2D(0.0,Vector2(x,800)),BOUNDS,Callable(),tier)
		peak=maxi(peak,gun.pulses.size())
		for shot in gun.pulses:
			if not seen.has(shot):
				seen[shot]=true
				var origin:Vector2=shot.position-shot.direction*shot.profile_speed*STEP
				emitted.append({"shot":shot,"tick":tick,"volley":gun._profile_index,"origin":origin,"heading":0.0,"split":-1.0,"range":shot.profile_range+shot.profile_speed*STEP,"speed":shot.profile_speed,"tier":shot.launch_tier,"payload":shot.profile_payload})
		last_count=gun._profile_index
	Input.action_release(&"primary_fire")
	return {"rows":emitted,"peak":peak,"launches":emitted.size(),"volleys":last_count}

## Actual Bastion natural clock, actual contact resolution, original
## part HP and geometry. No modified HP or invented exposure windows.
func boss_contact(row:Dictionary,age_ticks:int)->Dictionary:
	if row.is_empty():return {}
	var boss:=BastionScene.instantiate()
	var source:=CombatEncounter.new();source.id=&"x04_bastion_contact"
	var wave:=WaveDefinition.new();wave.id=&"contact";wave.clear_id=&"clear"
	var clear:=WaveClear.new();clear.id=&"clear";source.clear_conditions=[clear];source.waves=[wave]
	var director:=Director.new(source,Field.CLASSIC)
	director.reset()
	var state:=Run.new();state.configure_rules(Run.Rules.CORE_V1,Run.TerminalTie.FATAL_CONTACT,3);state.reset(8)
	var range_node:=PickupRange.new(state,director)
	var original:Stream.Shot=row.shot
	var shot:=Stream.Shot.new(row.origin,original.direction)
	shot.profile_speed=row.speed;shot.profile_range=row.range;shot.profile_payload=original.profile_payload;shot.profile_pierces=original.profile_pierces;shot.launch_tier=row.tier
	var shots:Array[Stream.Shot]=[shot]
	var hits:=[]
	var tick_ref:=[0]
	var on_hit:=func(part:int,_destroyed:bool):hits.append([part,tick_ref[0]])
	boss.actual_part_damage.connect(on_hit)
	for i in age_ticks:boss.advance_pattern(STEP)
	for tick in range(row.tick+150):
		tick_ref[0]=tick;boss.advance_pattern(STEP)
		if tick<row.tick:continue
		Stream.advance_profiled(shots,STEP,BOUNDS,range_node.hit_profiled.bind(boss))
		if shots.is_empty():break
	var result:={"tier":row.tier,"launch":row.tick,"age_ticks":age_ticks,"x":row.origin.x,"hits":hits,"hp":boss.hp.duplicate(),"payload":row.payload}
	boss.actual_part_damage.disconnect(on_hit);boss.free()
	return result

func closing_comparison(early:Dictionary,late:Dictionary)->Dictionary:
	var open:=boss_contact(early,200)
	check(open.hits.size()==1 and open.hits[0][0]==0,"Actual open core accepts heavy contact")
	if open.hits.is_empty():return {}
	var age:=329-int(open.hits[0][1])
	var earlier:=boss_contact(early,age)
	var later:=boss_contact(late,age)
	check(earlier.hp==[21,3,3,3] and earlier.hits.size()==1 and later.hp==[24,3,3,3] and later.hits.is_empty(),"Actual earlier heavy contact converts last open tick, later one misses sealed core")
	return {"earlier":earlier,"later":later,"open_control":open}

func sustained_boss(module:String,tier:int)->Dictionary:
	var boss:=BastionScene.instantiate()
	var source:=CombatEncounter.new();source.id=&"x04_bastion_sustained"
	var wave:=WaveDefinition.new();wave.id=&"contact";wave.clear_id=&"clear"
	var clear:=WaveClear.new();clear.id=&"clear";source.clear_conditions=[clear];source.waves=[wave]
	var director:=Director.new(source,Field.CLASSIC);director.reset()
	var state:=Run.new();state.configure_rules(Run.Rules.CORE_V1,Run.TerminalTie.FATAL_CONTACT,3);state.reset(8)
	var range_node:=PickupRange.new(state,director)
	var gun:=Cannon.new();gun.module_id=module;gun.deep_profile_enabled=true
	gun.warden_profile_enabled=module==ExpertWarden.MODULE
	gun.expert_warden_enabled=module==ExpertWarden.MODULE and tier>10
	gun.expert_pulse_enabled=module=="pulse_cannon" and tier>10
	gun.expert_spreader_enabled=module=="plasma_spreader" and tier>10
	var first_open:=-1
	var completed:=-1
	var openings:=0
	var attacks:=[0]
	boss.bolt_launched.connect(func(_origin,_direction):attacks[0]+=1)
	boss.curve_launched.connect(func(_curve):attacks[0]+=1)
	Input.action_press(&"primary_fire")
	for tick in 2400:
		var old:bool=boss.exposed(0)
		boss.advance_pattern(STEP)
		if boss.exposed(0) and not old:
			openings+=1
			if first_open<0:first_open=tick
		gun.advance(STEP,MUZZLE,BOUNDS,Callable(),tier,range_node.hit_profiled.bind(boss))
		if boss.core_destroyed():completed=tick;break
	Input.action_release(&"primary_fire")
	var row:={"module":module,"tier":tier,"openings":openings,"first_open":first_open,"complete_tick":completed,"attacks":attacks[0],"hp":boss.hp.duplicate()}
	boss.free()
	return row

func verify_heavy_micro()->void:
	var samples:={}
	for tier in range(10,16):
		var sample:=heavy_sample(tier);samples[tier]=sample
		check(sample.launches>0 and sample.rows.all(func(r):return r.tier==tier and r.payload==3 and r.heading==0.0 and absf(r.origin.x-360.0)<=5.0 and r.shot.profile_pierces==0),"Actual bounded narrow heavy launch snapshots")
		micro_rows.append({"tier":tier,"launches":sample.launches,"peak":sample.peak,"volleys":sample.volleys})
		for index in range(1,sample.volleys):
			check(sample.rows.filter(func(r):return r.volley==index).size()==3,"Exactly three emitted heavy rays per completed volley")
		if tier>10:check(sample.volleys<=samples[10].volleys and sample.launches<=samples[10].launches+1 and sample.launches>=floori(samples[10].launches*0.9) and sample.peak<=samples[10].peak,"Actual no extra completed volleys/live engineering load; one final tail may cross the sample boundary")
	var compact:=closing_comparison(fan_shot(samples[11],4,357,0),fan_shot(samples[10],4,357,0))
	var ordinary:=closing_comparison(fan_shot(samples[12],3,365,0),fan_shot(samples[11],3,365,0))
	var ret12:=heavy_sample(12,1,12,100)
	var ret13:=heavy_sample(13,1,12,100)
	var reentry:=closing_comparison(fan_shot(ret13,2,355,0),fan_shot(ret12,2,355,0))
	var short:=heavy_sample(13,1,11,100)
	check(fan_shot(short,2,355,0).tick>fan_shot(short,2,357.5,0).tick,"Eleven ticks don't qualify .20s")
	check(fan_shot(ret13,2,355,0).tick==fan_shot(ret13,2,357.5,0).tick,"Twelve released ticks qualify synchronous re-entry")
	var edge13:=fan_contact(fan_shot(samples[13],4,361.25,0),Vector2(375.5,500))
	var edge14:=fan_contact(fan_shot(samples[14],4,363,0),Vector2(375.5,500))
	check(edge13.hits.is_empty() and edge14.hits.size()==1,"Actual compact symmetric shunt reaches alternate narrow edge")
	var compact14:=fan_shot(samples[14],4,360,0)
	check(not compact14.is_empty() and compact14.tick<fan_shot(samples[14],4,363,0).tick,"Actual center precedes paired narrow shunt")
	var sustained:=closing_comparison(fan_shot(samples[15],8,363,0),fan_shot(samples[14],8,363,0))
	var next14:int=fan_shot(samples[14],9,357.5,0).tick
	var next15:int=fan_shot(samples[15],9,357.5,0).tick
	check(next15>next14,"Actual T15 committed compact cost delays subsequent opening")
	var interrupted15:=heavy_sample(15,1,12,160)
	check(fan_shot(interrupted15,8,363,0).tick>fan_shot(interrupted15,8,360,0).tick,"Interrupted cycle cannot earn synchronous before eight uninterrupted")
	# Sealed core, actual flank choice, exact first-hit part damage.
	var sealed:=boss_contact(compact14,0)
	check(sealed.hits.is_empty() and sealed.hp==[24,3,3,3],"Closed core rejects actual heavy center shot")
	var flanks:=[]
	for tier in range(10,16):
		var centered:=fan_shot(samples[tier],1,362.5,0)
		var miss:=fan_contact(centered,Vector2(420,580))
		var steered:=heavy_sample(tier,-1,12,30,420)
		var hit:=fan_contact(fan_shot(steered,1,422.5,0),Vector2(420,580))
		var part:=boss_contact(fan_shot(heavy_sample(tier,-1,12,30,452),1,454.5,0),0)
		check(miss.hits.is_empty() and hit.hits.size()==1,"Actual fixed center misses flank; shifted muzzle can reach")
		check(part.hp==[24,3,0,3] and part.hits.size()==1 and part.hits[0][0]==2,"Actual designated destructible part accepts one heavy hit, no other part/core bleed")
		flanks.append({"tier":tier,"miss":miss.hits,"steered":hit.hits,"part":part})
	var comparisons:Array[Dictionary]=[]
	for tier in range(10,16):comparisons.append(sustained_boss(ExpertWarden.MODULE,tier))
	for module in ["pulse_cannon","plasma_spreader"]:comparisons.append(sustained_boss(module,10))
	check(comparisons.all(func(row):return row.complete_tick>=row.first_open and row.first_open>0 and row.attacks>0 and row.hp[0]==0),"Sustained actual Bastion comparisons retain exposure and real attack clock")
	check(comparisons.slice(0,7).all(func(row):return row.hp==[0,3,3,3]),"Narrow Warden/Pulse leave all three side parts intact")
	var spreader_comparison:=comparisons[7]
	check(spreader_comparison.hp==[0,0,0,0] and spreader_comparison.openings==3 and spreader_comparison.complete_tick>comparisons[0].complete_tick,"Spreader's periodic dense fan reaches the last side part, but remains slower than focused Warden on the core")
	check(comparisons.slice(0,6).all(func(row):return row.openings==1 and row.complete_tick>=comparisons[0].complete_tick),"No upper heavy tier accelerates actual already-trivial center opening")
	# The heavy beam is not a piercing ray. Actual two stacked Needles
	# receive only the first accepted three-damage contact.
	var first:=fan_shot(samples[15],1,362.5,0).duplicate()
	first["x"]=first.origin.x;first.range-=first.speed*STEP
	var stop:=contact_probe(first)
	check(stop.hit.size()==1 and stop.hit[0][0]=="near" and stop.remaining_pierce==0,"Actual first heavy contact stops before second source actor")
	var fresh:=Cannon.new();fresh.deep_profile_enabled=true;fresh.warden_profile_enabled=true;fresh.expert_warden_enabled=true;fresh.module_id=ExpertWarden.MODULE
	Input.action_press(&"primary_fire")
	for i in 55:fresh.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(fresh._warden_streak>0,"Real uninterrupted legal heavy launches count")
	fresh.require_fresh_fire();fresh.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(fresh._warden_streak==0 and not fresh._profile_has_fired and fresh._profile_pending.is_empty(),"Fresh input cancels heavy commitment and pending, no fake reentry")
	Input.action_release(&"primary_fire")
	fresh.reset();fresh.set_fire_mode("Hold")
	Input.action_press(&"primary_fire")
	for i in 55:fresh.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	var earned:=fresh._warden_streak
	check(earned>0,"Heavy streak established before tap test")
	Input.action_release(&"primary_fire")
	for i in 3:fresh.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(fresh._warden_streak==earned,"Three-tick tap release cannot dodge Warden commitment")
	for i in 12:fresh.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(fresh._warden_streak==0,"Real released re-entry pause may reset commitment")
	fresh.reset();fresh.set_fire_mode("Toggle")
	var press:=InputEventAction.new();press.action=&"primary_fire";press.pressed=true
	var release:=InputEventAction.new();release.action=&"primary_fire";release.pressed=false
	Input.action_press(&"primary_fire");fresh.observe_primary_input(press);fresh.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	var toggle_earned:=fresh._warden_streak
	check(toggle_earned>0,"Real Toggle launch earns heavy commitment")
	Input.action_release(&"primary_fire");fresh.observe_primary_input(release)
	Input.action_press(&"primary_fire");fresh.observe_primary_input(press)
	for i in 15:fresh.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(fresh._profile_idle==0.0 and fresh._warden_streak==toggle_earned,"Held Toggle-off cannot erase earned commitment or qualify as physical release")
	Input.action_release(&"primary_fire");fresh.observe_primary_input(release)
	fresh.reset();fresh.set_fire_mode("Hold")
	var denied:=Cannon.new();denied.deep_profile_enabled=true;denied.warden_profile_enabled=true;denied.module_id=ExpertWarden.MODULE
	Input.action_press(&"primary_fire");denied.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(denied.pulses.is_empty(),"Unarmed Warden upper rank denied")
	denied.expert_warden_enabled=true;denied.module_id="pulse_cannon";denied.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(denied.pulses.is_empty(),"Wrong armed primary denied")
	Input.action_release(&"primary_fire")
	print("X04 micro ",JSON.stringify({"stream":micro_rows,"compact":compact,"ordinary":ordinary,"reentry":reentry,"edge13":edge13,"edge14":edge14,"sustained":sustained,"next14":next14,"next15":next15,"sealed":sealed,"flanks":flanks,"sustained_comparison":comparisons,"single_contact_stop":stop}))

func normal_warden_chain(store:Node)->Session:
	Route.open_normal_title(self,store)
	await scene_changed
	current_scene.options.get_node("StartNormalRouteQualification").pressed.emit()
	await scene_changed
	var auth:Session=current_scene._normal_campaign
	for i in Session.CHAIN.size():
		current_scene.options.get_node("LaunchLiveRoute").pressed.emit()
		await scene_changed
		var scene:=current_scene as Sortie
		await quiet(scene)
		var row:Dictionary
		match i:
			0:
				row=guide(scene,false,3,false,false,false,false,true)
				check(row.salvage=="warden_plasma_cannon" and "warden_plasma_cannon" in store.profile.owned_modules,"Actual preserved Iron Warden plasma is banked; no diagnostic grant")
			1:row=fly_colony(scene,true,6,false,false)
			2:row=fly_crimson(scene,true,8,false,false,false)
			3:row=fly_hive(scene,true,8,0,false,false,false)
			4:row=fly_horizon(scene,true,9,false,"interrupt","",false,false)
			5:row=fly_armada(scene,true,9,"signal","interrupt","natural",false,false)
		check(row.banked,"Actual Normal source "+Session.CHAIN[i])
		if not row.banked:return null
		if i<Session.CHAIN.size()-1:
			scene.get_node("%NextSector").pressed.emit()
			await scene_changed
	return auth


func mount_warden(store:Node,auth:Session,fit:Dictionary,root_id:String)->Sortie:
	var session:=Expert.from_completed_normal(store,auth,fit,"warden_plasma_cannon",root_id) as Expert
	if session==null:
		check(false,"Actual same-origin technical Warden-only arm admitted")
		return null
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.ROUTE
	scene.encounter=Library.Source
	check(scene.configure_expert_foundation_control(store,session,fit),"Actual armed Warden control bound")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene)
	await quiet(scene)
	check(scene._cannon.expert_warden_enabled and not scene._cannon.expert_pulse_enabled and scene.run.primary_tier_cap==15 and scene.run.primary_tier==10 and scene.expert_foundation_attempt().seed.root==root_id and scene.expert_foundation_attempt().origin.qualification==Expert.WARDEN_DIAGNOSTIC,"Actual cap15 paired live control and distinct unbanked scope")
	return scene

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	verify_heavy_micro()
	if "--micro-only" in OS.get_cmdline_user_args():quit(int(failures>0));return
	var store:=fresh("user://c16-probe/x04-auth.save")
	var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var original:Dictionary=store.profile.duplicate(true)
	var draft:=Fit.current_draft(store)
	draft.gear.utility="engine_accelerator"
	draft.secondary_path="A"
	draft.utility_path="A"
	var pulse:=Fit.inspect(store,Fit.ROUTE,draft,true)
	check(pulse.ok and Expert.from_completed_normal(store,auth,pulse.fit,"warden_plasma_cannon")==null,"Warden scope cannot arm Pulse")
	draft.gear.primary="warden_plasma_cannon"
	var selected:=Fit.inspect(store,Fit.ROUTE,draft,true)
	check(selected.ok and Expert.from_completed_normal(store,auth,selected.fit,true)==null,"Pulse named scope cannot arm Warden")
	check(Expert.from_completed_normal(store,auth,selected.fit,"crossline_cannon")==null and Expert.from_completed_normal(store,auth,selected.fit,false,"%032x"%0)==null,"Unsupported/ordinary scope cannot arm future rank or diagnostic seed")
	var normal_scene:=current_scene as Sortie
	normal_scene.set_physics_process(false)
	normal_scene._ship.set_physics_process(false)
	if normal_scene._core_bindings!=null:
		normal_scene._core_bindings.release()
		normal_scene._core_bindings=null
	live.profile.settings["UI scale"]=175
	live.profile.settings["High contrast"]=true
	live.profile.settings["Reduced flash"]=true
	root.get_node("Access").apply()
	var roots:=roots_for_control()
	check(roots.size()==2,"Two exact private T10 offer diagnostic roots")
	for tier in range(10,16):
		for mouse in [false,true]:
			var scene:=await mount_warden(store,auth,selected.fit,roots[int(mouse)])
			if scene==null:quit(1);return
			scene.run.primary_tier=tier
			scene.run.loadout_changed.emit()
			if tier>10:
				check(ExpertWarden.LABELS[tier] in scene._loadout_label.text and ("Tier %d / 15"%tier) in scene._loadout_label.text and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(scene._loadout_label.get_global_rect()),"Actual 175% reduced-effects Expert rank and feature cue is visible")
			var row:=guide(scene,mouse,tier,false,false,false,true)
			row["unbanked"]=scene.expert_diagnostic_completed()
			row["tier_cap"]=scene.run.primary_tier_cap
			flight_rows.append(row)
			check(row.complete and row.unbanked and not row.banked and store.profile==original and not store.profile.has(Expert.KEY) and not scene.get_node("%SaveRetry").visible and not scene.get_node("%NextSector").visible,"Real armed control victory is never a bank, stage or public access")
			check(scene._core_record_probe_snapshot.is_empty() and store.bank_expert_foundation(scene._core_record_probe_snapshot,scene._expert_foundation)==ERR_INVALID_DATA,"Explicit unbanked arm cannot write Expert control receipt")
			if tier==10:check(row.peak_tier>10,"Actual eligible physical C04 adaptive offer can raise T10 under cap15")
			scene.queue_free()
			await process_frame
	var scene:=await mount_warden(store,auth,selected.fit,roots[0])
	scene.run.primary_tier=15
	Input.action_press(scene.control_action(&"primary_fire"))
	scene._physics_process(STEP)
	var shot:Stream.Shot=scene._cannon.pulses.front()
	var speed:float=shot.profile_speed
	var direction:Vector2=shot.direction
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(STEP)
	check(scene.run.primary_tier==14 and shot.launch_tier==15 and shot.direction==direction and shot.profile_speed==speed and shot.profile_payload==3,"Actual accepted rank loss retains old heavy launch snapshot")
	scene._physics_process(STEP)
	check(scene._cannon._profile_pending.is_empty() and scene._cannon._warden_streak==0,"Next actual rank step discards unlaunched old heavy tail/streak")
	Input.action_release(scene.control_action(&"primary_fire"))
	var attempt:=scene.expert_foundation_attempt()
	scene.get_node("%RetryButton").pressed.emit()
	await quiet(scene)
	check(scene.run.primary_tier==10 and scene.run.passive_shields==0 and scene.expert_foundation_attempt().receipt!=attempt.receipt and scene.expert_foundation_attempt().seed.enemy!=attempt.seed.enemy and scene.expert_foundation_attempt().seed.loot!=attempt.seed.loot and scene.expert_foundation_attempt().origin==attempt.origin,"Actual armed new Retry clears prior tier/streams")
	live.profile.settings=untouched.settings.duplicate(true)
	root.get_node("Access").apply()
	check(store.profile==original and live.profile==untouched,"No technical diagnostic record, normal or public profile mutation")
	scene.queue_free()
	await process_frame
	normal_scene.queue_free()
	await process_frame
	store.free()
	print("X04 actual flights ",JSON.stringify(flight_rows))
	print("X04 Expert Warden ranks=5 controls=12 failures=",failures)
	quit(int(failures>0))
