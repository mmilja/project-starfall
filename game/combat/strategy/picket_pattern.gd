extends RefCounted
## Fictional arcade Picket: one slow, bounded aim shot. The committed
## origin and direction are frozen at the visible tell, never retargeted.
const WARNING:=0.75
const SPEED:=360.0
const RADIUS:=5.0
const MAX_SLOPE:=0.10

static func direction(origin:Vector2, target:Vector2)->Vector2:
	return Vector2(clampf((target.x-origin.x)/maxf(1.0,target.y-origin.y),-MAX_SLOPE,MAX_SLOPE),1.0).normalized()

static func envelope(origin:Vector2,bottom:float)->Dictionary:
	# Conservatively covers EVERY possible aim branch, not only sampled
	# player positions. A single physical channel with the entire ray tail.
	var distance:=maxf(0.0,bottom-origin.y)
	var half:=distance*MAX_SLOPE+RADIUS
	return {"band":Vector2(origin.x-half,origin.x+half),"seconds":distance*sqrt(1.0+MAX_SLOPE*MAX_SLOPE)/SPEED}
