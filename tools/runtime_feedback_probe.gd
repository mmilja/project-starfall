extends "r16_core_balance_baseline.gd"
## Measures real combat feedback on the current Lab mount. No banking.
func verify()->void:
	root.size=Vector2i(720,960)
	var lab:=Lab.fresh()
	lab.set_meta("starfall_rc3_lab_strategy",true)
	var scene:=Lab.mount_current(lab,"Normal","orbital_defense",3,Fit.current_draft(lab)) as Sortie
	if scene==null:quit(1);return
	scene._lab_pressure_revision=20
	scene._normal_campaign._diagnostic_seed=preload("res://rc/encounter_lab.gd").attempt_seed("Normal",1501)
	root.add_child(scene);await quiet(scene)
	if not scene.private_strategy_manifest().get("ok",false):quit(2);return
	var profile:Dictionary=root.get_node("LocalProfile").profile
	var before:Dictionary=profile.duplicate(true)
	var lab_before:Dictionary=lab.profile.duplicate(true)
	var settings:Dictionary=profile.settings
	var ship_position:Vector2=scene._ship.position
	var seed:Dictionary=scene.qualification_attempt().seed.duplicate(true)
	var ledger:Array=scene._waves.budget.events().duplicate(true)
	var comparisons:=0
	for motion in [true,false]:
		for low in [true,false]:
			for flash in [true,false]:
				for shake in [true,false]:
					for invulnerable in [true,false]:
						settings["Background Motion"]=motion
						settings["Gameplay Effects"]="Low" if low else "Standard"
						settings["Reduced flash"]=flash
						settings["Reduced shake"]=shake
						settings["Background Brightness"]=50 if low else 100
						scene.run.elapsed_time=12.0
						scene.run.invulnerability_remaining=scene.run._core_grace-0.01 if invulnerable else 0.0
						scene._show_damage_feedback()
						check(scene._ship.get_node("PortPlume").visible==not (flash or low) and scene._ship.get_node("StarboardPlume").visible==not (flash or low),"Actual plume visibility")
						check(scene._ship.modulate==(Sortie.INVULNERABLE_TINT if invulnerable and not flash else Color.WHITE),"Actual damage tint")
						check(scene._invulnerability_label.visible==invulnerable,"Actual invulnerability readout")
						check(scene._core_backdrop.scroll_clock==(12.0 if motion else 0.0) and scene._core_backdrop.density==(24 if low else 48),"Actual depth motion and density")
						check(scene.get_node("Backdrop/Planet").position.y==0.0 and is_equal_approx(scene.get_node("Backdrop/Planet").modulate.r,.5 if low else 1.0),"Actual base art position and brightness")
						var impact:=maxf(0,scene.run.invulnerability_remaining-(scene.run._core_grace-.16))
						check(is_equal_approx(scene.get_node("Backdrop").position.y,0.0 if shake else sin(impact*70)*impact*16),"Actual decorative shake")
						comparisons+=6
	check(scene._ship.position==ship_position and scene.qualification_attempt().seed==seed and scene._waves.budget.events()==ledger,"Presentation never mutates position, source or ledger")
	settings.assign(before.settings)
	scene.run.invulnerability_remaining=0.0
	var out:={}
	for motion in [true,false]:
		settings["Background Motion"]=motion
		var samples:Array[float]=[]
		for sample in 5:
			var start:=Time.get_ticks_usec()
			for tick in 20000:
				scene.run.elapsed_time=tick/60.0
				scene._show_damage_feedback()
			samples.append(float(Time.get_ticks_usec()-start)/1000.0)
		out[str(motion)]=samples
	settings.assign(before.settings)
	check(profile==before and lab.profile==lab_before,"No profile changes from presentation")
	print("RUNTIME FEEDBACK ",JSON.stringify(out)," comparisons=",comparisons," failures=",failures)
	scene.queue_free();lab.free();await process_frame;quit(int(failures>0))
