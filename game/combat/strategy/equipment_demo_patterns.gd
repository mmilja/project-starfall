extends RefCounted

## Actual hostile counterparts of the stock primary signatures. The
## player and hostile scales differ, but the stock shape is retained.
## This table is shared by the muzzle, warning, legality and pricing.
const SPREADER:=&"plasma_spreader"
const CROSSLINE:=&"crossline_cannon"
const SPEED:=440.0
const RADIUS:=5.0
const WARNING:=0.6

static func count(module:StringName)->int:
	return 1 if module==SPREADER else (2 if module==CROSSLINE else 0)

static func interval(module:StringName)->float:
	return 4.8 if module==SPREADER else 2.4

static func shots(module:StringName,index:int)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	if index<0 or index>=count(module):return result
	if module==SPREADER:
		for lane in [-1,0,1]:
			result.append({"offset":Vector2(10.0*lane,0),"velocity":Vector2.DOWN.rotated(deg_to_rad(-12.0*lane))*SPEED*.6})
	elif module==CROSSLINE:
		var side:=1 if index==0 else -1
		result.append({"offset":Vector2(6.0*side,0),"velocity":Vector2.DOWN.rotated(deg_to_rad(-9.0*side))*SPEED})
	return result

static func final_commit(module:StringName,first:float)->float:
	return first+float(count(module)-1)*interval(module)

# All rays occupy one same-source danger channel; reserve a conservative
# band over the whole flight, not merely the muzzle or the ship line.
static func envelope(module:StringName,index:int,muzzle:Vector2,bottom:float)->Dictionary:
	var rays:=shots(module,index)
	if rays.is_empty() or muzzle.y<0 or muzzle.y>=bottom:return {}
	var band:=Vector2(INF,-INF);var tail:=0.0
	for ray in rays:
		var origin:Vector2=muzzle+ray.offset
		var velocity:Vector2=ray.velocity
		var elapsed:float=(bottom-origin.y)/velocity.y
		var end:Vector2=origin+velocity*elapsed
		band.x=minf(band.x,minf(origin.x,end.x)-RADIUS)
		band.y=maxf(band.y,maxf(origin.x,end.x)+RADIUS)
		tail=maxf(tail,elapsed)
	return {"band":band,"seconds":tail}
