extends RefCounted
## RC7 fixed flagship durability by authenticated route and mode family.
## Independent of achieved rank, score, input and previous performance.
## Keep authored attack phases, component interruption and physical
## recovery hooks; legacy/historical and direct fixtures retain stock HP.
const ROUTES:=["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]
const NORMAL_SCENES:=["res://combat/warden_encounter.tscn","res://combat/foundry_sentinel.tscn","res://combat/veil_frigate.tscn","res://combat/brood_regent.tscn","res://combat/gravity_custodian.tscn","res://combat/command_bastion.tscn"]
const EXPERT_SCENES:=["res://combat/expert_orbital_command.tscn","res://combat/expert_foundry_overseer.tscn","res://combat/expert_veil_marshal.tscn","res://combat/expert_hive_sovereign.tscn","res://combat/expert_horizon_warden.tscn","res://combat/expert_armada_admiral.tscn"]
const NORMAL_BEFORE:=[[30,8,8,8],[24,6,6],[24,6],[36,4,5],[36,5],[36,3,3,3]]
const EXPERT_BEFORE:=[[32,6,6],[60,7,7],[48,6,6],[44,7,7],[68,7,8],[72,8,8]]
const NORMAL_HP:=[[90,16,16,16],[60,12,12],[100,16],[120,16,16],[64,12],[140,16,16,16]]
const EXPERT_HP:=[[80,10,10],[105,12,12],[90,10,10],[130,12,12],[120,12,12],[132,12,12]]

static func apply(terminal:Node,source:Dictionary)->bool:
	if not source.get("ok",false):return true
	var index:=ROUTES.find(String(source.get("route","")))
	if index<0:return true
	var mode:=String(source.get("mode",""))
	if mode not in ["normal","expert","bullet","expert_bullet"]:return false
	var expert:=mode in ["expert","expert_bullet"]
	if terminal.scene_file_path!=(EXPERT_SCENES if expert else NORMAL_SCENES)[index] or terminal.hp!=(EXPERT_BEFORE if expert else NORMAL_BEFORE)[index]:return false
	terminal.hp=(EXPERT_HP if expert else NORMAL_HP)[index].duplicate()
	# Grammar signs the actual regular-derived source for the private ×2
	# calibration. Expert, ordinary Bullet and every legacy fixture stay 1.
	var mode_source:Dictionary=source.get("base",{})
	terminal.firing_rate_multiplier=2 if mode=="bullet" and mode_source.get("rate_profile",0)==2 else 1
	if mode_source.get("pressure_revision",0)>=9:
		for part in terminal.hp.size():terminal.hp[part]=roundi(terminal.hp[part]*(1.551328215978515625 if mode_source.pressure_revision>=18 else (1.4774554437890625 if mode_source.pressure_revision>=17 else (1.40710042265625 if mode_source.pressure_revision>=16 else (1.340095640625 if mode_source.pressure_revision>=15 else (1.2762815625 if mode_source.pressure_revision>=14 else (1.21550625 if mode_source.pressure_revision>=12 else (1.157625 if mode_source.pressure_revision>=11 else (1.1025 if mode_source.pressure_revision>=10 else 1.05)))))))))
		terminal.firing_interval_scale=.387420489 if mode_source.pressure_revision>=18 and index not in [0,1] else (.43046721 if mode_source.pressure_revision>=17 and index!=0 else (.4782969 if mode_source.pressure_revision>=16 and index!=0 else (.531441 if mode_source.pressure_revision>=15 and index!=0 else (.59049 if mode_source.pressure_revision>=14 and index!=0 else (.6561 if mode_source.pressure_revision>=12 else (.729 if mode_source.pressure_revision>=11 else (.81 if mode_source.pressure_revision>=10 else .9)))))))
	# Destroying Veil's emitter grants more vulnerability than the intact
	# 1.2s shutter, plus shorter covered transit. Preserve a reason to dodge.
	if not expert and index==2:terminal.core_open_after_emitter=2.0
	# Late mobile cores move then settle within the readable opening.
	# Regent must traverse its entire 176px before the intact shutter
	# closes; too-slow motion removed the stationary aim opportunity.
	if not expert and index==3:
		terminal.core_travel_speed=180.0
		terminal.independent_assembly=true
	if not expert and index==4:
		terminal.core_travel_speed=75.0
		terminal.core_open_window=2.6
		terminal.early_open_when_disarmed=true
	return true
