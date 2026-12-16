extends RefCounted

## Actual hostile counterparts of the stock equipment signatures. The
## player and hostile scales differ, but the stock shape is retained.
## This table is shared by the muzzle, warning, legality and pricing.
const SPREADER:=&"plasma_spreader"
const CROSSLINE:=&"crossline_cannon"
const FLARE:=&"flare_cannon"
const RAIL:=&"rail_capacitor"
const RAIL_PANEL_DISTANCE:=120.0
const RACK:=&"warden_missile_rack"
const INTERCEPT:=&"interceptor_pod"
const RACK_SPEED:=680.0
const RACK_HALF_ANGLE:=PI/10.0
const RACK_DELAY:=.16
const RACK_TURN:=TAU
const INTERCEPT_RANGE:=160.0
const INTERCEPT_HALF_ANGLE:=PI/4.0
const INTERCEPT_LIMIT:=4
const RELAY:=&"relay_pod"
const DART:=&"signal_dart"
const POD_ANCHOR:=44.0
const POD_DELAY:=.55
const POD_SPREAD:=.055
const POD_SPEED:=680.0
const DART_MARK_SECONDS:=2.0
const DART_FOLLOWUP_RADIUS:=8.0
const ANCHOR:=&"anchor_shot"
const SWEEP:=&"sweep_disc"
const Field:=preload("res://combat/combat_field.gd")
const AnchorProfile:=preload("res://shared/anchor_shot_profile.gd")
const SweepProfile:=preload("res://shared/sweep_disc_profile.gd")
const SECONDARY_DISTANCE:=510.0
const DISC_SPEED:=740.0
const THREADBEAM:=&"threadbeam"
const BEAM_DURATION:=1.2
const BEAM_RAMP:=.35
const BEAM_HALF_WIDTH:=8.0
const WARDEN:=&"warden_plasma_cannon"
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const SPLIT_DISTANCE:=224.0
const SPLIT_ANGLE:=PI/12.0
const HEAVY_RADIUS:=13.0
const HEAVY_SPEED:=480.0
const SPEED:=440.0
const RADIUS:=5.0
const WARNING:=0.6

static func count(module:StringName)->int:
	return 1 if module in [SPREADER,FLARE,WARDEN,THREADBEAM,ANCHOR,SWEEP,RELAY,RACK,RAIL] else (2 if module in [CROSSLINE,DART,INTERCEPT] else 0)

static func supports_role(module:StringName,role:int)->bool:
	return (module==WARDEN and role==Enemy.Behavior.BASTION) or (module in [SPREADER,CROSSLINE,FLARE,THREADBEAM,ANCHOR,SWEEP,RELAY,DART,RACK,INTERCEPT,RAIL] and role==Enemy.Behavior.ROOK)

static func warning(module:StringName)->float:
	return .95 if module in [WARDEN,THREADBEAM,ANCHOR,SWEEP,RACK] else WARNING

static func interval(module:StringName)->float:
	return 1.5 if module==DART else (4.8 if module in [SPREADER,WARDEN] else 2.4)

static func shots(module:StringName,index:int)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	if index<0 or index>=count(module):return result
	if module==SPREADER:
		for lane in [-1,0,1]:
			result.append({"offset":Vector2(10.0*lane,0),"velocity":Vector2.DOWN.rotated(deg_to_rad(-12.0*lane))*SPEED*.6})
	elif module==CROSSLINE:
		var side:=1 if index==0 else -1
		result.append({"offset":Vector2(6.0*side,0),"velocity":Vector2.DOWN.rotated(deg_to_rad(-9.0*side))*SPEED})
	elif module==FLARE:
		result.append({"offset":Vector2.ZERO,"velocity":Vector2.DOWN*SPEED,"split":SPLIT_DISTANCE})
	elif module==RAIL:
		result.append({"offset":Vector2.ZERO,"velocity":Vector2.DOWN*POD_SPEED,"effect":&"rail"})
	elif module==RACK:
		result.append({"offset":Vector2.ZERO,"velocity":Vector2.DOWN*RACK_SPEED,"effect":&"rack"})
	elif module==DART:
		result.append({"offset":Vector2.ZERO,"velocity":Vector2.DOWN*(POD_SPEED if index==0 else SPEED),"effect":&"mark" if index==0 else &"followup","radius":RADIUS if index==0 else DART_FOLLOWUP_RADIUS})
	elif module==WARDEN:
		result.append({"offset":Vector2.ZERO,"velocity":Vector2.DOWN*HEAVY_SPEED,"radius":HEAVY_RADIUS,"shieldable":false})
	return result

static func rack_velocity(position:Vector2,velocity:Vector2,target:Vector2,age:float,delta:float)->Vector2:
	if age<RACK_DELAY or target.y<=position.y:return velocity
	var desired:=clampf(Vector2.DOWN.angle_to(position.direction_to(target)),-RACK_HALF_ANGLE,RACK_HALF_ANGLE)
	var current:=Vector2.DOWN.angle_to(velocity.normalized())
	return Vector2.DOWN.rotated(move_toward(current,desired,RACK_TURN*delta))*RACK_SPEED

static func in_intercept(origin:Vector2,point:Vector2)->bool:
	var offset:=point-origin
	return offset.length_squared()<=INTERCEPT_RANGE*INTERCEPT_RANGE and absf(Vector2.DOWN.angle_to(offset))<=INTERCEPT_HALF_ANGLE+.000001

static func pod_rays()->Array[Vector2]:
	return [Vector2.DOWN.rotated(-POD_SPREAD)*POD_SPEED,Vector2.DOWN*POD_SPEED,Vector2.DOWN.rotated(POD_SPREAD)*POD_SPEED]

static func split_velocities(parent:Vector2)->Array[Vector2]:
	return [parent.rotated(-SPLIT_ANGLE),parent.rotated(SPLIT_ANGLE)]

static func disc_route(muzzle:Vector2)->PackedVector2Array:
	return SweepProfile.route(muzzle,Vector2.DOWN,SweepProfile.snapshot(&"stock",1))

static func disc_length()->float:
	var path:=disc_route(Vector2.ZERO);var length:=0.0
	for i in range(1,path.size()):length+=path[i-1].distance_to(path[i])
	return length

static func final_commit(module:StringName,first:float)->float:
	if module==RAIL:return first+RAIL_PANEL_DISTANCE/POD_SPEED+1.0/60.0
	if module==RELAY:return first+POD_DELAY+1.0/60.0
	if module==ANCHOR:return first+float(AnchorProfile.STOCK_ROW[2])
	if module==SWEEP:return first+disc_length()/DISC_SPEED+1.0/60.0
	return first+float(count(module)-1)*interval(module)+(SPLIT_DISTANCE/SPEED+1.0/60.0 if module==FLARE else (BEAM_DURATION if module==THREADBEAM else 0.0))

# All rays occupy one same-source danger channel; reserve a conservative
# band over the whole flight, not merely the muzzle or the ship line.
static func envelope(module:StringName,index:int,muzzle:Vector2,bottom:float)->Dictionary:
	if module==RACK:
		var height:=bottom-muzzle.y
		if height<=0:return {}
		var width:=tan(RACK_HALF_ANGLE)*height+RADIUS
		return {"band":Vector2(muzzle.x-width,muzzle.x+width),"seconds":height/(RACK_SPEED*cos(RACK_HALF_ANGLE))+1.0/60.0}
	if module==RELAY:
		var pod:=muzzle+Vector2.DOWN*POD_ANCHOR
		if pod.y<0 or pod.y>=bottom:return {}
		var band:=Vector2(INF,-INF);var tail:=0.0
		for ray in pod_rays():
			var elapsed:float=(bottom-pod.y)/ray.y
			var end:=pod+ray*elapsed
			band.x=minf(band.x,minf(pod.x,end.x)-RADIUS)
			band.y=maxf(band.y,maxf(pod.x,end.x)+RADIUS)
			tail=maxf(tail,elapsed)
		return {"band":band,"seconds":POD_DELAY+tail+1.0/60.0}
	if module==ANCHOR:
		var row:=AnchorProfile.profile(&"stock",1)
		var endpoints:=AnchorProfile.placement(muzzle,Vector2.DOWN,row,Rect2(0,0,720,960),2.0)
		if endpoints.size()!=2 or absf(endpoints[0].y-Field.SHIP_Y_OFFSET)>.01 or endpoints[0].x<0 or endpoints[0].x>720 or endpoints[1].x<0 or endpoints[1].x>720:return {}
		return {"band":Vector2(minf(endpoints[0].x,endpoints[1].x)-2,maxf(endpoints[0].x,endpoints[1].x)+2),"seconds":float(row.arm)+float(row.active),"arm":float(row.arm)}
	if module==SWEEP:
		var path:=disc_route(muzzle)
		if path.is_empty() or absf(muzzle.y+SECONDARY_DISTANCE-Field.SHIP_Y_OFFSET)>.01:return {}
		var band:=Vector2(INF,-INF)
		for point in path:
			if point.x<0 or point.x>720 or point.y<0 or point.y>960:return {}
			band.x=minf(band.x,point.x-7);band.y=maxf(band.y,point.x+7)
		return {"band":band,"seconds":disc_length()/DISC_SPEED+1.0/60.0}
	if module==THREADBEAM:
		return {"band":Vector2(muzzle.x-BEAM_HALF_WIDTH,muzzle.x+BEAM_HALF_WIDTH),"seconds":BEAM_DURATION} if index==0 and muzzle.y>=0.0 and muzzle.y<bottom else {}
	var rays:=shots(module,index)
	if rays.is_empty() or muzzle.y<0 or muzzle.y>=bottom:return {}
	var band:=Vector2(INF,-INF);var tail:=0.0
	for ray in rays:
		var origin:Vector2=muzzle+ray.offset
		var velocity:Vector2=ray.velocity
		var radius:float=ray.get("radius",RADIUS)
		var parent_end:=origin+velocity.normalized()*float(ray.get("split",0.0))
		if ray.has("split"):
			if parent_end.y>=bottom:return {}
			for child in split_velocities(velocity):
				var t:float=(bottom-parent_end.y)/child.y
				var end:=parent_end+child*t
				band.x=minf(band.x,minf(origin.x,minf(parent_end.x,end.x))-radius)
				band.y=maxf(band.y,maxf(origin.x,maxf(parent_end.x,end.x))+radius)
				tail=maxf(tail,float(ray.split)/velocity.length()+t+1.0/60.0)
		else:
			var elapsed:float=(bottom-origin.y)/velocity.y
			var end:Vector2=origin+velocity*elapsed
			band.x=minf(band.x,minf(origin.x,end.x)-radius)
			band.y=maxf(band.y,maxf(origin.x,end.x)+radius)
			tail=maxf(tail,elapsed)
	return {"band":band,"seconds":tail}
