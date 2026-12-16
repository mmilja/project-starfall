extends RefCounted

## Finite hostile Threadbeam counterpart. A straight continuous line,
## not a projectile or a permanent lane. Actual time in the live ray
## ramps; leaving the ray immediately drops the accumulated contact.
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Threat:=preload("res://combat/threat_source.gd")
const Vanguard:=preload("res://prototype/vanguard.gd")
var source:Threat
var serial:int
var age:=0.0
var grip:=0.0
var spent:=false
var breaks:=0

func _init(origin:Threat,identity:int)->void:
	source=origin;serial=identity

func advance(delta:float,from:Vector2,to:Vector2)->Dictionary:
	var travel:=minf(delta,maxf(0.0,Demo.BEAM_DURATION-age))
	if travel<=0:return {"fraction":-1.0,"finished":true}
	# Ship moves on Classic's horizontal line. Clip the last partial
	# active step so no contact after the exact finite expiry can count.
	var end:=from.lerp(to,travel/delta)
	var x:=source.launch_anchor.x
	var half:=Demo.BEAM_HALF_WIDTH+Vanguard.CONTACT_RADIUS
	var a:=from.x;var b:=end.x
	var start_fraction:=0.0;var end_fraction:=0.0
	if is_equal_approx(a,b):
		if absf(a-x)<=half:end_fraction=1.0
	else:
		var enter:float=(x-half-a)/(b-a);var exit:float=(x+half-a)/(b-a)
		start_fraction=clampf(minf(enter,exit),0.0,1.0)
		end_fraction=clampf(maxf(enter,exit),0.0,1.0)
	var contact:=maxf(0.0,end_fraction-start_fraction)*travel
	var hit:=-1.0
	if start_fraction>0.0 or contact<=0.0:
		if grip>0.0:breaks+=1
		grip=0.0
	if contact>0.0:
		var before:=grip
		grip=minf(Demo.BEAM_RAMP,grip+contact)
		if not spent and before<Demo.BEAM_RAMP and grip>=Demo.BEAM_RAMP-.000001:
			hit=clampf((start_fraction*travel+Demo.BEAM_RAMP-before)/delta,0.0,1.0)
			spent=true
	if end_fraction<1.0:
		if grip>0.0:breaks+=1
		grip=0.0
	age+=travel
	return {"fraction":hit,"finished":age>=Demo.BEAM_DURATION-.000001}
