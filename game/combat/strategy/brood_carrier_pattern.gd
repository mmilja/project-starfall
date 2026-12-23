extends RefCounted
## Fictional carrier bay sockets: match the two recessed physical openings
## on the model, not an arbitrary mid-screen spawn. Order is port/starboard.
static func bay(center:Vector2,radius:float,index:int)->Vector2:
	return center+Vector2((-1.0 if index==0 else 1.0)*radius*.52,radius*.20)
