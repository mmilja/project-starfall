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
		_launch_curve(upcoming)
		upcoming = GravityCurve.new(not upcoming.mirrored)
		launch_at += INTERVAL


func _draw() -> void:
	super()
	if run.lives <= 0 or launch_at - run.elapsed_time > WARNING:
		return
	upcoming.draw_warning(self)
