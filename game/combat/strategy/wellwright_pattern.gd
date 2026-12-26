extends RefCounted
## Two individually interruptible lens pulses; visible held emitter.
const WARNING:=.85
const INTERVAL:=1.5
const DURATION:=.5
const WIDTH:=24.0
const COUNT:=2

static func lens(center:Vector2,radius:float,index:int)->Vector2:
	return center+Vector2(radius*.75*(-1 if index==0 else 1),radius*.20)

## Keep stock pulse endpoints; interleave additional physical cycles.
static func count(rate:int)->int:
	return (COUNT-1)*rate+1

static func phase(index:int,rate:int)->int:
	return floori(float(index)/float(rate))

static func clock(first:float,index:int,rate:int,interval_scale:=1.0)->float:
	return first+float(index)*INTERVAL*interval_scale/rate
