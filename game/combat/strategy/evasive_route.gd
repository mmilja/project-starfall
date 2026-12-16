extends "res://combat/encounters/flight_route.gd"
## Only explicitly compiled finite motion variants use this route class.
## The inherited position_at() remains the one actual movement path.
@export var variant_id: StringName
const TURN_LEAD := 0.25

func local_turn_tell(age: float) -> Dictionary:
	if points.size()<3 or travel_seconds<=0.0 or age<0.0 or age>=travel_seconds:return {}
	var span:=travel_seconds/(points.size()-1)
	var lead:=minf(TURN_LEAD,span/3.0)
	for i in range(1,points.size()-1):
		var beat:=i*span
		if age<beat-lead or age>=beat:continue
		var incoming:Vector2=points[i]-points[i-1]
		var outgoing:Vector2=points[i+1]-points[i]
		if outgoing.is_zero_approx() or (not incoming.is_zero_approx() and incoming.normalized().dot(outgoing.normalized())>.95):continue
		return {"variant":variant_id,"junction":i,"beat":beat,"anchor":position_at(age),"direction":outgoing.normalized()}
	return {}
