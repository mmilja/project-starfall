extends RefCounted

## Actual hostile counterpart of the player's stock stationary anchor
## and the stock outward/return disc. Source and contact remain physical.
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Threat:=preload("res://combat/threat_source.gd")
const Anchor:=preload("res://combat/anchor_line.gd")
const Vanguard:=preload("res://prototype/vanguard.gd")
const DISC_RADIUS:=7.0

var module:StringName
var source:Threat
var serial:int
var anchor:Anchor
var route:=PackedVector2Array()
var position:Vector2
var next:=1
var traveled:=0.0
var spent:=false
var witnessed:=false

func _init(kind:StringName,origin:Threat,identity:int)->void:
	module=kind;source=origin;serial=identity;position=source.launch_anchor
	if module==Demo.ANCHOR:anchor=Anchor.new(position,Vector2.DOWN,source.committed_at)
	elif module==Demo.SWEEP:route=Demo.disc_route(position)

func advance(delta:float,from:Vector2,to:Vector2,now:float)->Dictionary:
	var hit:=-1.0;var proof:=false;var finished:=false
	if module==Demo.ANCHOR:
		if not witnessed and now>=anchor.arms_at:
			witnessed=true;proof=true
		if not spent:
			hit=anchor.entry_fraction(from,to,Vanguard.CONTACT_RADIUS,now-delta,now)
			if hit>=0.0:spent=true
		finished=spent or now>=anchor.expires_at
	else:
		var distance:=Demo.DISC_SPEED*delta
		var remaining:=distance
		while remaining>.000001 and next<route.size():
			var target:=route[next]
			var leg:=position.distance_to(target)
			var step:=minf(remaining,leg)
			var end:=position.move_toward(target,step)
			var t0:=1.0-remaining/distance
			remaining-=step
			var t1:=1.0-remaining/distance
			if not spent:
				var p:=position-from.lerp(to,t0)
				var q:=end-from.lerp(to,t1)
				var radius:=DISC_RADIUS+Vanguard.CONTACT_RADIUS
				var fraction:=0.0 if p.length_squared()<=radius*radius else Geometry2D.segment_intersects_circle(p,q,Vector2.ZERO,radius)
				if fraction>=0.0:
					spent=true;hit=lerpf(t0,t1,fraction)
			position=end;traveled+=step
			if step>=leg-.000001:next+=1
		finished=next>=route.size()
		if finished and not witnessed:witnessed=true;proof=true
	return {"fraction":hit,"proof":proof,"finished":finished}
