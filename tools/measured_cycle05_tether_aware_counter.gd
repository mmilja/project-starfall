extends "measured_cycle05_hazard_probe.gd"
## Optional counter only: choose the actual visible warning's authored safe
## lane during a pending/committed tether. Existing 18-tick FIFO untouched.
func curve_safe_target(scene:Sortie,desired:float)->float:
	var target:=super.curve_safe_target(scene,desired)
	var d:=scene._waves;var age:float=scene.run.elapsed_time-d.belt.wave_started
	for state in d.belt.tethers:
		var t:TetherSweep=state.event
		if age<t.warning_at or age>=t.ends_at() or (state.resolved and not state.committed) or state.get("blocked",false):continue
		# Warning geometry is visible; no hidden future actor or RNG used.
		if target>=minf(t.from_x,t.to_x)-t.width*.5-12.0 and target<=maxf(t.from_x,t.to_x)+t.width*.5+12.0:target=t.escape_x
	return clampf(target,LEFT,RIGHT)
