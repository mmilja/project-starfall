extends "res://combat/sortie.gd"

const WARNING := 1.0
const INTERVAL := 3.0
const CUE := Color("#ffe3a0")

var upcoming := GravityCurve.new(false)
var launch_at := WARNING


func retry() -> void:
	super()
	upcoming = GravityCurve.new(false)
	launch_at = WARNING


func _physics_process(delta: float) -> void:
	super(delta)
	if run.lives > 0 and run.elapsed_time + RunState.TIME_EPSILON >= launch_at:
		var bolt := HostileBolt.new(upcoming.position_at(0), Vector2.ZERO, BOLT_RADIUS, true)
		bolt.curve = upcoming
		_bolts.append(bolt)
		upcoming = GravityCurve.new(not upcoming.mirrored)
		launch_at += INTERVAL


func _draw() -> void:
	super()
	if run.lives <= 0 or launch_at - run.elapsed_time > WARNING:
		return
	var points := upcoming.preview()
	draw_polyline(points, CUE, 2.0, true)
	var lane := points[-1]
	draw_line(lane + Vector2(-16, -10), lane, CUE, 4.0, true)
	draw_line(lane, lane + Vector2(16, -10), CUE, 4.0, true)
	draw_line(lane + Vector2(-16, 5), lane + Vector2(16, 5), CUE, 4.0, true)
