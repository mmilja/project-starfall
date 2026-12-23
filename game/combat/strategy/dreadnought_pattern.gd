extends RefCounted
## Three finite fitted-port volleys: center, wide triple, center.
const WARNING:=.85
const INTERVAL:=2.0
const COUNT:=3
const SPEED:=400.0
const RADIUS:=5.0
const SPREAD:=PI/18.0

static func rays(center:Vector2,radius:float,index:int)->Array[Dictionary]:
	if index!=1:return [{"origin":center+Vector2(0,radius),"direction":Vector2.DOWN}]
	return [
		{"origin":center+Vector2(-radius*.65,radius*.85),"direction":Vector2.DOWN.rotated(SPREAD)},
		{"origin":center+Vector2(0,radius),"direction":Vector2.DOWN},
		{"origin":center+Vector2(radius*.65,radius*.85),"direction":Vector2.DOWN.rotated(-SPREAD)}]

static func envelope(center:Vector2,radius:float,index:int,bottom:float)->Dictionary:
	var band:=Vector2(INF,-INF);var tail:=0.0
	for ray in rays(center,radius,index):
		var origin:Vector2=ray.origin;var direction:Vector2=ray.direction
		var distance:=maxf(0.0,bottom-origin.y)/direction.y
		var end_x:=origin.x+direction.x*distance
		band.x=minf(band.x,minf(origin.x,end_x)-RADIUS)
		band.y=maxf(band.y,maxf(origin.x,end_x)+RADIUS)
		tail=maxf(tail,distance/SPEED)
	return {"band":band,"seconds":tail}
