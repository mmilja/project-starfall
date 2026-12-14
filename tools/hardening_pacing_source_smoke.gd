extends SceneTree
const Pace:=preload("res://combat/pressure/hardening_pacing.gd")
const Orb:=preload("res://combat/pressure/orbital_trial_library.gd")
const Col:=preload("res://combat/pressure/dead_colony_trial_library.gd")
const OrbRecovery:=preload("res://combat/orbital_recovery_pilot.gd")
const Rec:=preload("res://combat/pressure/manifest_recovery.gd")
const ExpCol:=preload("res://combat/pressure/expert_colony_library.gd")
const ExpCri:=preload("res://combat/pressure/expert_crimson_library.gd")
const Cri:=preload("res://combat/pressure/crimson_trial_library.gd")
func _initialize()->void:verify.call_deferred()
func verify()->void:
	var failures:=0
	for seed in ["0000000000000100","0000000000000101","0000000000000102","0000000000000103"]:
		var sources:={"orbital_defense":Orb.compile(seed),"dead_colony":Col.compile_live(seed,"combined"),"crimson_nebula":Cri.compile(seed)}
		for route in sources:
			var source:Dictionary=sources[route]
			var lib = {"orbital_defense":Orb,"dead_colony":Col,"crimson_nebula":Cri}[route]
			var candidate:Dictionary=lib.compile_paced(seed)
			if not candidate.ok:
				failures+=1;printerr(route,": ",candidate.reason);continue
			var valid:bool=lib.verify_live(candidate) if route=="dead_colony" else lib.verify(candidate)
			if not valid:failures+=1;printerr("Invalid actual paced candidate")
			var copy:=candidate.duplicate();copy.total_q+=1;copy.make_read_only()
			if (lib.verify_live(copy) if route=="dead_colony" else lib.verify(copy)):failures+=1;printerr("Mutation admitted")
			var original_profile:RefCounted
			var revised_profile:RefCounted
			match route:
				"orbital_defense":
					original_profile=OrbRecovery.new()._evaluator._profile
					revised_profile=OrbRecovery.new(1,false,2500,10,candidate)._evaluator._profile
				"dead_colony":
					original_profile=Rec.create(source.encounter,source.receipts,1,Rec.CARRYOVER_PROFILE)._drop._profile
					revised_profile=Rec.create(candidate.encounter,candidate.receipts,1,Rec.CARRYOVER_PROFILE,candidate)._drop._profile
				"crimson_nebula":
					original_profile=Rec.create_crimson(source,1)._drop._profile
					revised_profile=Rec.create_crimson(candidate,1)._drop._profile
			if original_profile._opportunities!=revised_profile._opportunities:failures+=1;printerr("Exact recovery targets changed")
			if route in ["dead_colony","crimson_nebula"]:
				var expert=ExpCol if route=="dead_colony" else ExpCri
				var former:Dictionary=expert.compile(seed)
				var wrong:=former.duplicate();wrong.base=candidate;wrong.make_read_only()
				if not expert.verify(former) or expert.verify(wrong):failures+=1;printerr("Mixed-version Expert source admitted")
			print(route," ",candidate.total_q," gates=",candidate.receipts.filter(func(r):return r.kind=="gate").map(func(r):return r.start_q))
	print("Hardening pacing source candidate failures=",failures)
	quit(int(failures>0))
