extends "q15_shared_hangar_visual_probe.gd"
## Exact generated store and isolated filesystem path; no player profile.
func verify()->void:
	if not Scope.cyclic_active():printerr("Expected actual current export");quit(2);return
	verify_persistent_fit()
	print("RC7 FIT PREFERENCE RETRY failures=",failures)
	quit(int(failures>0))
