extends "x02_expert_pulse_smoke.gd"

const ExpertSpreader := preload("res://shared/expert_spreader_profile.gd")

func fan_sample(tier:int,release_at:=-1,release_ticks:=11,total:=300)->Dictionary:
	var gun:=Cannon.new()
	gun.deep_profile_enabled=true
	gun.expert_spreader_enabled=tier>10
	gun.module_id=ExpertSpreader.MODULE
	var seen:={}
	var emitted:Array[Dictionary]=[]
	var peak:=0
	var last_count:=0
	for tick in total:
		if release_at>=0 and tick>=release_at and tick<release_at+release_ticks:Input.action_release(&"primary_fire")
		else:Input.action_press(&"primary_fire")
		gun.advance(STEP,MUZZLE,BOUNDS,Callable(),tier)
		peak=maxi(peak,gun.pulses.size())
		for shot in gun.pulses:
			if not seen.has(shot):
				seen[shot]=true
				var origin:Vector2=shot.position-shot.direction*shot.profile_speed*STEP
				var heading:=rad_to_deg(Vector2.UP.angle_to(shot.direction))
				emitted.append({"shot":shot,"tick":tick,"volley":gun._profile_index,"origin":origin,"heading":snappedf(heading,0.001),"split":shot.split_remaining+shot.profile_speed*STEP if shot.split_remaining>=0 else -1.0,"range":shot.profile_range+shot.profile_speed*STEP,"speed":shot.profile_speed,"tier":shot.launch_tier,"payload":shot.profile_payload})
		last_count=gun._profile_index
	Input.action_release(&"primary_fire")
	return {"rows":emitted,"peak":peak,"launches":emitted.size(),"volleys":last_count}

func fan_shot(sample:Dictionary,index:int,x:float,heading:float)->Dictionary:
	for row in sample.rows:
		if row.volley==index and is_equal_approx(row.origin.x,x) and is_equal_approx(row.heading,heading):return row
	return {}

## Actual emitted immutable launch attributes are replayed against a
## source-sized, live Needle crossing a matched authored path. The path
## is controlled micro geometry, not an ordinary encounter replacement.
func fan_contact(row:Dictionary,point:Vector2,velocity:=Vector2.ZERO,end_tick:=150)->Dictionary:
	if row.is_empty():return {}
	var source:=CombatEncounter.new()
	source.id=&"x03_fan_contact"
	var wave:=WaveDefinition.new()
	wave.id=&"contact"
	wave.clear_id=&"clear"
	var clear:=WaveClear.new();clear.id=&"clear"
	source.clear_conditions=[clear]
	for definition in Library.Source.enemies:
		if definition.id==&"needle":source.enemies.append(definition)
	for i in 2:
		var route:=FlightRoute.new()
		route.id=&"target_path" if i==0 else &"control_path"
		route.points=PackedVector2Array([point,point+velocity*3] if i==0 else [Vector2(70,450),Vector2(70,450)])
		route.travel_seconds=3.0
		source.routes.append(route)
		var actor:=SpawnEvent.new()
		actor.id=&"target" if i==0 else &"control"
		actor.enemy_id=&"needle"
		actor.route_id=route.id
		actor.attack_at_seconds=4.0
		actor.dive_seconds=2.0
		wave.spawns.append(actor)
	source.waves=[wave]
	var director:=Director.new(source,Field.CLASSIC)
	check(director.validation_errors.is_empty(),"Matched real source geometry validates: "+str(director.validation_errors))
	if not director.validation_errors.is_empty():return {}
	director.reset()
	director.advance(0.0)
	var state:=Run.new()
	state.configure_rules(Run.Rules.CORE_V1,Run.TerminalTie.FATAL_CONTACT,3)
	state.reset(8)
	var range_node:=PickupRange.new(state,director)
	var original:Stream.Shot=row.shot
	var shot:=Stream.Shot.new(row.origin,original.direction)
	shot.profile_speed=row.speed
	shot.profile_range=row.range
	shot.profile_payload=original.profile_payload
	shot.profile_pierces=original.profile_pierces
	shot.split_remaining=row.split
	shot.split_angle=original.split_angle
	shot.launch_tier=row.tier
	var shots:Array[Stream.Shot]=[shot]
	var hits:=[]
	var tick_ref:=[0]
	var hit_child:=[false]
	var on_hit:=func(id:StringName):hits.append([String(id),tick_ref[0],hit_child[0]])
	range_node.primary_enemy_damage.connect(on_hit)
	var callback:=func(current:Stream.Shot,from:Vector2,to:Vector2):
		hit_child[0]=current!=shot
		return range_node.hit_profiled(current,from,to)
	for tick in range(row.tick,end_tick):
		tick_ref[0]=tick
		director.advance(float(tick)*STEP)
		Stream.advance_profiled(shots,STEP,BOUNDS,callback)
		if shots.is_empty():break
	range_node.primary_enemy_damage.disconnect(on_hit)
	return {"tier":row.tier,"tick":row.tick,"heading":row.heading,"split":snappedf(row.split,0.001),"hits":hits,"target":[point.x,point.y],"velocity":[velocity.x,velocity.y]}

## Use all actual first-volley parents simultaneously against the same
## three distributed original Needle actors, not isolated single rays.
func formation_contact(sample:Dictionary)->Dictionary:
	var source:=CombatEncounter.new()
	source.id=&"x03_formation_contact"
	var wave:=WaveDefinition.new();wave.id=&"contact";wave.clear_id=&"clear"
	var clear:=WaveClear.new();clear.id=&"clear";source.clear_conditions=[clear]
	for definition in Library.Source.enemies:
		if definition.id==&"needle":source.enemies.append(definition)
	for i in 3:
		var route:=FlightRoute.new();route.id=StringName("path_%d"%i)
		route.points=PackedVector2Array([Vector2([121.0,360.0,599.0][i],491)])
		source.routes.append(route)
		var actor:=SpawnEvent.new();actor.id=StringName(["left","center","right"][i])
		actor.enemy_id=&"needle";actor.route_id=route.id;actor.attack_at_seconds=4.0;actor.dive_seconds=2.0
		wave.spawns.append(actor)
	source.waves=[wave]
	var director:=Director.new(source,Field.CLASSIC)
	check(director.validation_errors.is_empty(),"Actual distributed formation source validates")
	if not director.validation_errors.is_empty():return {}
	director.reset();director.advance(0.0)
	var state:=Run.new();state.configure_rules(Run.Rules.CORE_V1,Run.TerminalTie.FATAL_CONTACT,3);state.reset(8)
	var range_node:=PickupRange.new(state,director)
	var shots:Array[Stream.Shot]=[]
	for row in sample.rows:
		if row.tick!=0:continue
		var original:Stream.Shot=row.shot
		var shot:=Stream.Shot.new(row.origin,original.direction)
		shot.profile_speed=row.speed;shot.profile_range=row.range;shot.profile_payload=original.profile_payload
		shot.profile_pierces=original.profile_pierces;shot.split_remaining=row.split;shot.split_angle=original.split_angle;shot.launch_tier=row.tier
		shots.append(shot)
	var hits:Dictionary={}
	var tick_ref:=[0]
	var on_hit:=func(id:StringName):
		if not hits.has(String(id)):hits[String(id)]=[]
		hits[String(id)].append(tick_ref[0])
	range_node.primary_enemy_damage.connect(on_hit)
	for tick in 150:
		tick_ref[0]=tick;director.advance(float(tick)*STEP)
		Stream.advance_profiled(shots,STEP,BOUNDS,range_node.hit_profiled)
		if shots.is_empty():break
	range_node.primary_enemy_damage.disconnect(on_hit)
	return hits

func verify_fan_micro()->void:
	var samples:={}
	for tier in range(10,16):
		var sample:=fan_sample(tier)
		samples[tier]=sample
		check(sample.launches>0 and sample.rows.all(func(r):return r.tier==tier and r.payload==1),"Actual fan snapshots")
		micro_rows.append({"tier":tier,"launches":sample.launches,"peak":sample.peak,"volleys":sample.volleys})
		if tier>10:check(sample.launches==samples[10].launches and sample.peak<=ceili(samples[10].peak*1.1) and sample.volleys==samples[10].volleys,"Bounded same fan cadence/count and live engineering budget")
	# Hit the same lane point with real tier 8 and 9 held shots.
	var near_lane:=Vector2(394,460)
	var narrow8:=fan_contact(fan_shot(fan_sample(8),6,370,7),near_lane)
	var narrow9:=fan_contact(fan_shot(fan_sample(9),6,370,4),near_lane)
	check(not narrow8.is_empty() and not narrow9.is_empty() and narrow8.hits.is_empty() and narrow9.hits.size()==1,"Tier 9 held sixth fan reaches a narrow lane the old inner ray misses")
	var formation10:=formation_contact(samples[10])
	var formation11:=formation_contact(samples[11])
	check(formation10.has("center") and formation11.has("center") and formation10.center==formation11.center and not formation10.has("left") and not formation10.has("right") and formation11.has("left") and formation11.has("right"),"Actual simultaneous distributed formation rewards both flanks without adding center hits")
	var near10:=fan_contact(fan_shot(samples[10],1,380,30),Vector2(599,491))
	var near11:=fan_contact(fan_shot(samples[11],1,380,30),Vector2(599,491))
	check(near10.hits.is_empty() and near11.hits.size()==1 and near11.hits[0][2],"T11 real near fork child catches edge missed by T10")
	var dense11:=fan_contact(fan_shot(samples[11],2,365,11),Vector2(458,463))
	var dense12:=fan_contact(fan_shot(samples[12],2,365,14),Vector2(458,463))
	check(dense11.hits.is_empty() and dense12.hits.size()==1,"T12 real broader dense ray catches new flank")
	var late12:=fan_contact(fan_shot(samples[12],3,380,30),Vector2(564,467))
	var late13:=fan_contact(fan_shot(samples[13],3,380,30),Vector2(564,467))
	check(late12.hits.is_empty() and late13.hits.size()==1 and late13.hits[0][2],"T13 real farther fork child catches opposite edge")
	var delay13:=fan_contact(fan_shot(samples[13],2,365,14),Vector2(295,460),Vector2(145,0))
	var delay14:=fan_contact(fan_shot(samples[14],2,365,14),Vector2(295,460),Vector2(145,0))
	check(delay14.tick>delay13.tick and delay13.hits.is_empty() and delay14.hits.size()==1,"T14 actual later dense ray catches a moving crossing missed by T13")
	# A physical release after first wide emission resumes on dense,
	# and the next actual wide consumes the single carried marker.
	var ret14:=fan_sample(14,1,11,100)
	var ret15:=fan_sample(15,1,11,100)
	var far14:=fan_contact(fan_shot(ret14,3,380,30),Vector2(620,490))
	var far15:=fan_contact(fan_shot(ret15,3,380,33),Vector2(620,490))
	check(not far14.is_empty() and not far15.is_empty() and far14.hits.is_empty() and far15.hits.size()==1,"T15 physical re-entry widens actual next wide contact")
	check(not fan_shot(ret15,5,380,30).is_empty() and fan_shot(ret15,5,380,33).is_empty(),"T15 re-entry marker consumed only once")
	var short:=fan_sample(15,1,10,100)
	check(fan_shot(short,3,380,33).is_empty(),"Short release cannot arm wide re-entry")
	var direct:=fan_sample(15,16,11,100)
	check(not fan_shot(direct,3,380,33).is_empty() and not fan_shot(direct,3,370,4).is_empty(),"Direct wide physical re-entry retains exact tighter inner return")
	var denied:=Cannon.new()
	denied.deep_profile_enabled=true
	denied.module_id=ExpertSpreader.MODULE
	Input.action_press(&"primary_fire")
	denied.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(denied.pulses.is_empty(),"Unarmed Spreader upper rank denied")
	denied.expert_spreader_enabled=true
	denied.module_id="pulse_cannon"
	denied.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(denied.pulses.is_empty(),"Wrong armed primary denied")
	Input.action_release(&"primary_fire")
	# A second physical release before the carried wide emission cancels
	# the previous marker; a rapid tap cannot make another signature.
	var interrupted:=Cannon.new()
	interrupted.deep_profile_enabled=true
	interrupted.expert_spreader_enabled=true
	interrupted.module_id=ExpertSpreader.MODULE
	Input.action_press(&"primary_fire")
	interrupted.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	Input.action_release(&"primary_fire")
	for i in 11:interrupted.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	Input.action_press(&"primary_fire")
	for i in 4:interrupted.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(interrupted._profile_index==2 and interrupted._wide_reentry_pending,"Actual returning even fan reserves the next wide")
	Input.action_release(&"primary_fire")
	interrupted.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(not interrupted._wide_reentry_pending and interrupted._profile_pending.is_empty(),"Actual physical release cancels pending wide and dense tail")
	Input.action_press(&"primary_fire")
	for i in 20:interrupted.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(interrupted._wide_reentry_last==-4,"Interrupted short restart cannot consume a stored wide signature")
	interrupted.require_fresh_fire()
	interrupted.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(not interrupted._wide_reentry_pending and not interrupted._profile_has_fired,"Fresh focus requires a new actual initiated stream")
	Input.action_release(&"primary_fire")
	# Preserve an actual split parent across downgrade. Its two live
	# children retain original tier/payload/range and no recursive split.
	var gun:=Cannon.new()
	gun.deep_profile_enabled=true
	gun.expert_spreader_enabled=true
	gun.module_id=ExpertSpreader.MODULE
	Input.action_press(&"primary_fire")
	gun.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	var parent:Stream.Shot
	for candidate in gun.pulses:
		if candidate.split_remaining>=0 and candidate.direction.x>0:parent=candidate;break
	var before:=parent.direction
	var expected_fork:=parent.position+parent.direction*parent.split_remaining
	var original_range:=parent.profile_range-parent.split_remaining
	var children:Array[Stream.Shot]=[]
	Input.action_release(&"primary_fire")
	for i in 30:
		gun.advance(STEP,MUZZLE,BOUNDS,Callable(),14)
		if parent not in gun.pulses:
			for child in gun.pulses:
				if child.launch_tier==15 and child.position.distance_to(expected_fork)<8.0 and child.split_remaining<0 and is_equal_approx(absf(rad_to_deg(before.angle_to(child.direction))),6.0):children.append(child)
			break
	check(children.size()==2 and children.all(func(child):return child.profile_payload==1 and child.profile_pierces==0 and child.profile_range<=original_range and child.profile_range>=original_range-8.0),"Actual downgrade leaves original fork point, one split, child tier/payload/range")
	# Toggle-off while still physically pressed is not a qualifying
	# release. Use the same input arbitration as the public controls.
	gun.reset();gun.set_fire_mode("Toggle")
	var press:=InputEventAction.new();press.action=&"primary_fire";press.pressed=true
	var release:=InputEventAction.new();release.action=&"primary_fire";release.pressed=false
	Input.action_press(&"primary_fire");gun.observe_primary_input(press);gun.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	Input.action_release(&"primary_fire");gun.observe_primary_input(release)
	Input.action_press(&"primary_fire");gun.observe_primary_input(press)
	for i in 15:gun.advance(STEP,MUZZLE,BOUNDS,Callable(),15)
	check(gun._profile_idle==0.0 and not gun._wide_reentry_pending,"Held Toggle-off doesn't qualify wide physical release")
	Input.action_release(&"primary_fire");gun.observe_primary_input(release)
	gun.reset();gun.set_fire_mode("Hold")
	print("X03 micro ",JSON.stringify({"stream":micro_rows,"formation10":formation10,"formation11":formation11,"near10":near10,"near11":near11,"dense11":dense11,"dense12":dense12,"late12":late12,"late13":late13,"delay13":delay13,"delay14":delay14,"far14":far14,"far15":far15}))

func mount_spreader(store:Node,auth:Session,fit:Dictionary,root_id:String)->Sortie:
	var session:=Expert.from_completed_normal(store,auth,fit,"plasma_spreader",root_id) as Expert
	if session==null:
		check(false,"Actual same-origin technical Spreader-only arm admitted")
		return null
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.ROUTE
	scene.encounter=Library.Source
	check(scene.configure_expert_foundation_control(store,session,fit),"Actual armed Spreader control bound")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene)
	await quiet(scene)
	check(scene._cannon.expert_spreader_enabled and not scene._cannon.expert_pulse_enabled and scene.run.primary_tier_cap==15 and scene.run.primary_tier==10 and scene.expert_foundation_attempt().seed.root==root_id and scene.expert_foundation_attempt().origin.qualification==Expert.SPREADER_DIAGNOSTIC,"Actual cap15 paired live control and distinct unbanked scope")
	return scene

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	verify_fan_micro()
	if "--micro-only" in OS.get_cmdline_user_args():quit(int(failures>0));return
	var store:=fresh("user://c16-probe/x03-auth.save")
	var auth:=await normal_chain(store)
	if auth==null:quit(1);return
	var original:Dictionary=store.profile.duplicate(true)
	var draft:=Fit.current_draft(store)
	draft.gear.utility="engine_accelerator"
	draft.secondary_path="A"
	draft.utility_path="A"
	var pulse:=Fit.inspect(store,Fit.ROUTE,draft,true)
	check(pulse.ok and Expert.from_completed_normal(store,auth,pulse.fit,"plasma_spreader")==null,"Spreader scope cannot arm Pulse")
	draft.gear.primary="plasma_spreader"
	var selected:=Fit.inspect(store,Fit.ROUTE,draft,true)
	check(selected.ok and Expert.from_completed_normal(store,auth,selected.fit,true)==null,"Pulse named scope cannot arm Spreader")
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
			var scene:=await mount_spreader(store,auth,selected.fit,roots[int(mouse)])
			if scene==null:quit(1);return
			scene.run.primary_tier=tier
			scene.run.loadout_changed.emit()
			if tier>10:
				check(ExpertSpreader.LABELS[tier] in scene._loadout_label.text and ("Tier %d / 15"%tier) in scene._loadout_label.text and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(scene._loadout_label.get_global_rect()),"Actual 175% reduced-effects Expert rank and feature cue is visible")
			var row:=guide(scene,mouse,tier,false,false,false,true)
			row["unbanked"]=scene.expert_diagnostic_completed()
			row["tier_cap"]=scene.run.primary_tier_cap
			flight_rows.append(row)
			check(row.complete and row.unbanked and not row.banked and store.profile==original and not store.profile.has(Expert.KEY) and not scene.get_node("%SaveRetry").visible and not scene.get_node("%NextSector").visible,"Real armed control victory is never a bank, stage or public access")
			check(scene._core_record_probe_snapshot.is_empty() and store.bank_expert_foundation(scene._core_record_probe_snapshot,scene._expert_foundation)==ERR_INVALID_DATA,"Explicit unbanked arm cannot write Expert control receipt")
			if tier==10:check(row.peak_tier>10,"Actual eligible physical C04 adaptive offer can raise T10 under cap15")
			scene.queue_free()
			await process_frame
	var scene:=await mount_spreader(store,auth,selected.fit,roots[0])
	scene.run.primary_tier=15
	Input.action_press(scene.control_action(&"primary_fire"))
	scene._physics_process(STEP)
	var shot:Stream.Shot
	for candidate in scene._cannon.pulses:
		if candidate.split_remaining>=0:shot=candidate;break
	check(shot!=null,"Actual armed outer parent")
	var split:float=shot.split_remaining
	var direction:Vector2=shot.direction
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(STEP)
	check(scene.run.primary_tier==14 and shot.launch_tier==15 and shot.direction==direction and shot.split_remaining<split,"Actual accepted rank loss retains old physical fork snapshot")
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
	print("X03 actual flights ",JSON.stringify(flight_rows))
	print("X03 Expert Spreader ranks=5 controls=12 failures=",failures)
	quit(int(failures>0))
