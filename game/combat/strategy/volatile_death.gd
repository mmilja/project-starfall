extends RefCounted
## Explicit fictional arcade hazard source slots. No active campaign caller
## until source reserve admission. The existing bolt physics owns travel.
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Director:=preload("res://combat/wave_director.gd")
const Field:=preload("res://combat/combat_field.gd")
const Ship:=preload("res://prototype/vanguard.gd")
const Flight:=preload("res://prototype/flight_path.gd")
const Sortie:=preload("res://combat/sortie.gd")
const Plan:=preload("res://combat/strategy/class_action_plan.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")

const FUSE_SECONDS:=0.75
const REACTION_SECONDS:=0.25
const FAN_SLOPE:=0.18
const MAX_PENDING:=1
const ROLES:=[Enemy.Behavior.TARGET,Enemy.Behavior.MINE_LAYER,Enemy.Behavior.BASTION]

var valid:=false
var _selected:={}
var pending:Array[Dictionary]=[]
var _armed:={}
var _wave:StringName
var _tail_active:Callable

# Conservative all-position bound for a finite piecewise source path. The
# projectile fan is fixed and its original Core contact geometry unchanged.
# Reject sources with no reachable fixed opposite safe edge; never choose
# or suppress a live burst based on where the player is.
static func certify(route:FlightRoute,radius:float)->Dictionary:
	if route==null or route.points.size()<2 or not route.exits_on_completion or route.travel_seconds<=0.0 or not is_finite(route.travel_seconds) or route.travel_seconds>Plan.MAX_TICKS/60.0 or radius<=0.0 or not is_finite(radius):
		return {}
	var min_x:=INF;var max_x:=-INF;var min_y:=INF;var max_y:=-INF
	for p in route.points:
		if not p.is_finite() or not Field.CLASSIC.grow(64.0).has_point(p):return {}
		min_x=minf(min_x,p.x);max_x=maxf(max_x,p.x);min_y=minf(min_y,p.y);max_y=maxf(max_y,p.y)
	var hit_radius:=Ship.CONTACT_RADIUS+Sortie.BOLT_RADIUS
	var ship_y:=Field.SHIP_Y_OFFSET
	# Old source contact geometry plus a conservative finite fan envelope
	# through the entire player collision band. No launch inside that band.
	if max_y+hit_radius>=ship_y:return {}
	var span_y:=ship_y+hit_radius-min_y
	var impact_band:=Vector2(min_x-FAN_SLOPE*span_y-hit_radius,max_x+FAN_SLOPE*span_y+hit_radius)
	var left:=Field.EDGE_INSET;var right:=Field.CLASSIC.end.x-Field.EDGE_INSET
	var safe_x:=-1.0
	if impact_band.y<right: safe_x=right
	elif impact_band.x>left: safe_x=left
	if safe_x<0.0:return {}
	var min_contact_seconds:=FUSE_SECONDS+(ship_y-hit_radius-max_y)/Sortie.BOLT_SPEED
	var starter_speed:=Flight.HALF_WIDTH/Ship.CENTER_TO_FLANK_SECONDS
	var crossing_seconds:=(right-left)/starter_speed+REACTION_SECONDS
	if min_contact_seconds<crossing_seconds:return {}
	return {"impact_band":impact_band,"safe_x":safe_x,"earliest_contact":min_contact_seconds,"crossing_seconds":crossing_seconds,"source_y_max":max_y,"source_x":Vector2(min_x,max_x),"fuse":FUSE_SECONDS}

func _init(source:CombatEncounter,selected:Dictionary,tail_active:Callable)->void:
	if source==null or selected.is_empty() or not tail_active.is_valid():return
	_tail_active=tail_active
	var catalog:=Catalog.new(source)
	if not catalog.errors.is_empty():return
	for wave_id in selected:
		var matches:=source.waves.filter(func(w):return w.id==wave_id)
		if matches.size()!=1 or not selected[wave_id] is Array or selected[wave_id].size()!=MAX_PENDING:return
		var wave:WaveDefinition=matches[0]
		var clear:WaveClear=catalog.clears[wave.clear_id]
		var slots:={}
		for id in selected[wave_id]:
			var actors:=wave.spawns.filter(func(s):return s.id==id)
			if actors.size()!=1 or id in clear.required_carriers or wave.ambushes.any(func(a):return a.spawn_id==id) or wave.groups.any(func(g):return g.coordinator==id or id in g.escorts):return
			var actor:SpawnEvent=actors[0]
			var enemy:EnemyDefinition=catalog.enemies[actor.enemy_id]
			if enemy.behavior not in ROLES or actor.jammed_intent:return
			var route:FlightRoute=catalog.routes[actor.route_id]
			var proof:=certify(route,enemy.radius)
			if proof.is_empty():return
			slots[id]={"spawn":actor,"proof":proof,"route_signature":Pacing.signature(route)}
		_selected[wave.id]=slots
	valid=true

func begin(wave:WaveDefinition)->void:_wave=wave.id

func reset()->void:
	pending.clear();_armed.clear();_wave=&""

func attach(actor:Director.LiveEnemy)->bool:
	var slot:Dictionary=_selected.get(_wave,{}).get(actor.spawn.id,{})
	if slot.is_empty():return true
	if slot.spawn!=actor.spawn or Pacing.signature(actor.route)!=slot.route_signature:return false
	actor.volatile_selected=true
	return true

static func visible_source(actor:Director.LiveEnemy)->bool:
	return actor.visibility>=1.0 and not actor.withdrawing() and Field.CLASSIC.has_point(actor.position)

# Only the accepted lethal hit branch invokes this. Store source metadata
# by value, independent of the removed actor and any actual pickup.
func arm(actor:Director.LiveEnemy,time:float)->Dictionary:
	if not actor.volatile_selected or not visible_source(actor) or actor.health!=0 or _armed.has(actor.serial) or pending.size()>=MAX_PENDING:return {}
	var slot:Dictionary=_selected.get(_wave,{}).get(actor.spawn.id,{})
	if slot.is_empty() or slot.spawn!=actor.spawn or Pacing.signature(actor.route)!=slot.route_signature:return {}
	var proof:Dictionary=slot.proof
	if actor.position.x<proof.source_x.x-0.001 or actor.position.x>proof.source_x.y+0.001 or actor.position.y>proof.source_y_max+0.001:return {}
	var record:={"source":actor.spawn.id,"serial":actor.serial,"wave":_wave,"origin":actor.position,"armed_at":time,"commit_at":time+FUSE_SECONDS}
	record.make_read_only()
	_armed[actor.serial]=true
	pending.append(record)
	return record

func due(time:float)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for i in range(pending.size()-1,-1,-1):
		if time+0.000001>=pending[i].commit_at:
			result.append(pending[i]);pending.remove_at(i)
	return result

func blocks_clear()->bool:return not pending.is_empty() or bool(_tail_active.call())

static func directions()->Array[Vector2]:
	return [Vector2(-FAN_SLOPE,1).normalized(),Vector2.DOWN,Vector2(FAN_SLOPE,1).normalized()]
