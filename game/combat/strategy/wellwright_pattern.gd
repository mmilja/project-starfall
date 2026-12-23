extends RefCounted
## Two individually interruptible lens pulses; visible held emitter.
const WARNING:=.85
const INTERVAL:=1.5
const DURATION:=.5
const WIDTH:=24.0
const COUNT:=2

static func lens(center:Vector2,radius:float,index:int)->Vector2:
	return center+Vector2(radius*.75*(-1 if index==0 else 1),radius*.20)
