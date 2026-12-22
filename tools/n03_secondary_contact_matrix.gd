extends "e17r_selected_fit_smoke.gd"
## Controlled ordinary target geometry, paid actual selection/launch/contact.
## Rank setup replays the admitted ledger facts. No campaign-skill claim.
const SECONDARIES:=["missile_burst","sweep_disc","warden_missile_rack","relay_pod","rail_capacitor","signal_dart","anchor_shot"]
const FIXTURES:=["center","side_pair","crossing","vertical_cross"]
var rows:=0

func target(scene:Sortie,at:Vector2,serial:int)->Director.LiveEnemy:
	var definition:=EnemyDefinition.new()
	definition.health=1000
	definition.radius=18.0
	var spawn:=SpawnEvent.new()
	spawn.id=StringName("rc6-contact-%d"%serial)
	var route:=FlightRoute.new()
	route.points=PackedVector2Array([at])
	var actor:=Director.LiveEnemy.new(serial,spawn,definition,route,false,0.0)
	actor.visibility=1.0
	scene._waves.live_enemies.append(actor)
	return actor

func rank_setup(scene:Sortie,rank:int)->void:
	for i in rank-1:
		var rule:Dictionary=scene._ledger._rules[i]
		check(scene._ledger.observe(rule.wave,rule.kind,rule.source),"Admitted distinct rank proof")
		check(scene._ledger.settle(true).size()==1,"Settled fixture rank proof")
	check(scene._ledger.rank()==rank,"Actual selected fixture rank")

func sample_case(store:Node,module:String,path:String,rank:int,fixture:String)->Dictionary:
	var scene:=mount(store,draft(store,"pulse_cannon",module,"standard_shield",path,"Stock"))
	if scene==null:return {}
	rank_setup(scene,rank)
	scene._waves.live_enemies.clear()
	scene._bolts.clear()
	scene._range.clear_mark()
	var origin:=scene.to_local(scene._muzzle.global_position)
	var actors:Array[Director.LiveEnemy]=[]
	if fixture=="side_pair":
		actors.append(target(scene,origin+Vector2(-55,-310),901))
		actors.append(target(scene,origin+Vector2(55,-310),902))
	else:
		actors.append(target(scene,origin+Vector2(0,-650 if fixture=="vertical_cross" else -400),901))
	var charge:=scene.run.missile_charges
	var initial:=1000*actors.size()
	# No-use control: no pending/active secondary, no incidental damage.
	for i in 12:
		scene.run.advance(STEP)
		scene._advance_secondary_projectiles(STEP,scene.field_rect)
		scene._advance_discs(STEP)
		scene._advance_anchors(STEP,[])
	check(actors.all(func(e):return e.health==1000) and scene.run.missile_charges==charge,"No-use geometry control")
	secondary_input(scene,false)
	var first_damage:=-1.0
	var marked:=false
	var followup_bonus:=0
	for tick in 240:
		scene.run.advance(STEP)
		for a in actors:a.previous_position=a.position
		if fixture=="crossing":
			actors[0].position.x=origin.x+100.0*sin((tick-20)*STEP*TAU/2.0)
		if fixture=="vertical_cross":actors[0].position.y=origin.y-650.0+120.0*tick*STEP
		scene._range.update_mark()
		if module=="warden_missile_rack" and not scene._uses_profiled_warden_rack():scene._steer_rack_missiles()
		if module=="relay_pod":scene._advance_pods(STEP)
		scene._advance_secondary_projectiles(STEP,scene.field_rect)
		scene._advance_discs(STEP)
		scene._advance_anchors(STEP,[])
		if module=="signal_dart" and not marked and scene._range.marked_target in actors:
			var a:Director.LiveEnemy=scene._range.marked_target
			var before:int=a.health
			# One controlled eligible primary contact, not simulated primary aim.
			scene._range.resolve_contact(a,-1,1,true,false)
			followup_bonus=before-a.health-1
			marked=true
		var hp:=0
		for a in actors:hp+=a.health
		if hp<initial and first_damage<0:first_damage=(tick+1)*STEP
	var final_hp:=0
	var per_target:Array[int]=[]
	for a in actors:final_hp+=a.health;per_target.append(1000-a.health)
	check(scene.run.missile_charges==charge-1 and scene.run.is_alive(),"Exactly one paid secondary charge")
	var metric:={"first_damage_seconds":first_damage,"damage":initial-final_hp-(1 if marked else 0),"per_target_damage_including_primary_followup":per_target,"dart_followup_bonus":followup_bonus,"direct_damage_includes_no_primary":not marked,"spent":charge-scene.run.missile_charges}
	await dispose(scene)
	return metric

func verify()->void:
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=fresh("user://c16-probe/rc6-secondary-matrix.save")
	var owned:Dictionary=store.profile.duplicate(true)
	owned.owned_modules.append_array(Fit.Modules.RECOVERIES)
	check(store.save_profile(owned)==OK and store.load_profile()==OK,"Isolated ownership")
	var stable:Dictionary=store.profile.duplicate(true)
	for module in SECONDARIES:
		for path in Fit.PATHS:
			for rank in [1,3,5]:
				for fixture in FIXTURES:
					var metric:=await sample_case(store,module,path,rank,fixture)
					check(not metric.is_empty(),"Complete selected fixture")
					print("N03 row ",JSON.stringify({"id":"contact/%s/%s/%d/%s"%[module,path,rank,fixture],"kind":"paid_target_contact","module":module,"path":path,"rank":rank,"fixture":fixture,"metric":metric}))
					rows+=1
	check(store.profile==stable and live.profile==untouched,"No persistence mutation")
	store.free()
	check(rows==252,"Complete paid contact matrix")
	print("N03 complete rows=%d failures=%d"%[rows,failures])
	quit(int(failures>0))
