extends SceneTree
const Opening:=preload("res://combat/encounters/opening_waves.tres")
const Variant:=preload("res://combat/strategy/physical_source_variants.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Director:=preload("res://combat/wave_director.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Bullet:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func _initialize()->void:
	call_deferred("verify")
func source(right:bool)->CombatEncounter:
	var enc:=CombatEncounter.new();enc.id=&"c21_internal_manifest"
	var stock:EnemyDefinition=Opening.enemies.filter(func(e):return e.id==&"bastion")[0]
	enc.enemies.append(stock)
	var route:=FlightRoute.new();route.id=&"armor_path";route.travel_seconds=16.0;route.exits_on_completion=true
	var x:=536.0 if right else 184.0
	route.points.append(Vector2(x,-50))
	for i in 9:route.points.append(Vector2(x,250))
	route.points.append(Vector2(x,-50))
	enc.routes.append(route)
	var a:=SpawnEvent.new();a.id=&"armor";a.enemy_id=stock.id;a.route_id=route.id;a.attack_at_seconds=3.0;a.attack_interval_seconds=4.0;a.core_open_seconds=2.8
	var clear:=WaveClear.new();clear.id=&"clear";enc.clear_conditions.append(clear)
	var w:=WaveDefinition.new();w.id=&"armor_wave";w.clear_id=clear.id;w.spawns.append(a);enc.waves.append(w)
	return enc
func drive(result:Dictionary,cycles:int,right:bool,hit:bool)->void:
	var d:=Director.new(result.encounter);check(d.validation_errors.is_empty(),"Actual variant validates")
	var scene:=Sortie.new();scene._waves=d;scene.run.reset(6)
	var range_tool:=RangeTool.new(scene.run,d)
	scene._threats.heavy_fired.connect(scene._launch_heavy)
	var committed:Array=[];scene.hostile_bolt_committed.connect(func(b):committed.append(b))
	var blocked:Dictionary={};var opened:Dictionary={};var final_open:=false;var killed:=false
	var ship:=Vector2((536.0 if right else 184.0) if hit else (72.0 if right else 648.0),864)
	scene._previous_ship_position=ship;d.reset()
	for tick in range(1,1100):
		var now:=tick/60.0
		scene.run.advance(1.0/60.0);d.advance(now)
		scene._threats.advance(d.live_enemies,now,ship,ship)
		for a in d.live_enemies.duplicate():
			if a.position.y<50:continue
			var n:int=a.expert_defense_commits
			var hp:int=a.health
			if d.field_shield_active(a) and not blocked.has(n):
				check(range_tool.hit_target(a.position+Vector2(0,8),a.position,1,null,true) and a.health==hp and a.field_shield_hit_at==now,"Actual closed shield intercepts and records impact")
				blocked[n]=true
			elif not d.field_shield_active(a) and n>0 and not opened.has(n):
				check(range_tool.hit_target(a.position+Vector2(0,8),a.position,1,null,true) and a.health==hp-1,"Actual firing exposure accepts hull damage")
				opened[n]=true
			if n==cycles and now>a.core_open_until+.2 and not final_open:
				check(not d.field_shield_active(a) and d.can_damage(a),"Finite final opening remains; no extra shield cycle")
				final_open=true
			if final_open and now>=14.5 and not killed:
				d.damage(a,a.health);killed=a.health==0
		scene._advance_bolts(1.0/60.0,Rect2(0,0,720,960),ship)
		scene._previous_ship_position=ship;scene.run.settle_core_contacts()
		if killed and scene._bolts.is_empty():break
	check(blocked.size()==cycles and opened.size()==cycles and final_open and killed,"Every reformed shield and real opening exercised")
	check(committed.size()==cycles and scene.run.is_alive() and scene.run.core_unshielded_contacts==(cycles if hit else 0),"Exactly finite sourced bolts and actual dodge/hit")
	for b in committed:check(b.threat_source.authored_id==&"armor" and b.velocity.y>0,"Real visible armored muzzle")
	scene.free()
func verify_campaign_windows()->void:
	var choices:={"orbital_defense":&"r18_last_sweep","dead_colony":&"r19_loading_rail","crimson_nebula":&"r20_2_4","the_hive":&"r21_4_3","event_horizon":&"r22_2_3","final_armada":&"r23_2_3"}
	for route in choices:
		var expected_kind:=&"expert_defense_tight" if route in ["the_hive","event_horizon"] else &"expert_defense"
		check(Recipe.rules(route,Seed.EXPERT)[choices[route]].kind==expected_kind and Recipe.rules(route,Seed.EXPERT_BULLET_CAMPAIGN)[choices[route]].kind==expected_kind,"Only the two named routes change in the two Expert modes")
		for mode in [Seed.NORMAL,Seed.BULLET_CAMPAIGN]:
			check(Recipe.rules(route,mode).values().all(func(rule):return not String(rule.kind).begins_with("expert_")),"No Expert timing in Normal or Normal Bullet")
	# The ordinary gate recompiles the two changed sources in each
	# Expert mode. Opt in to Normal controls and extra seeds locally.
	var matrix:bool="--q04-source-matrix" in OS.get_cmdline_user_args()
	var modes:Array=[Seed.NORMAL,Seed.EXPERT,Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN] if matrix else [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN]
	for route in ["the_hive","event_horizon"]:
		for mode in modes:
			for root_index in (2 if matrix else 1):
				var seed:=Seed.derive("%032x"%(19001+root_index*1111),mode)
				var key:="%016x"%seed.enemy
				var dense:bool=mode in [Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]
				var base:=Bullet.compile(route,key,mode==Seed.EXPERT_BULLET_CAMPAIGN,mode==Seed.EXPERT_BULLET_CAMPAIGN) if dense else Dynamic.compile(route,key,Dynamic.NormalRecipes[route] if mode==Seed.NORMAL else "r38_expert")
				var current:=Recipe.compile(base,seed)
				check(current.get("ok",false) and Recipe.verify(current,base,seed),"Actual finite route and source legality: "+route+"/"+String(mode)+" "+str(current.get("reason","")))
				if not current.get("ok",false):continue
				var wave_id:StringName=choices[route]
				var wave:WaveDefinition=current.encounter.waves.filter(func(w):return w.id==wave_id)[0]
				var owners:=wave.spawns.filter(func(a):return a.expert_defense_cycles>0)
				var tight:bool=mode in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN] and route in ["the_hive","event_horizon"]
				if mode in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN]:
					check(owners.size()==1,"Exactly one finite armored slot")
					if owners.size()!=1:continue
					var owner:SpawnEvent=owners[0]
					check(owner.expert_defense_cycles==2 and owner.attack_at_seconds==2.7 and owner.attack_interval_seconds==2.4 and owner.core_open_seconds==(1.0 if tight else 1.2),"Exact isolated shield opening without extra scheduled attacks")
				else:check(owners.is_empty(),"No Expert armor in Normal or Normal Bullet")
				if not tight:continue
				var stock_rules:=Recipe.rules(route,mode)
				stock_rules[wave_id]={"kind":&"expert_defense","early":false}
				var stock:=Grammar.compile(base,seed,stock_rules,false,Recipe.return_rules(base,mode),Recipe.demo_rules(route,mode))
				check(stock.get("ok",false) and stock.total_q==current.total_q and stock.gates==current.gates,"Tighter window leaves exact paid source and gate thresholds intact")

func verify()->void:
	verify_campaign_windows()
	var cases:=0
	for right in [false,true]:
		for cycles in [2,3]:
			var base:=source(right);var before:=Pacing.signature(base)
			var result:=Variant.expert_defense(base,&"armor_wave",&"armor",cycles,4096)
			check(result.ok,"Paid finite Expert shield branch "+str(result.get("reason","")))
			if not result.ok:continue
			check(Pacing.signature(base)==before and result.signature!=before and result.proof.hazards.size()==cycles,"Source immutable and exact finite paid attack spans")
			check(not Variant.expert_defense(base,&"armor_wave",&"armor",cycles,result.debit_q-1).ok and not Variant.expert_defense(base,&"armor_wave",&"armor",4,4096).ok,"Underpaid or endless policy rejected")
			for hit in [false,true]:drive(result,cycles,right,hit);cases+=1
	print("S09e1 actual Expert armored cases=%d failures=%d"%[cases,failures])
	quit(1 if failures>0 else 0)
