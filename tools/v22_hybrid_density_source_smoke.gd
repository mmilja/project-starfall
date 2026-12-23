extends SceneTree
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
var failures:=0
func require(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func _initialize()->void:
	var profiles:=0;var variants:=0;var routes:=0;var slots:=0
	for key in Density.EXPERT_CADENCE_PROFILES:
		var profile:Dictionary=Density.EXPERT_CADENCE_PROFILES[key];var old:Dictionary=Density.EXPERT_PROFILES[key]
		var template:String=key.get_slice(":",0);var names:Array=Array(key.get_slice(":",1).split(","))
		var proof:=Density.verify_profile(template,names,profile.wings)
		require(proof.ok and proof.total==profile.q and proof.overlap_delta==profile.delta and profile.q>old.q and profile.delta>old.delta,"Exact priced concurrent cadence "+key)
		for variant in names:
			for right in [false,true]:
				var before:=Density.compare_packet(template,variant,right,old.wings)
				var after:=Density.compare_packet(template,variant,right,profile.wings)
				require(before.ok and after.ok and after.duration<=before.duration,"No extension to existing Bullet packet "+key)
				variants+=1
		profiles+=1
	for i in 6:
		var route:String=Evidence.ROUTES[i];var seed:=Seed.derive("%032x"%17001,Seed.EXPERT_BULLET_CAMPAIGN)
		var base:=Density.compile(route,"%016x"%seed.enemy,true,true)
		require(base.get("ok",false) and Density.verify(base),"Exact actual dense source "+route)
		if not base.get("ok",false):continue
		var actual:=Recipe.compile(base,seed);var q:=Evidence.expected("expert_bullet",i,3)
		require(actual.get("ok",false) and Grammar.verify(actual) and actual.total_q==q and Evidence.capture(actual).get("version")==3,"Exact revised Bullet campaign receipt "+route+str(actual.get("reason","")))
		for wave in base.encounter.waves:
			if wave.id not in Density.EXPERT_CADENCE_WAVES:continue
			var prefix:=String(wave.id)+"_bh_"
			var named:Array=wave.spawns.filter(func(a):return String(a.id).begins_with(prefix) and a.rook_cadence_multiplier in [2,3])
			require(named.size()==1,"One actual named cadence wing "+String(wave.id));slots+=1
		routes+=1
	require(slots==Density.EXPERT_CADENCE_WAVES.size(),"All selected physical slots appear in actual routes")
	print("V22 Hybrid sources routes=%d slots=%d profiles=%d variants=%d failures=%d"%[routes,slots,profiles,variants,failures]);quit(int(failures>0))
