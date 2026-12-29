extends RefCounted
## Exact, nonbanking packet selection. Reuses the production compiler and
## records the actual source identity; never invents or reprices an encounter.
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const MODES:=["Normal","Expert","Bullet Hell","Expert Bullet Hell"]
const DOMAINS:=[Seed.NORMAL,Seed.EXPERT,Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]
const STRESS_MODE:="Bullet Hell ×2"
const MAX_SEED:=999999999

static func attempt_seed(mode:String,number:int)->Dictionary:
	var i:=MODES.find("Bullet Hell" if mode==STRESS_MODE else mode)
	if i<0 or number<1 or number>MAX_SEED:return {}
	return Seed.derive("%032x"%number,DOMAINS[i])

static func eligible(candidate:Dictionary)->Array[Dictionary]:
	var rows:Array[Dictionary]=[]
	if not candidate.get("ok",false) or not candidate.get("lab_seed",false):return rows
	var excluded:={}
	for rule in candidate.get("return_rules",[]):
		excluded[rule.from_wave]=true;excluded[rule.to_wave]=true
	for i in candidate.receipts.size():
		var row:Dictionary=candidate.receipts[i]
		if row.kind=="terminal" or row.debit_q<=0 or excluded.has(row.wave):continue
		rows.append({"index":i,"wave":row.wave,"variant":row.variant,"debit_q":row.debit_q,"start_q":row.start_q,"end_q":row.end_q})
	return rows

static func preview(mode:String,route:String,number:int,pressure_revision:=0)->Dictionary:
	if not Dynamic.NormalRecipes.has(route):return {}
	var seed:=attempt_seed(mode,number)
	if seed.is_empty():return {}
	var expert:=mode in ["Expert","Expert Bullet Hell"]
	var dense:=mode in ["Bullet Hell","Expert Bullet Hell",STRESS_MODE]
	var enemy_seed:="%016x"%seed.enemy
	var setting:=2 if pressure_revision!=0 and mode==STRESS_MODE else 1
	var base:Dictionary=Density.compile(route,enemy_seed,expert,expert,false,false,pressure_revision,setting) if dense else Dynamic.compile(route,enemy_seed,"r38_expert" if expert else Dynamic.NormalRecipes[route],false,false,pressure_revision)
	if not base.get("ok",false):return {}
	var candidate:=Grammar.compile(base,seed,Recipe.rules(route,seed.director),true,Recipe.return_rules(base,seed.director),Recipe.demo_rules(route,seed.director),seed.director==Seed.NORMAL and pressure_revision==0)
	if not candidate.get("ok",false):return {}
	var rows:=eligible(candidate)
	if rows.is_empty():return {}
	var result:={"mode":mode,"route":route,"seed":seed,"signature":candidate.source_signature,"rows":rows}
	if pressure_revision!=0:
		result.pressure_revision=pressure_revision
		result.base_signature=base.base.source_signature if dense else base.source_signature
	return result

static func choose(mode:String,route:String,number:int,wave:StringName,pressure_revision:=0)->Dictionary:
	return choose_preview(preview(mode,route,number,pressure_revision),mode,route,number,wave,pressure_revision)


# A menu already displaying the exact selected preview need not compile it
# again just to copy a row. This is a nonbanking request only: the live
# director still independently recompiles and checks matches() on entry.
static func choose_preview(offer:Dictionary,mode:String,route:String,number:int,wave:StringName,pressure_revision:=0)->Dictionary:
	var expected_seed:=attempt_seed(mode,number)
	if offer.is_empty() or not Dynamic.NormalRecipes.has(route) or expected_seed.is_empty() or offer.get("mode")!=mode or offer.get("route")!=route or offer.get("seed")!=expected_seed or offer.get("pressure_revision",0)!=pressure_revision or offer.get("signature") is not String or offer.signature.length()!=64 or offer.get("rows") is not Array:return {}
	if pressure_revision!=0 and (offer.get("base_signature") is not String or offer.base_signature.length()!=64):return {}
	for row in offer.rows:
		if row is Dictionary and row.get("wave")==wave:
			var spec:={"mode":mode,"route":route,"number":number,"seed":expected_seed,"signature":offer.signature,"row":row.duplicate(true)}
			if pressure_revision!=0:
				spec.pressure_revision=pressure_revision
				spec.base_signature=offer.base_signature
			return spec
	return {}

static func matches(candidate:Dictionary,spec:Dictionary)->bool:
	if spec.is_empty() or not candidate.get("ok",false) or not candidate.get("lab_seed",false) or candidate.get("route")!=spec.get("route") or candidate.get("seed")!=spec.get("seed") or candidate.get("source_signature")!=spec.get("signature"):return false
	var source:Dictionary=candidate.base
	if source.get("pressure_revision",0)!=spec.get("pressure_revision",0):return false
	if spec.get("pressure_revision",0)!=0:
		var expected:int=2 if spec.mode==STRESS_MODE else 1
		if source.get("density_level",1)!=expected:return false
		var actual_parent:String=source.base.source_signature if source.has("mode") else source.source_signature
		if spec.get("base_signature","")!=actual_parent:return false
	var legal:=eligible(candidate)
	if not legal.has(spec.get("row",{})):return false
	var chain:Variant=spec.get("chain_rows",[])
	if not chain is Array:return false
	if chain.is_empty():return true
	# Diagnostic window only: contiguous actual ordinary receipts, no
	# skipped return source, terminal, or synthetic encounter inventory.
	if chain.size()<2 or chain.size()>5 or chain[0]!=spec.row:return false
	for i in chain.size():
		if chain[i] is not Dictionary or not legal.has(chain[i]) or int(chain[i].index)!=int(spec.row.index)+i:return false
	return true
