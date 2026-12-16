extends RefCounted

## Actual hostile counterparts of the stock primary signatures. The
## player and hostile scales differ, but the stock shape is retained.
## This table is shared by the muzzle, warning, legality and pricing.
const SPREADER:=&"plasma_spreader"
const CROSSLINE:=&"crossline_cannon"
const FLARE:=&"flare_cannon"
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
	return 1 if module in [SPREADER,FLARE,WARDEN,THREADBEAM] else (2 if module==CROSSLINE else 0)

static func supports_role(module:StringName,role:int)->bool:
	return (module==WARDEN and role==Enemy.Behavior.BASTION) or (module in [SPREADER,CROSSLINE,FLARE,THREADBEAM] and role==Enemy.Behavior.ROOK)

static func warning(module:StringName)->float:
	return .95 if module in [WARDEN,THREADBEAM] else WARNING

static func interval(module:StringName)->float:
	return 4.8 if module in [SPREADER,WARDEN] else 2.4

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
	elif module==WARDEN:
		result.append({"offset":Vector2.ZERO,"velocity":Vector2.DOWN*HEAVY_SPEED,"radius":HEAVY_RADIUS,"shieldable":false})
	return result

static func split_velocities(parent:Vector2)->Array[Vector2]:
	return [parent.rotated(-SPLIT_ANGLE),parent.rotated(SPLIT_ANGLE)]

static func final_commit(module:StringName,first:float)->float:
	return first+float(count(module)-1)*interval(module)+(SPLIT_DISTANCE/SPEED+1.0/60.0 if module==FLARE else (BEAM_DURATION if module==THREADBEAM else 0.0))

# All rays occupy one same-source danger channel; reserve a conservative
# band over the whole flight, not merely the muzzle or the ship line.
static func envelope(module:StringName,index:int,muzzle:Vector2,bottom:float)->Dictionary:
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
