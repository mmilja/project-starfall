extends SceneTree

const Records := preload("res://profile/expert_campaign_records.gd")
const FullBullet := preload("res://profile/full_bullet_records.gd")
const Facts := preload("res://profile/recovery_record_facts.gd")
const Bank := preload("res://rc/rc7_cyclic_seed_bank.gd")
const Prices := preload("res://rc/rc7_cyclic_bank_prices.gd")
const Evidence := preload("res://profile/strategy_source_evidence.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const FIELDS := [
	["openings","early_volleys","committed_volleys"],
	["openings","early_heat_rails","committed_rails","early_interrupts"],
	["openings","committed_volleys","early_interrupts"],
	["openings","committed_volleys","early_interrupts","fallback_volleys"],
	["openings","independent_curves","support_curves","regulator_destroyed"],
	["openings","flank_openings","command_volleys","relay_volleys","hull_volleys","early_interrupts"]]
var checks:=0
var failures:=0

func check(ok:bool,detail:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(detail)

func _initialize()->void:
	check(Records.STAGES.is_read_only(),"Stage collection remains read-only")
	check(Records.QUALIFICATIONS[0]==Records.stage_script(0).QUAL_STAGE,"Same saved Expert campaign qualification")
	# Every scalar extracted from a live script must be identical to its
	# original declaration. This fails closed if either side drifts.
	var fact_script:Script=Facts
	var facts:Dictionary=fact_script.get_script_constant_map()
	var contracts:Dictionary={
		"ORBITAL_":"res://combat/orbital_recovery_pilot.gd",
		"RECOVERY_":"res://combat/pressure/manifest_recovery.gd",
		"EXPERT_ORBITAL_":"res://combat/expert_orbital_recovery.gd",
		"FOUNDATION_":"res://profile/expert_foundation_session.gd",
		"BULLET_":"res://profile/bullet_pressure_session.gd"}
	for prefix in contracts:
		var original:Dictionary=load(contracts[prefix]).get_script_constant_map()
		for key in facts:
			if String(key).begins_with(prefix):
				var name:String=String(key).trim_prefix(prefix)
				check(original.has(name) and original.get(name)==facts[key],"Immutable record constant drift: "+String(key))
	var domains:Dictionary={"normal":Seed.NORMAL,"expert":Seed.EXPERT,"bullet":Seed.BULLET_CAMPAIGN,"expert_bullet":Seed.EXPERT_BULLET_CAMPAIGN}
	var rows:Array=Bank.rows()
	check(rows==Prices.rows(),"Same shipped bank rows")
	for route_index in Evidence.ROUTES.size():
		var route:String=Evidence.ROUTES[route_index]
		for mode in domains:
			var values:Array=rows.filter(func(row):return row.route==route and row.director==String(domains[mode])).map(func(row):return int(row.total_q))
			var expected:int=values[0] if values.size()>=2 and int(values[0])>0 and values.all(func(v):return v==values[0]) else 0
			check(expected>0 and Bank.price(route,mode)==expected and Prices.price(route,mode)==expected and Evidence.expected(mode,route_index,5)==expected,"Exact bank price %s/%s"%[route,mode])
	check(Prices.price("invalid_route","normal")==0 and Prices.price(Evidence.ROUTES[0],"invalid_mode")==0,"Unknown bank coordinates fail closed")
	for index in FIELDS.size():
		var stage=Records.stage_script(index).new()
		check(stage.get_script()==Records.STAGES[index],"stage script identity %d"%index)
		var fields:Array=FIELDS[index]
		var samples:=int(pow(3,fields.size()))
		for sample in samples:
			var digits:=sample
			var proof:Dictionary={"hp":[0]}
			for field in fields:
				proof[field]=bool(digits%3) if field=="regulator_destroyed" else digits%3
				digits=floori(float(digits)/3.0)
			var expected:bool=stage.stage_boss_proof(proof)
			check(Records.saved_boss_proof(index,proof)==expected and FullBullet._expert_boss(proof,index)==expected,"live/persisted predicate mismatch %d/%d"%[index,sample])
		var complete:Dictionary={"hp":[0]}
		for field in fields:complete[field]=true if field=="regulator_destroyed" else 2
		for field in fields:
			var missing:=complete.duplicate();missing.erase(field)
			check(not Records.saved_boss_proof(index,missing) and not FullBullet._expert_boss(missing,index),"missing %s"%field)
			var invalid:=complete.duplicate();invalid[field]="wrong"
			check(not Records.saved_boss_proof(index,invalid) and not FullBullet._expert_boss(invalid,index),"invalid %s"%field)
		for malformed in [[],[1],[-1],[0,-1],[0,0.5],"wrong",null]:
			var invalid:=complete.duplicate();invalid.hp=malformed
			check(not Records.saved_boss_proof(index,invalid) and not FullBullet._expert_boss(invalid,index),"invalid health proof %d"%index)
	print("RC7 EXPERT SAVED PROOF PARITY checks=%d failures=%d"%[checks,failures])
	quit(0 if failures==0 else 1)
