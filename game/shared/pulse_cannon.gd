extends RefCounted

signal fired

const ProjectileStream = preload("res://shared/projectile_stream.gd")
const DeepProfiles = preload("res://shared/deep_weapon_profiles.gd")
const ExpertPulse := preload("res://shared/expert_pulse_profile.gd")
const ExtendedPulse := preload("res://shared/extended_pulse_profile.gd")
const ExpertSpreader := preload("res://shared/expert_spreader_profile.gd")
const ExtendedSpreader := preload("res://shared/extended_spreader_profile.gd")
const ExpertWarden := preload("res://shared/expert_warden_profile.gd")
const ExtendedWarden := preload("res://shared/extended_warden_profile.gd")
const ExpertFlare := preload("res://shared/expert_flare_profile.gd")
const ExtendedFlare := preload("res://shared/extended_flare_profile.gd")
const ExpertCrossline := preload("res://shared/expert_crossline_profile.gd")
const ExtendedCrossline := preload("res://shared/extended_crossline_profile.gd")
const Focus := preload("res://shared/focus_lens_profile.gd")
const Vector := preload("res://shared/vector_lens_profile.gd")
const PRIMARY_FIRE := &"primary_fire"
const INTERVAL := 1.0 / 8.0
const FLARE_DISTANCE := 224.0
const FLARE_ANGLE := PI / 12
const FLARE_INTERVALS := [0.25, 0.20, 0.15]
const SPEED := 800.0
const VOLLEY_SPACING := 10.0
const TRAIL_LENGTH := 12.0
const COLOR := Color("8ee3ec")

var module_id := "pulse_cannon"
var fire_action := PRIMARY_FIRE
var damage: int:
	get:
		return 3 if module_id == "warden_plasma_cannon" else 1

var pulses: Array[ProjectileStream.Shot] = []
var next_side := -1
var _cooldown := 0.0
var _wait_for_fire_release := false
var _toggle_mode := false
var _toggle_active := false
var _primary_down := false
var deep_profile_enabled := false
# Existing GF05/GF06 support is intentionally unchanged. Flare needs its
# own explicit fixture opt-in in addition to the snapshot stream flag.
var flare_profile_enabled := false
var warden_profile_enabled := false
var crossline_profile_enabled := false
var own_pattern_width := Callable()
var own_motion_heading := Callable()
var expert_pulse_enabled := false
var extended_rank_profiles := false
var expert_spreader_enabled := false
var expert_warden_enabled := false
var expert_flare_enabled := false
var expert_crossline_enabled := false
var _crossline_streak := 0
var _crossline_followup := ""
var _flare_streak := 0
var _warden_streak := 0
var _wide_reentry_pending := false
var _wide_reentry_last := -4
var _expert_streak := 0
var _profile_index := 0
var _profile_tier := 0
var _profile_pending: Array[Dictionary] = []
var _profile_idle := 0.0
var _profile_has_fired := false
var _profile_reentry_armed := false


func reset() -> void:
	pulses.clear()
	next_side = -1
	_cooldown = 0.0
	_profile_index = 0
	_expert_streak = 0
	_warden_streak = 0
	_flare_streak = 0
	_crossline_streak = 0
	_crossline_followup = ""
	_wide_reentry_pending = false
	_wide_reentry_last = -4
	_profile_tier = 0
	_profile_pending.clear()
	_profile_idle = 0.0
	_profile_has_fired = false
	_profile_reentry_armed = false


func set_fire_mode(mode: String) -> void:
	_toggle_mode = mode == "Toggle"
	require_fresh_fire()


func toggle_mode_enabled() -> bool:
	return _toggle_mode


# Settings rebuild logical action state; the physically held button may
# not have been released. Consult both before accepting a new edge.
static func action_physically_held(action: StringName) -> bool:
	if Input.is_action_pressed(action):
		return true
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			if event.physical_keycode != 0 and Input.is_physical_key_pressed(event.physical_keycode):
				return true
			if event.physical_keycode == 0 and event.keycode != 0 and Input.is_key_pressed(event.keycode):
				return true
		elif event is InputEventMouseButton and Input.is_mouse_button_pressed(event.button_index):
			return true
	return false


func _bound_primary_held() -> bool:
	return action_physically_held(fire_action)


func require_fresh_fire() -> void:
	_expert_streak = 0
	_warden_streak = 0
	_flare_streak = 0
	_crossline_streak = 0
	_crossline_followup = ""
	_wide_reentry_pending = false
	if (expert_pulse_enabled and module_id == ExpertPulse.MODULE) or (expert_spreader_enabled and module_id == ExpertSpreader.MODULE) or (expert_warden_enabled and module_id == ExpertWarden.MODULE) or (expert_flare_enabled and module_id == ExpertFlare.MODULE) or (expert_crossline_enabled and module_id == ExpertCrossline.MODULE):
		_profile_has_fired = false
	_profile_pending.clear()
	_profile_reentry_armed = false
	_profile_idle = 0.0
	_wait_for_fire_release = _bound_primary_held()
	_primary_down = _wait_for_fire_release
	_toggle_active = false


# Only an unhandled real press toggles. Release/echo never toggle; overlapping
# bindings are one gesture. Quick down/up between physics ticks still counts.
func observe_primary_input(event: InputEvent) -> void:
	if event.is_action_released(fire_action):
		if not _bound_primary_held():
			_primary_down = false
			_wait_for_fire_release = false
		return
	if _toggle_mode and event.is_action_pressed(fire_action) and not event.is_echo():
		if not _wait_for_fire_release and not _primary_down:
			_toggle_active = not _toggle_active
		_primary_down = true


func fire_held() -> bool:
	var held := Input.is_action_pressed(fire_action)
	if (_wait_for_fire_release or _toggle_mode) and not _bound_primary_held():
		_wait_for_fire_release = false
		_primary_down = false
	if _toggle_mode:
		return _toggle_active and not _wait_for_fire_release
	return held and not _wait_for_fire_release


## Read-only movement witness; no firing cadence or projectile changes.
func firing_recovery_active() -> bool:
	return _cooldown > 0.000001


func feature_label(tier:int)->String:
	if _extended_pulse(tier):return ExtendedPulse.LABELS[tier]
	if _expert_pulse(tier):return ExpertPulse.LABELS[tier]
	if _extended_spreader(tier):return ExtendedSpreader.LABELS[tier]
	if _expert_spreader(tier):return ExpertSpreader.LABELS[tier]
	if _extended_warden(tier):return ExtendedWarden.LABELS[tier]
	if _expert_warden(tier):return ExpertWarden.LABELS[tier]
	if _extended_flare(tier):return ExtendedFlare.LABELS[tier]
	if _expert_flare(tier):return ExpertFlare.LABELS[tier]
	if _extended_crossline(tier):return ExtendedCrossline.LABELS[tier]
	if _expert_crossline(tier):return ExpertCrossline.LABELS[tier]
	return DeepProfiles.feature_label(module_id,tier)


func _extended_pulse(tier:int)->bool:
	return extended_rank_profiles and expert_pulse_enabled and module_id==ExpertPulse.MODULE and ExtendedPulse.supported(tier)


func _expert_pulse(tier:int)->bool:
	return expert_pulse_enabled and module_id==ExpertPulse.MODULE and (ExpertPulse.supported(tier) or _extended_pulse(tier))


func _extended_spreader(tier:int)->bool:
	return extended_rank_profiles and expert_spreader_enabled and module_id==ExpertSpreader.MODULE and ExtendedSpreader.supported(tier)


func _expert_spreader(tier:int)->bool:
	return expert_spreader_enabled and module_id==ExpertSpreader.MODULE and (ExpertSpreader.supported(tier) or _extended_spreader(tier))


func _extended_warden(tier:int)->bool:
	return extended_rank_profiles and expert_warden_enabled and module_id==ExpertWarden.MODULE and ExtendedWarden.supported(tier)


func _expert_warden(tier:int)->bool:
	return expert_warden_enabled and module_id==ExpertWarden.MODULE and (ExpertWarden.supported(tier) or _extended_warden(tier))


func _extended_flare(tier:int)->bool:
	return extended_rank_profiles and expert_flare_enabled and module_id==ExpertFlare.MODULE and ExtendedFlare.supported(tier)


func _expert_flare(tier:int)->bool:
	return expert_flare_enabled and module_id==ExpertFlare.MODULE and (ExpertFlare.supported(tier) or _extended_flare(tier))


func _extended_crossline(tier:int)->bool:
	return extended_rank_profiles and expert_crossline_enabled and module_id==ExpertCrossline.MODULE and ExtendedCrossline.supported(tier)


func _expert_crossline(tier:int)->bool:
	return expert_crossline_enabled and module_id==ExpertCrossline.MODULE and (ExpertCrossline.supported(tier) or _extended_crossline(tier))


func _crossline_row(tier:int,index:int,side:int,reentry:bool,streak:int,followup:String)->Dictionary:
	return ExtendedCrossline.row(tier,index,side,reentry,streak,followup) if _extended_crossline(tier) else ExpertCrossline.row(tier,index,side,reentry,streak,followup)


func _uses_profile_stream() -> bool:
	return deep_profile_enabled and (
		DeepProfiles.supported(module_id)
		or (module_id == DeepProfiles.Flare.MODULE and flare_profile_enabled)
		or (module_id == DeepProfiles.Warden.MODULE and warden_profile_enabled)
		or (module_id == DeepProfiles.Crossline.MODULE and crossline_profile_enabled))


func advance(delta: float, muzzle: Transform2D, bounds: Rect2, hit_test := Callable(), tier := 1, profile_hit_test := Callable()) -> void:
	if _uses_profile_stream():
		if tier != _profile_tier:
			# Unlaunched tail events cancel on rank change; cooldown and
			# already-live shot snapshots survive.
			_profile_pending.clear()
			_profile_index = 0
			_expert_streak = 0
			_warden_streak = 0
			_flare_streak = 0
			_crossline_streak = 0
			_crossline_followup = ""
			_wide_reentry_pending = false
			_wide_reentry_last = -4
			_profile_reentry_armed = false
			_profile_idle = 0.0
			_profile_has_fired = false
			_profile_tier = tier
		if tier <= 3:
			_update_fire_input(delta, muzzle, tier)
		elif tier<=DeepProfiles.MAX_TIER or _expert_pulse(tier) or _expert_spreader(tier) or _expert_warden(tier) or _expert_flare(tier) or _expert_crossline(tier):
			_update_profile_fire(delta,muzzle,tier)
		else:
			# Unsupported upper ranks fail closed, never silently emit a
			# legacy volley or read a nonexistent interval row.
			_profile_pending.clear()
		ProjectileStream.advance_profiled(pulses,delta,bounds,profile_hit_test)
		return
	_update_fire_input(delta, muzzle, tier)
	var speed := SPEED * 0.6 if module_id == "plasma_spreader" else SPEED
	ProjectileStream.advance(pulses, speed * delta, bounds, hit_test)


func _update_profile_fire(delta: float, muzzle: Transform2D, tier: int) -> void:
	var expert := _expert_pulse(tier)
	var expert_spreader := _expert_spreader(tier)
	var expert_warden := _expert_warden(tier)
	var expert_flare := _expert_flare(tier)
	var expert_crossline := _expert_crossline(tier)
	var physical_release := expert or expert_spreader or expert_warden or expert_flare or expert_crossline or DeepProfiles.needs_physical_release(module_id)
	if not fire_held():
		_profile_pending.clear()
		_expert_streak = 0
		_flare_streak = 0
		_crossline_streak = 0
		_crossline_followup = ""
		_wide_reentry_pending = false
		if expert_spreader or expert_warden or expert_flare or expert_crossline:_profile_reentry_armed=false
		# A held Toggle-off press is not a physical release for these
		# explicitly authored ladders. GF05/GF06 rules remain exact.
		if physical_release and _bound_primary_held():
			_profile_idle = 0.0
		else:
			_profile_idle = minf(1.0,_profile_idle + delta)
		# A brief release cannot dodge the next earned heavy commitment
		# and its recovery. Only a genuine re-entry pause resets it.
		if not expert_warden or _profile_idle+0.000001>=ExpertWarden.REENTRY_SECONDS:
			_warden_streak=0
		_cooldown = maxf(0.0,_cooldown - delta)
		return
	var rearm := ExpertPulse.REENTRY_SECONDS if expert else (ExpertSpreader.REENTRY_SECONDS if expert_spreader else DeepProfiles.release_rearm(module_id))
	var idle := _profile_idle + (0.000001 if physical_release else 0.0)
	_profile_reentry_armed = _profile_reentry_armed or (_profile_has_fired and idle >= rearm)
	_profile_idle = 0.0
	var emitted := false
	# Existing scheduled shots are processed first in their authored order.
	var remaining: Array[Dictionary] = []
	for event in _profile_pending:
		event.delay -= delta
		if event.delay <= .000001:
			_emit_profile_shot(event,muzzle,tier)
			emitted = true
		else:
			remaining.append(event)
	_profile_pending = remaining
	if _cooldown <= 0.0:
		_profile_index += 1
		_profile_has_fired = true
		if expert:_expert_streak += 1
		var volley:Array[Dictionary]
		var committed_warden:=false
		var crossline_interval:=ExpertCrossline.INTERVAL
		if _extended_pulse(tier):volley=ExtendedPulse.volley(tier,_profile_index,_profile_reentry_armed,_expert_streak)
		elif expert:volley=ExpertPulse.volley(tier,_profile_index,_profile_reentry_armed,_expert_streak)
		elif expert_spreader:
			# Only a genuine released-and-resumed stream can reserve one
			# next wide volley; an intervening dense volley does not lose it.
			if tier>=15 and _profile_reentry_armed and _profile_index-_wide_reentry_last>=4:_wide_reentry_pending=true
			var wide_reentry:=_wide_reentry_pending and _profile_index%2==1
			volley=ExtendedSpreader.volley(tier,_profile_index,_profile_reentry_armed,wide_reentry) if _extended_spreader(tier) else ExpertSpreader.volley(tier,_profile_index,_profile_reentry_armed,wide_reentry)
			if wide_reentry:
				_wide_reentry_pending=false
				_wide_reentry_last=_profile_index
		elif expert_warden:
			_warden_streak+=1
			committed_warden=ExtendedWarden.synchronous(tier,_profile_index,_profile_reentry_armed,_warden_streak) if _extended_warden(tier) else ExpertWarden.synchronous(tier,_profile_index,_profile_reentry_armed,_warden_streak)
			volley=ExtendedWarden.volley(tier,_profile_index,_profile_reentry_armed,_warden_streak) if _extended_warden(tier) else ExpertWarden.volley(tier,_profile_index,_profile_reentry_armed,_warden_streak)
			if committed_warden:_warden_streak=0
		elif expert_flare:
			_flare_streak+=1
			volley=ExtendedFlare.volley(tier,_profile_index,_profile_reentry_armed,_flare_streak) if _extended_flare(tier) else ExpertFlare.volley(tier,_profile_index,_profile_reentry_armed,_flare_streak)
			if ExpertFlare.wide_commitment(mini(tier,15),_profile_index,_profile_reentry_armed,_flare_streak):_flare_streak=0
		elif expert_crossline:
			_crossline_streak+=1
			var row:=_crossline_row(tier,_profile_index,next_side,_profile_reentry_armed,_crossline_streak,_crossline_followup)
			volley=[row.event]
			crossline_interval=row.interval
			_crossline_followup=row.followup
			if row.consumed:_crossline_streak=0
		else:volley=DeepProfiles.volley(module_id,tier,_profile_index,_profile_reentry_armed,next_side)
		if expert and ExpertPulse.trained_tail(mini(tier,15),_profile_index,_expert_streak):_expert_streak=0
		for event in volley:
			if event.delay <= 0.0:
				_emit_profile_shot(event,muzzle,tier)
				emitted = true
			else:
				_profile_pending.append(event)
		_profile_reentry_armed = false
		_cooldown += ExtendedPulse.interval(tier) if _extended_pulse(tier) else (ExpertPulse.INTERVAL if expert else ((ExtendedSpreader.interval(tier) if _extended_spreader(tier) else ExpertSpreader.INTERVAL) if expert_spreader else ((ExtendedWarden.interval(tier,committed_warden) if _extended_warden(tier) else (ExpertWarden.COMMITTED_INTERVAL if committed_warden else ExpertWarden.INTERVAL)) if expert_warden else ((ExtendedFlare.interval(tier) if _extended_flare(tier) else ExpertFlare.INTERVAL) if expert_flare else (crossline_interval if expert_crossline else DeepProfiles.interval(module_id,tier))))))
	if emitted:
		fired.emit()
	_cooldown -= delta


func _width() -> float:
	return float(own_pattern_width.call()) if own_pattern_width.is_valid() and Focus.supports(module_id) else 1.0


func motion_heading() -> float:
	return float(own_motion_heading.call()) if own_motion_heading.is_valid() and Vector.supports(module_id) else 0.0


## The bias indicator points along the actual next single-lane heading;
## other guns show the centre of their existing shot pattern.
func expert_crossline_preview(tier:int)->Dictionary:
	if not _expert_crossline(tier) or not _uses_profile_stream():return {}
	var same_rank:=_profile_tier==tier
	var index:=_profile_index+1 if same_rank else 1
	var reentry:=same_rank and (_profile_reentry_armed or (_profile_has_fired and _profile_idle+0.000001>=ExpertCrossline.REENTRY_SECONDS))
	var row:=_crossline_row(tier,index,next_side,reentry,_crossline_streak+1 if same_rank else 1,_crossline_followup if same_rank else "")
	var event:Dictionary=row.event
	var factor:=_width()
	var offset:float=event.offset
	var angle:float=event.angle
	if factor!=1.0:
		offset=Focus.offset(module_id,offset,factor)
		angle=Focus.heading(module_id,angle,factor,true)
	return {"side":next_side,"offset":offset,"angle":angle+motion_heading(),"interval":row.interval}


func next_motion_axis(tier: int) -> float:
	var preview:=expert_crossline_preview(tier)
	if not preview.is_empty():return preview.angle
	var bias := motion_heading()
	if module_id != DeepProfiles.Crossline.MODULE:
		return bias
	if tier > 3 and _uses_profile_stream():
		var same_rank := _profile_tier == tier
		var index := _profile_index + 1 if same_rank else 1
		var reentry := same_rank and (_profile_reentry_armed or (_profile_has_fired and _profile_idle + 0.000001 >= DeepProfiles.Crossline.REENTRY_SECONDS))
		var events := DeepProfiles.Crossline.volley(tier, index, reentry, next_side)
		if not events.is_empty():
			return bias + float(events[0].angle)
	return bias + next_side * deg_to_rad(6.0 + 3.0 * clampi(tier, 1, 3))


func _emit_profile_shot(event: Dictionary, muzzle: Transform2D, tier: int) -> void:
	var factor := _width()
	var offset: float = event.offset
	var angle: float = event.angle
	if factor != 1.0:
		offset = Focus.offset(module_id, offset, factor)
		angle = Focus.heading(module_id, angle, factor, true)
	var pulse := ProjectileStream.Shot.new(muzzle * Vector2(offset,0),-muzzle.y.normalized().rotated(angle + motion_heading()))
	pulse.profile_speed = event.speed
	pulse.profile_payload = event.payload
	pulse.profile_range = event.range
	pulse.split_remaining = event.split
	pulse.split_angle = Focus.split(module_id, event.split_angle, factor, true) if factor != 1.0 else float(event.split_angle)
	pulse.profile_pierces = event.pierce
	pulse.launch_tier = tier
	pulses.append(pulse)
	# The fitting listens to fired, after emission: it must indicate the
	# next actual projectile side, not a pending/rejected input or old lane.
	if module_id == DeepProfiles.Crossline.MODULE:
		next_side *= -1


func _update_fire_input(delta: float, muzzle: Transform2D, tier: int) -> void:
	if fire_held():
		if _cooldown <= 0.0:
			var spread := module_id == "plasma_spreader"
			var factor := _width()
			var motion := motion_heading()
			var count := tier + 2 if spread else tier
			if module_id in ["crossline_cannon", "flare_cannon"]:
				count = 1
			for index in range(count):
				var lane := index - (count - 1) * 0.5
				var offset := lane * VOLLEY_SPACING
				if module_id == "warden_plasma_cannon":
					offset *= 0.5
				if factor != 1.0:
					offset = Focus.offset(module_id, offset, factor)
				var origin := muzzle * Vector2(offset, 0.0)
				var direction := -muzzle.y.normalized()
				if module_id == "crossline_cannon":
					origin = muzzle * Vector2(next_side * 6, 0)
					var angle := next_side * deg_to_rad(6.0 + 3.0 * clampi(tier, 1, 3))
					direction = direction.rotated(Focus.heading(module_id, angle, factor) if factor != 1.0 else angle)
					next_side *= -1
				if spread:
					var angle := deg_to_rad(lane * 12.0)
					direction = direction.rotated(Focus.heading(module_id, angle, factor) if factor != 1.0 else angle)
				if motion != 0.0:
					direction = direction.rotated(motion)
				var shot := ProjectileStream.Shot.new(origin, direction)
				if module_id == "flare_cannon":
					shot.split_remaining = FLARE_DISTANCE
					shot.split_angle = Focus.split(module_id, FLARE_ANGLE, factor) if factor != 1.0 else FLARE_ANGLE
				if _uses_profile_stream():
					shot.profile_speed = SPEED * .6 if spread else SPEED
					shot.profile_payload = damage
					shot.profile_range = 1800.0
					shot.launch_tier = tier
				pulses.append(shot)
			fired.emit()
			if module_id == "flare_cannon":
				_cooldown += FLARE_INTERVALS[clampi(tier, 1, 3) - 1]
			else:
				_cooldown += INTERVAL if module_id in ["pulse_cannon", "crossline_cannon"] else INTERVAL * 2.0
		_cooldown -= delta
	else:
		_cooldown = maxf(_cooldown - delta, 0.0)


const PulseVisual := preload("res://art/vanguard/friendly_pulse_visual.gd")

const SpreaderVisual := preload("res://art/vanguard/friendly_spreader_visual.gd")

const WardenVisual := preload("res://art/vanguard/friendly_warden_visual.gd")

const FlareVisual := preload("res://art/vanguard/friendly_flare_visual.gd")

const CrosslineVisual := preload("res://art/vanguard/friendly_crossline_visual.gd")

func draw(canvas: Node2D, visual: Dictionary = {}) -> void:
	var core_art: bool = visual.get("Core threat sources", false) == true
	var reduced: bool = visual.get("Reduced flash", false) == true or visual.get("Gameplay Effects", "Standard") == "Low"
	var high: bool = visual.get("High contrast", false) == true
	for pulse in pulses:
		if core_art and pulse.launch_tier > 0 and module_id == "pulse_cannon":
			PulseVisual.draw_shot(canvas,pulse.position,pulse.direction,pulse.launch_tier,reduced,high)
		elif core_art and pulse.launch_tier > 0 and module_id == "plasma_spreader":
			SpreaderVisual.draw_shot(canvas,pulse.position,pulse.direction,pulse.launch_tier,reduced,high)
		elif core_art and pulse.launch_tier > 0 and module_id == "warden_plasma_cannon":
			WardenVisual.draw_shot(canvas,pulse.position,pulse.direction,pulse.launch_tier,reduced,high)
		elif core_art and pulse.launch_tier > 0 and module_id == "flare_cannon":
			var flare_state := 2 if pulse.drawn_as_fork_child else (1 if pulse.split_remaining >= 0.0 else 0)
			FlareVisual.draw_shot(canvas,pulse.position,pulse.direction,pulse.launch_tier,flare_state,reduced,high)
		elif core_art and pulse.launch_tier > 0 and module_id == "crossline_cannon":
			CrosslineVisual.draw_shot(canvas,pulse.position,pulse.direction,pulse.launch_tier,reduced,high)
		else:
			canvas.draw_line(pulse.position - pulse.direction * TRAIL_LENGTH, pulse.position, COLOR, 3.0, true)
