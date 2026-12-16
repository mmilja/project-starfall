extends RefCounted

## Current source qualification, not an ordinary save capability. Route
## additions are deliberate; an unimplemented sector keeps its exact base.
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const VERSION:=1

static func rules(route:String,mode:StringName)->Dictionary:
	if route!="orbital_defense" or mode!=Seed.NORMAL:return {}
	return {
		&"r18_dive_screen":{"kind":&"evasive","early":true},
		&"r18_relay_patrol":{"kind":&"support_control","early":false},
		&"r18_protected_flank":{"kind":&"volatile_target","early":false},
		&"r18_patrol_relief":{"kind":&"commander_sync","early":false},
	}

static func compile(base:Dictionary,seed:Dictionary)->Dictionary:
	var selected:=rules(base.get("route",""),seed.get("director",&""))
	if selected.is_empty():return {}
	return Grammar.compile(base,seed,selected)

static func verify(candidate:Dictionary,base:Dictionary,seed:Dictionary)->bool:
	return not candidate.is_empty() and not candidate.get("lab_seed",true) and is_same(candidate.get("base"),base) and candidate.get("seed")==seed and candidate.get("rules")==rules(base.get("route",""),seed.get("director",&"")) and Grammar.verify(candidate)
