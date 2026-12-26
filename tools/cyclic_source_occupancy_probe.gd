extends SceneTree
# Diagnostic only. Materialize actual L42 routes, classify all sources and
# expose the existing finite geometry envelopes plus exact repeated clocks.
# No source mutation, no increased budget, no claim of unbounded proof.
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const B:=preload("res://combat/pressure/bullet_campaign_library.gd")
const G:=preload("res://combat/strategy/strategy_grammar.gd")
const R:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const S:=preload("res://combat/core_attempt_seed.gd")
const E:=preload("res://rc/encounter_lab.gd")
const C:=preload("res://combat/encounters/encounter_catalog.gd")
const F:=preload("res://combat/strategy/cyclic_flight.gd")
const Field:=preload("res://combat/combat_field.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
func option(name:String,default_value:String)->String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(name+"="):return arg.trim_prefix(name+"=")
	return default_value
func actual(route:String,mode:String,number:int)->Dictionary:
	var seed:=E.attempt_seed(mode,number)
	var key:="%016x"%seed.enemy
	var expert:=mode in ["Expert","Expert Bullet Hell"]
	var dense:=mode in ["Bullet Hell","Expert Bullet Hell","Bullet Hell ×2"]
	var base:Dictionary=B.compile(route,key,expert,expert,false,false,20,2 if mode=="Bullet Hell ×2" else 1) if dense else D.compile(route,key,"r38_expert" if expert else D.NormalRecipes[route],false,false,20)
	if not base.ok:return base
	return G.compile(base,seed,R.rules(route,seed.director),true,R.return_rules(base,seed.director),R.demo_rules(route,seed.director),false)
func actor_row(w:WaveDefinition,a:SpawnEvent,catalog:C,volatile:Array,required:bool)->Dictionary:
	var hull:EnemyDefinition=catalog.enemies[a.enemy_id]
	var path:FlightRoute=catalog.routes[a.route_id]
	var policy:=F.completion(w,a,required)
	var local:=F.circuit_seconds(w,a,hull,path) if policy==F.Completion.REPEAT else 0.0
	var ambush:=0.0
	for event in w.ambushes:
		if event.spawn_id==a.id:ambush=event.reveal_start
	var delay:=ambush+(.6 if hull.behavior==EnemyDefinition.Behavior.MENDER else 0.0)
	var back:=F.certified_return_path(path) if a.id in volatile else F.return_path(path,hull.radius)
	var visible:=0
	var max_quiet:=0
	var quiet:=0
	for tick in range(0,maxi(1,ceili(local*60.0))):
		if Field.CLASSIC.has_point(path.position_at(tick/60.0)):
			visible+=1;quiet=0
		else:
			quiet+=1;max_quiet=maxi(max_quiet,quiet)
	var periodic:={}
	if local>0:
		periodic={"visible_ticks":visible,"period_ticks":ceili((local+delay)*60.0)+roundi(F.return_seconds(back)*60.0),"return_ticks":roundi(F.return_seconds(back)*60.0),
			"closed":back.size()>0 and back[0].is_equal_approx(path.points[-1]) and back[-1].is_equal_approx(path.points[0]),"quiet_approach":max_quiet}
	return {"id":a.id,"model":hull.model_key(),"policy":int(policy),"start":a.at_seconds,"cycle":local,"required":required,"returns":periodic}
func _initialize()->void:
	var route:=option("--route","")
	var mode:=option("--mode","Normal")
	var number:=int(option("--seed","240001"))
	var source:=actual(route,mode,number)
	if not source.ok:printerr("CYCLE CENSUS source rejected ",source);quit(1);return
	var catalog:=C.new(source.encounter)
	var models:={}
	var errors:=0
	var total:=0
	for w in source.encounter.waves:
		if w.terminal_encounter!=null:continue
		var rows:Array=[]
		var required:WaveClear=catalog.clears[w.clear_id]
		var volatile:Array=source.cells.get(w.id,[])
		var opts:={"tail_margin":RangeTool.PICKUP_RADIUS,"physical_reward":[],"paid_passive":[],"volatile_roles":volatile}
		if source.commanders.has(w.id):
			opts.paid_passive.append(source.commanders[w.id].owner)
		for a in w.spawns:
			var row:=actor_row(w,a,catalog,volatile,a.id in required.required_carriers)
			rows.append(row)
			models[row.model]=true;total+=1
			if not a.reward_id.is_empty():opts.physical_reward.append(a.id)
			if a.id in volatile:opts.paid_passive.append(a.id)
			if row.cycle>0 and (row.returns.visible_ticks==0 or not row.returns.closed):errors+=1;print("CYCLE CENSUS invalid source ",w.id," ",a.id)
		var proof:=D.legality(w,catalog,opts)
		# Some exact original demo branches were proved from a different
		# static safe end. Try the same validator on candidate ends only;
		# never remove a hazard or relax an existing gate.
		if option("--safe-alternates","0")=="1" and not proof.ok and w.rails.is_empty() and w.tethers.is_empty() and String(proof.get("reason","")).begins_with("Unreachable safe corridor"):
			for safe:float in [72.0,648.0,216.0,504.0,144.0,576.0]:
				var alternate:=opts.duplicate()
				alternate.safe_x=safe
				var trial:=D.legality(w,catalog,alternate)
				if trial.ok:
					proof=trial
					break
		var rails:Array=[]
		for rail in w.rails:
			var owner:=""
			for a in w.spawns:
				if rail.owned_by(a.controlled_attack_id):owner=String(a.id)
			rails.append(owner)
		var curves:Array=[]
		for event in w.curves:
			var owner:StringName=event.emitter
			for a in w.spawns:
				if event.owned_by(a.controlled_attack_id):owner=a.id
			curves.append(owner)
		var tethers:={}
		for t in w.tethers:tethers[t.id]=t.owner_id
		var hazards:Array=[]
		if proof.ok:
			for h in proof.geometry.hazards:
				hazards.append({"id":h.id,"channel":h.get("channel",h.id),"span":[h.span.x,h.span.y],"band":[h.band.x,h.band.y],"cue":h.cue,"kind":h.kind,"closure":h.closure,"independent":h.independent})
		print("CYCLE CENSUS "+JSON.stringify({"route":route,"mode":mode,"wave":w.id,"actors":rows,"rails":rails,"curves":curves,"tethers":tethers,"finite_geometry":proof.ok,"reason":proof.get("reason",""),"hazards":hazards}))
	print("CYCLE CENSUS SUMMARY route=",route," mode=",mode," source=",source.source_signature," actors=",total," models=",models.keys()," errors=",errors)
	quit(int(errors>0))
