extends RefCounted
## One finite symmetric fan from a fixed endpoint after an asymmetric
## craft crosses into view. This is a different decision from Wraith sweep.
const WARNING:=.85
const SPEED:=400.0
const RADIUS:=5.0
const SPREAD:=PI/15.0 # 12 degrees

static func directions()->Array[Vector2]:
	return [Vector2.DOWN.rotated(-SPREAD),Vector2.DOWN,Vector2.DOWN.rotated(SPREAD)]

static func envelope(origin:Vector2,bottom:float)->Dictionary:
	var distance:=maxf(0.0,bottom-origin.y)
	var half:=distance*tan(SPREAD)+RADIUS
	return {"band":Vector2(origin.x-half,origin.x+half),"seconds":distance/(SPEED*cos(SPREAD))}
