extends RefCounted
## Testing-only FIFO: every already-computed command is executed exactly
## delay_ticks simulation frames later. No changes to the decision algorithm,
## game rules, seed streams, steering speed, or physical collision.
var delay_ticks: int
var pending: Array[Dictionary] = []
var submitted := 0
var applied := 0
var first_applied_tick := -1
var min_delay := -1
var max_delay := -1
var violations := 0

func _init(ticks: int) -> void:
	delay_ticks = ticks

func step(tick: int, target: float, fire: bool, secondary: bool) -> Dictionary:
	if tick != submitted:
		violations += 1
	pending.append({"decided":tick,"target":target,"fire":fire,"secondary":secondary})
	submitted += 1
	if tick < delay_ticks:
		return {}
	var command: Dictionary = pending.pop_front()
	var elapsed: int = tick - int(command.decided)
	if elapsed != delay_ticks:
		violations += 1
	if first_applied_tick < 0:
		first_applied_tick = tick
	min_delay = elapsed if min_delay < 0 else mini(min_delay, elapsed)
	max_delay = maxi(max_delay, elapsed)
	applied += 1
	return command

func evidence() -> Dictionary:
	return {"delay_ticks":delay_ticks,"submitted":submitted,"applied":applied,
		"first_applied_tick":first_applied_tick,"min_delay":min_delay,
		"max_delay":max_delay,"pending":pending.size(),"violations":violations}

func check_contract() -> bool:
	for ticks in [9,18]:
		var buffer = get_script().new(ticks)
		for tick in range(60):
			var command: Dictionary = buffer.step(tick,float(tick),tick%2==0,tick%7==0)
			if tick < ticks:
				if not command.is_empty():return false
			else:
				var prior: int = tick - ticks
				if command.decided!=prior or command.target!=float(prior) or command.fire!=(prior%2==0) or command.secondary!=(prior%7==0):return false
		var audit: Dictionary = buffer.evidence()
		if audit.violations!=0 or audit.applied!=60-ticks or audit.first_applied_tick!=ticks or audit.min_delay!=ticks or audit.max_delay!=ticks or audit.pending!=ticks:return false
	return true
