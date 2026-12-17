extends SceneTree
## Controlled hit throughput against the same stationary target, not a
## prediction of real fight DPS or an adaptive difficulty input.
const Cannon:=preload("res://shared/pulse_cannon.gd")
const Carry:=preload("res://profile/campaign_rank_carry.gd")
const STEP:=1.0/60.0

func _initialize()->void:
	run_probe.call_deferred()

func measure(module:String,rank:int,distance:float,radius:float,reentry:bool)->float:
	var weapon:=Cannon.new()
	weapon.module_id=module
	weapon.deep_profile_enabled=true
	var damage:=[0,0]
	var target:=Vector2(360,800-distance)
	var contact:=func(shot,_from:Vector2,_to:Vector2)->bool:
		if Geometry2D.segment_intersects_circle(_from,_to,target,radius)<0.0:return false
		if damage[1]>=120:damage[0]+=shot.profile_payload
		return true
	for i in 840:
		damage[1]=i
		if not reentry or i%120<105:Input.action_press(weapon.fire_action)
		else:Input.action_release(weapon.fire_action)
		weapon.advance(STEP,Transform2D(0.0,Vector2(360,800)),Rect2(0,0,720,960),Callable(),rank,contact)
	Input.action_release(weapon.fire_action)
	return damage[0]/12.0

func run_probe()->void:
	var averages:Dictionary={}
	for rank in [1,3,6,8,9,10]:
		for module in ["pulse_cannon","plasma_spreader"]:
			var rows:Array=[]
			for distance in [220.0,360.0,560.0]:
				for radius in [14.0,24.0]:
					for reentry in [false,true]:
						rows.append({"distance":distance,"radius":radius,"reentry":reentry,"damage_per_second":measure(module,rank,distance,radius,reentry)})
			var damage:=0.0
			for row in rows:damage+=row.damage_per_second
			averages["%s/%d"%[module,rank]]=damage/rows.size()
			print("Q03b reference ",JSON.stringify({"rank":rank,"weapon":module,"expected":rank in Carry.NORMAL_BASE,"rows":rows}))
	var starter:float=averages["pulse_cannon/%d"%Carry.NORMAL_BASE[0]]
	var next:float=averages["pulse_cannon/%d"%Carry.NORMAL_BASE[1]]
	var hp_ratio:=9.0/8.0
	var ok:=starter>0 and next/starter>hp_ratio
	print("Q03b measured Pulse growth exceeds selected HP step: ",ok)
	quit(0 if ok else 1)
