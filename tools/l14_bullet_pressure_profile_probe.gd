extends SceneTree
## Source-only candidate census; no selection by player or outcome.
## Borrow existing, independently authored two-wing Expert Bullet source
## layouts and check them against the normal Bullet template pool.
## This does not yet admit any proposed layout to the runtime variant.
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
func _initialize()->void:
	var keys:=Density.NORMAL_PROFILES.keys();keys.sort()
	var legal:=0;var total:=0
	for key:String in keys:
		var template:=key.get_slice(":",0);var variants:Array=Array(key.get_slice(":",1).split(","))
		var base_profiles:Array=[Density.NORMAL_PROFILES[key]]
		if Density.NORMAL_CADENCE_PROFILES.has(key):base_profiles.append(Density.NORMAL_CADENCE_PROFILES[key])
		var alternatives:Array=[]
		if Density.EXPERT_PROFILES.has(key):alternatives.append(Density.EXPERT_PROFILES[key].wings)
		if Density.EXPERT_CADENCE_PROFILES.has(key):alternatives.append(Density.EXPERT_CADENCE_PROFILES[key].wings)
		var base_delta:=0;var base_q:=0
		for base in base_profiles:
			base_delta=maxi(base_delta,base.delta);base_q=maxi(base_q,base.q)
		var best:Dictionary={};var rejected:Array=[]
		for wings in alternatives:
			var proof:=Density.verify_profile(template,variants,wings)
			if not proof.ok:rejected.append(proof.get("reason",""));continue
			if proof.total<=base_q or proof.overlap_delta<=base_delta:continue
			if best.is_empty() or proof.overlap_delta>best.delta:best={"wings":wings,"q":proof.total,"delta":proof.overlap_delta}
		total+=1
		if not best.is_empty():legal+=1
		print("L14 candidate "+JSON.stringify({"key":key,"baseline_max_q":base_q,"baseline_max_overlap":base_delta,"candidate":best,"rejected":rejected}))
	print("L14 source-only pools=%d stronger_legal=%d"%[total,legal]);quit()
