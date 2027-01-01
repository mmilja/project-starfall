extends SceneTree
# Optional matching-export diagnostic; checks actual production rank-model cache.
const Art := preload("res://art/vanguard/tier_visual.gd")
const MODULES := ["pulse_cannon","plasma_spreader","warden_plasma_cannon","flare_cannon","threadbeam","crossline_cannon"]

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var failures := 0
	var checks := 0
	Art._model_cache.clear()
	for module: String in MODULES + ["unknown_cache_smoke"]:
		for rank in range(-1,32):
			var expected := Art._describe_uncached(module,rank)
			var before_size := Art._model_cache.size()
			var cold := Art.describe(module,rank)
			var warm := Art.describe(module,rank)
			checks += 4
			if var_to_bytes(cold) != var_to_bytes(expected) or var_to_bytes(warm) != var_to_bytes(expected): failures += 1
			if Art._model_cache.size() > 8: failures += 1
			if module == "unknown_cache_smoke" and Art._model_cache.size() != before_size: failures += 1
			cold.label = "mutated"
			if not cold.events.is_empty():
				cold.events[0].angle = 123456.0
				cold.events.clear()
			if cold.has("beam"): cold.beam["label"] = "mutated"
			warm.label = "also mutated"
			if not warm.events.is_empty(): warm.events[0].angle = -123456.0
			if warm.has("beam"): warm.beam["label"] = "also mutated"
			if var_to_bytes(Art.describe(module,rank)) != var_to_bytes(expected): failures += 1
	print("TIER VISUAL CACHE checks=",checks," failures=",failures," cache_size=",Art._model_cache.size())
	quit(1 if failures else 0)
