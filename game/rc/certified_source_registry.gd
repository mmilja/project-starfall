extends RefCounted
## Exact-build certified campaign graphs only. This is not a new session or
## banking authority. It supplies detached expectations to existing verifiers
## after authenticating the shipped graph; every live source/candidate/receipt
## check in the verifiers and director remains. No cached Boolean verdict.
const Codec:=preload("res://rc/certified_source_graph.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
const Cache:=preload("res://shared/verification_reference_cache.gd")
const FEATURE:="starfall_rc7_certified_sources"
const ROOT:="res://rc/certified_sources/"
const MAX_INDEX_BYTES:=512*1024
static var _active:Dictionary={}

static func clear(scene:Node)->void:
 if _active.is_empty():return
 var owner:Node=_active.scene.get_ref()
 if not is_instance_valid(owner) or owner==scene:_active={}

static func _engine_identity()->String:
 var v:=Engine.get_version_info()
 return "%d.%d.%d.%s.%s.%s"%[v.major,v.minor,v.patch,v.status,v.build,String(v.hash).left(9)]

static func _read_exact(path:String,max_bytes:int,digest:String)->PackedByteArray:
 if digest.length()!=64:return []
 var file:=FileAccess.open(path,FileAccess.READ)
 if file==null:return []
 var size:=file.get_length()
 if size<=0 or size>max_bytes:return []
 var bytes:=file.get_buffer(size)
 file.close()
 return bytes if bytes.size()==size and Codec._digest(bytes)==digest else PackedByteArray()

static func _index()->Dictionary:
 if not Scope.cyclic_active() or not OS.has_feature(FEATURE):return {}
 var prefix:="starfall_certified/"
 var sha:String=ProjectSettings.get_setting(prefix+"index_sha256","")
 var raw:=_read_exact(ROOT+"index.json",MAX_INDEX_BYTES,sha)
 if raw.is_empty():return {}
 var data:Variant=JSON.parse_string(raw.get_string_from_utf8())
 if not data is Dictionary or data.get("diagnostic_reused_proof",false) or data.get("schema",0)!=1 or data.get("codec",0)!=Codec.VERSION or data.get("pressure_revision",0)!=20 or not data.get("entries") is Array or data.entries.size()!=48:return {}
 for key in ["commit","tree","game_tree","engine","bank_sha256"]:
  if not data.get(key) is String or data[key]!=ProjectSettings.get_setting(prefix+key,""):return {}
 if data.engine!=_engine_identity() or data.bank_sha256!=load("res://rc/rc7_cyclic_seed_bank_data.gd").DATA.sha256_text():return {}
 if FEATURE not in data.get("features",[]) or not String(ProjectSettings.get_setting("application/config/version","")).ends_with(data.commit.left(7)):return {}
 return data

static func _bound(scene:Node,authority:RefCounted,store:Node,attempt:Dictionary)->bool:
 return is_instance_valid(scene) and is_instance_of(scene,load("res://combat/sortie.gd")) and scene.is_inside_tree() and is_instance_valid(store) and authority!=null and (is_instance_of(authority,load("res://profile/normal_campaign_session.gd")) or is_instance_of(authority,load("res://profile/expert_stage_session.gd"))) and scene._core_record_probe_store==store and (scene._normal_campaign==authority or scene._expert_foundation==authority) and not scene.is_private_lab() and Scope.integrated_store(store) and Scope.campaign_pressure(store)==20 and is_same(scene.qualification_attempt(),attempt) and not attempt.is_empty() and attempt.get("route")==scene.sector_id and not Seed.reproduce(attempt.get("seed",{})).is_empty() and Seed.reproduce(attempt.get("seed",{}))==attempt.get("seed",{})

static func _expect(cache:RefCounted,candidate:Dictionary,kind:String)->bool:
 var snapshot:Dictionary=candidate
 if kind=="strategy" and candidate.has("demo_specs"):
  snapshot=candidate.duplicate()
  var specs:Array[Dictionary]=[]
  for spec in candidate.demo_specs:
   var plain:Dictionary=spec.duplicate();plain.erase("reference");specs.append(plain)
  snapshot.demo_specs=specs
 cache.remember(candidate,snapshot,["base","encounter","demo_base"] if kind=="strategy" else ["base","encounter"])
 return not cache.get_reference(candidate).is_empty()

static func prepare(scene:Node,authority:RefCounted,store:Node,attempt:Dictionary,recipe:String)->Dictionary:
 clear(scene)
 if not _bound(scene,authority,store,attempt) or authority.strategy_rules().is_empty():return {}
 var seed:Dictionary=attempt.seed
 var data:=_index()
 if data.is_empty():return {}
 var bank:Resource=load("res://rc/rc7_cyclic_seed_bank.gd")
 var matches:Array=bank.rows().filter(func(r):return r.route==attempt.route and String(r.director)==String(seed.director) and r.root==seed.root)
 var rows:Array=data.entries.filter(func(r):return r is Dictionary and r.get("route")==attempt.route and r.get("director")==String(seed.director) and r.get("root")==seed.root)
 if matches.size()!=1 or rows.size()!=1:return {}
 var expected:Dictionary=rows[0];var bank_row:Dictionary=matches[0]
 if expected.get("codec",0)!=Codec.VERSION or expected.get("recipe")!=recipe or expected.get("enemy")!=str(seed.enemy) or expected.get("loot")!=str(seed.loot) or expected.get("source_signature")!=bank_row.source_signature or expected.get("total_q")!=bank_row.total_q or expected.get("file")!=attempt.route+"-"+seed.root+".cgraph":return {}
 var bytes:=_read_exact(ROOT+expected.file,Codec.MAX_FILE_BYTES,expected.get("sha256",""))
 if bytes.is_empty() or bytes.size()!=int(expected.get("bytes",0)):return {}
 var decoder:=Codec.new();var graph:=decoder.decode(bytes,expected.sha256);decoder=null
 if graph.is_empty() or not graph.is_read_only() or not graph.has_all(["dynamic","density","strategy"]) or graph.size()!=3:return {}
 var dynamic:Dictionary=graph.dynamic;var density:Dictionary=graph.density;var strategy:Dictionary=graph.strategy
 var dense:bool=seed.director in [Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]
 var base:Dictionary=density if dense else dynamic
 if not authority.authorizes_rc2(dynamic,scene) or strategy.get("seed")!=seed or not is_same(strategy.get("base"),base) or strategy.get("route")!=attempt.route or strategy.get("lab_seed",true) or strategy.get("source_signature")!=expected.source_signature or strategy.get("total_q")!=int(expected.total_q) or Sig.signature(graph)!=expected.get("manifest_signature"):return {}
 if dense:
  if density.is_empty() or is_same(density.base,dynamic) or density.base.receipts!=dynamic.receipts:return {}
 elif not density.is_empty():return {}
 var dynamic_refs:=Cache.new();var density_refs:=Cache.new();var strategy_refs:=Cache.new()
 if not _expect(dynamic_refs,dynamic,"dynamic") or (dense and (not _expect(dynamic_refs,density.base,"dynamic") or not _expect(density_refs,density,"density"))) or not _expect(strategy_refs,strategy,"strategy"):return {}
 # Freeze detached expectations and exact original authored-base manifest
 # signatures from the authenticated graph. Original director/recovery
 # admission invokes every existing verifier itself; no duplicate preflight.
 var bases:Array=[{"candidate":dynamic,"signature":Sig.signature(dynamic.base)}]
 if dense:bases.append({"candidate":density.base,"signature":Sig.signature(density.base.base)})
 _active={"scene":weakref(scene),"authority":weakref(authority),"store":weakref(store),"attempt":attempt,"dynamic":dynamic_refs,"density":density_refs,"strategy":strategy_refs,"bases":bases}
 return graph

static func certified_reference(candidate:Dictionary,kind:String)->Dictionary:
 if _active.is_empty() or kind not in ["dynamic","density","strategy"]:return {}
 var scene:Node=_active.scene.get_ref();var authority:RefCounted=_active.authority.get_ref();var store:Node=_active.store.get_ref()
 if not _bound(scene,authority,store,_active.attempt):_active={};return {}
 return _active[kind].get_reference(candidate)

# Exact build independently verified the authored base as part of Dynamic.
# Runtime rechecks the full live base manifest signature, not a Boolean
# approval or source-only hash. If absent/mutated, caller uses the original
# authored base rederivation. Candidate and scene/attempt identities match.
static func certified_base_valid(candidate:Dictionary)->bool:
 if certified_reference(candidate,"dynamic").is_empty():return false
 for row in _active.bases:
  if is_same(row.candidate,candidate):return Sig.signature(candidate.get("base",{}))==row.signature
 return false
