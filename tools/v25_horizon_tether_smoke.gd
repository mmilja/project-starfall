extends SceneTree
const D:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
var failures:=0
func require(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func check_tether(t:WaveDefinition.Tether)->void:
	require(minf(t.from_x,t.to_x)<360 and maxf(t.from_x,t.to_x)>360,"Visible finite tether sweeps the stagnant center")
	require(t.escape_x<minf(t.from_x,t.to_x)-t.width or t.escape_x>maxf(t.from_x,t.to_x)+t.width,"Authored clear lane outside the physical sweep")
	require(is_equal_approx(t.warning_at,2.5) and is_equal_approx(t.warning_seconds,1.2) and is_equal_approx(t.active_seconds,.8),"Existing finite warning and duration unchanged")
func _initialize()->void:
	var variants:=0;var actual_count:=0;var key:="horizon_grappler:base,heavy_shape,light_shape"
	for variant in ["base","heavy_shape","light_shape"]:
		for right in [false,true]:
			var enc:=CombatEncounter.new();enc.id=&"v25_physical_tether"
			var wave:=Dynamic.add_packet(enc,"v25_grappler","horizon_grappler",variant,right);enc.waves.append(wave)
			var catalog:=Catalog.new(enc)
			var proof:=Dynamic.legality(wave,catalog)
			require(catalog.errors.is_empty() and proof.ok and wave.tethers.size()==1,"Exact legal source geometry")
			check_tether(wave.tethers[0]);variants+=1
	for profile in [D.NORMAL_PROFILES[key],D.EXPERT_PROFILES[key],D.NORMAL_CADENCE_PROFILES[key]]:
		var v:=D.verify_profile("horizon_grappler",["base","heavy_shape","light_shape"],profile.wings)
		require(v.ok and v.total==profile.q and v.overlap_delta==profile.delta,"Paid existing density geometry and exact overlap unchanged")
	for m in 4:
		var seed:=Seed.derive("%032x"%(19001+m*100+4),[Seed.NORMAL,Seed.EXPERT,Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN][m])
		var base:=D.compile("event_horizon","%016x"%seed.enemy,m==3,m==3) if m in [2,3] else Dynamic.compile("event_horizon","%016x"%seed.enemy,"r38_expert" if m==1 else "r22_horizon")
		var actual:=Recipe.compile(base,seed)
		require(actual.get("ok",false) and Grammar.verify(actual) and actual.total_q==Evidence.expected(Evidence.MODES[m],4,Evidence.current_version(Evidence.MODES[m],4)),"Exact actual mode authority unchanged")
		if not actual.get("ok",false):continue
		for wave in actual.encounter.waves:
			if wave.id not in [&"r22_2_4",&"r22_4_4"]:continue
			require(wave.tethers.size()==1,"Actual existing named tether")
			check_tether(wave.tethers[0]);actual_count+=1
	require(actual_count==8,"All actual paid source slots")
	print("V25 horizon tether variants=%d actual=%d failures=%d"%[variants,actual_count,failures]);quit(int(failures>0))
