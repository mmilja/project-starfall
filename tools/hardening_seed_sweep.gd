extends SceneTree
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Drop:=preload("res://combat/adaptive_recovery.gd")
const Rec:=preload("res://combat/pressure/manifest_recovery.gd")
const OrbRecovery:=preload("res://combat/orbital_recovery_pilot.gd")
const ExpOrbRecovery:=preload("res://combat/expert_orbital_recovery.gd")
const Libs:=[
	preload("res://combat/pressure/orbital_trial_library.gd"),
	preload("res://combat/pressure/dead_colony_trial_library.gd"),
	preload("res://combat/pressure/crimson_trial_library.gd"),
	preload("res://combat/pressure/hive_trial_library.gd"),
	preload("res://combat/pressure/horizon_trial_library.gd"),
	preload("res://combat/pressure/armada_trial_library.gd"),
	preload("res://combat/pressure/expert_orbital_library.gd"),
	preload("res://combat/pressure/expert_colony_library.gd"),
	preload("res://combat/pressure/expert_crimson_library.gd"),
	preload("res://combat/pressure/expert_hive_library.gd"),
	preload("res://combat/pressure/expert_horizon_library.gd"),
	preload("res://combat/pressure/expert_armada_library.gd"),
	preload("res://combat/pressure/bullet_hell_pressure_library.gd")]
var failures:=0
var evaluations:=0
var profiles:=0
var domains:=0
func _initialize()->void:verify.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:failures+=1;printerr(msg)
func profile(i:int,m:Dictionary,loot:int,paced:bool)->RefCounted:
	match i:
		0:return OrbRecovery.new(loot,false,Drop.BASE,10,m if paced else {})._evaluator._profile
		1:
			var r:=Rec.create(m.encounter,m.receipts,loot,Rec.CARRYOVER_PROFILE,m if paced else {})
			return r._drop._profile if r!=null else null
		2:
			var r:=Rec.create_crimson(m,loot);return r._drop._profile if r!=null else null
		3:
			var r:=Rec.create_hive(m,loot);return r._drop._profile if r!=null else null
		4:
			var r:=Rec.create_horizon(m,loot);return r._drop._profile if r!=null else null
		5:
			var r:=Rec.create_armada(m,loot);return r._drop._profile if r!=null else null
		6:return ExpOrbRecovery.validated_profile(m)
		7:
			var r:=Rec.create_expert_colony(m,loot);return r._drop._profile if r!=null else null
		8:
			var r:=Rec.create_expert_crimson(m,loot);return r._drop._profile if r!=null else null
		9:
			var r:=Rec.create_expert_hive(m,loot);return r._drop._profile if r!=null else null
		10:
			var r:=Rec.create_expert_horizon(m,loot);return r._drop._profile if r!=null else null
		11:
			var r:=Rec.create_expert_armada(m,loot);return r._drop._profile if r!=null else null
		12:
			var r:=Rec.create_bullet_armada(m,loot);return r._drop._profile if r!=null else null
	return null
func audit(i:int,seed:Dictionary,summary:Dictionary,paced:=false)->void:
	var lib=Libs[i]
	var h:="%016x"%seed.enemy
	var m:Dictionary
	if paced:m=lib.compile_paced(h)
	elif i==1:m=lib.compile_live(h,"combined")
	elif i==12:m=lib.compile(h,2)
	else:m=lib.compile(h)
	var valid:bool=lib.verify_live(m) if i==1 else lib.verify(m)
	check(valid,"Verified source %d v2=%s"%[i,paced])
	if not valid:return
	var p:=profile(i,m,seed.loot,paced)
	check(p!=null,"Actual finite source profile")
	if p==null:return
	profiles+=1
	var cap:int=p.rank_cap()
	check(cap==(15 if i>=6 and i<=11 else 10),"Exact mode cap")
	summary.total_min=mini(summary.total_min,m.total_q);summary.total_max=maxi(summary.total_max,m.total_q)
	summary.slots_min=mini(summary.slots_min,p._opportunities.size());summary.slots_max=maxi(summary.slots_max,p._opportunities.size())
	var keys:Array=p._opportunities.keys()
	for key in keys:
		var id:=StringName(key)
		var token:Dictionary=p.opportunity(id)
		var expected:int=token.expected_rank_centi
		var previous:=Drop.SCALE+1
		for rank in range(1,cap+1):
			var chance:=Drop.base_chance(expected,rank,cap)
			check(chance<=previous,"Higher rank cannot increase chance")
			previous=chance
		var evaluator:=Drop.new(p,seed.loot)
		var low:=evaluator.evaluate(id,1,0)
		evaluations+=1
		check(low.sample==Drop.sample_uint32(seed.loot,id) and low.outcome in [Drop.Outcome.MISSED,Drop.Outcome.OFFERED],"Actual keyed sampled result")
		summary.low_offers+=int(low.outcome==Drop.Outcome.OFFERED)
		check(evaluator.evaluate(id,1,0).outcome==Drop.Outcome.DUPLICATE,"Single-use token");evaluations+=1
		var high:=Drop.new(p,seed.loot).evaluate(id,cap-1,0);evaluations+=1
		check(high.sample==low.sample and high.chance<=low.chance,"Same keyed sample and weaker high-rank chance")
		summary.high_offers+=int(high.outcome==Drop.Outcome.OFFERED)
		for state in [[cap,0,true,Drop.Outcome.CAPPED],[1,1,true,Drop.Outcome.PENDING],[1,0,false,Drop.Outcome.DEAD]]:
			var suppressed:=Drop.new(p,seed.loot).evaluate(id,state[0],state[1],state[2]);evaluations+=1
			check(suppressed.outcome==state[3] and suppressed.sample==-1,"Suppressed actual token never samples")
	summary.roots+=1
func verify()->void:
	var summaries:Array[Dictionary]=[]
	for i in 16:summaries.append({"roots":0,"total_min":999999,"total_max":0,"slots_min":99999,"slots_max":0,"low_offers":0,"high_offers":0})
	var unsafe:=0
	for k in 256:
		var id:="%032x"%(8192+k)
		var normal:=Seed.derive(id,Seed.NORMAL);var expert:=Seed.derive(id,Seed.EXPERT);var bullet:=Seed.derive(id,Seed.BULLET)
		var all:=[normal.enemy,normal.loot,expert.enemy,expert.loot,bullet.enemy,bullet.loot]
		var uniq:={};for value in all:uniq[value]=true
		check(uniq.size()==6 and Seed.reproduce(normal)==normal and Seed.reproduce(expert)==expert and Seed.reproduce(bullet)==bullet,"Distinct reproducible six mode streams");domains+=6
		for i in 13:audit(i,normal if i<6 else (expert if i<12 else bullet),summaries[i])
		for i in 3:audit(i,normal,summaries[13+i],true)
		if k<16:
			for multiple in [4,6,10]:
				var m:Dictionary=Libs[12].compile("%016x"%bullet.enemy,multiple)
				check(not m.ok and not Libs[12].verify(m),"Unsafe increased pressure rejected")
				unsafe+=1
	var result:={"roots":256,"profiles":profiles,"domain_checks":domains,"evaluations":evaluations,"unsafe_rejected":unsafe,"sources":summaries}
	check(profiles==4096 and unsafe==48,"All original and paced sources compiled and profiled")
	print("AH01 actual source audit ",JSON.stringify(result))
	print("AH01 source profiles=",profiles," failures=",failures)
	quit(int(failures>0))
