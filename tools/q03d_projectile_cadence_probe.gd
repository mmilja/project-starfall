extends SceneTree
## Baseline for the mechanical weapon ladder; reuse actual firing methods.
const Cannon:=preload("res://shared/pulse_cannon.gd")
const GUNS:=["pulse_cannon","plasma_spreader","flare_cannon","warden_plasma_cannon","crossline_cannon"]
const TAPS:=[[1,1],[4,4],[9,3],[12,12],[18,12],[36,12]]
const STEP:=1.0/60.0

func _initialize()->void:
	run_probe.call_deferred()

func measure(module:String,rank:int,press:int,release:int,group:bool)->int:
	var weapon:=Cannon.new()
	weapon.module_id=module
	weapon.deep_profile_enabled=true
	weapon.flare_profile_enabled=true
	weapon.warden_profile_enabled=true
	weapon.crossline_profile_enabled=true
	weapon.expert_pulse_enabled=true
	weapon.expert_spreader_enabled=true
	weapon.expert_warden_enabled=true
	weapon.expert_flare_enabled=true
	weapon.expert_crossline_enabled=true
	weapon.extended_rank_profiles=true
	var state:=[0,0]
	var targets:=[Vector2(360,440)] if not group else [Vector2(285,610),Vector2(435,610),Vector2(360,480),Vector2(360,300)]
	var contact:=func(shot,from:Vector2,to:Vector2)->bool:
		var found:Array=[]
		for i in targets.size():
			if i in shot.pierced_serials:continue
			var fraction:=Geometry2D.segment_intersects_circle(from,to,targets[i],24.0)
			if fraction>=0.0:found.append([fraction,i])
		found.sort_custom(func(a,b):return a[0]<b[0])
		for pair in found:
			if state[1]>=120:state[0]+=shot.profile_payload
			if shot.profile_pierces==0:return true
			shot.pierced_serials.append(pair[1])
			shot.profile_pierces-=1
		return false
	for i in 1560:
		state[1]=i
		if release==0 or i%(press+release)<press:Input.action_press(weapon.fire_action)
		else:Input.action_release(weapon.fire_action)
		weapon.advance(STEP,Transform2D(0.0,Vector2(360,800)),Rect2(0,0,720,960),Callable(),rank,contact)
	Input.action_release(weapon.fire_action)
	return state[0]

func run_probe()->void:
	var rows:=0
	var wins:=0
	for module in GUNS:
		for rank in range(1,31):
			for group in [false,true]:
				var held:=measure(module,rank,1,0,group)
				for spec in TAPS:
					var tap:=measure(module,rank,spec[0],spec[1],group)
					rows+=1
					if tap>held:
						wins+=1
						print("Q03c tap_win ",JSON.stringify({"primary":module,"rank":rank,"group":group,"held":held,"tapped":tap,"on_ticks":spec[0],"off_ticks":spec[1]}))
	print("Q03d projectile cadence candidate rows=%d tap_wins=%d"%[rows,wins])
	quit(1 if "--require-parity" in OS.get_cmdline_user_args() and wins>0 else 0)
