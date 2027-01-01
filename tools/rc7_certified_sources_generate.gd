extends SceneTree
## Mandatory exact-source artifact generator. No session/scene/banking use.
## Independent derivation and full verification occur on both original and
## round-tripped graphs, one shard per route, with actual cross-source aliases.
const Codec:=preload("res://rc/certified_source_graph.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Bank:=preload("res://rc/rc7_cyclic_seed_bank.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Field:=preload("res://combat/combat_field.gd")
var res_ids:Dictionary={}
var container_buckets:Dictionary={}
var container_count:=0
var paths:Dictionary={}
var external:Dictionary={}
var freezes:Dictionary={}
var types:Dictionary={}
func _initialize()->void:call_deferred("measure")
func fail(why:String)->void:printerr("CERTIFIED FAIL ",why);quit(1)
func ms(t:int)->float:return (Time.get_ticks_usec()-t)/1000.0
func crawl(v:Variant,path:String)->void:
 if v is Resource:
  var id:int=v.get_instance_id()
  if res_ids.has(id):paths[path]=res_ids[id];return
  res_ids[id]=path;paths[path]=path
  if v.resource_path.begins_with("res://"):external[path]=v.resource_path
  if v.get_script()==null:return
  for property in v.get_property_list():
   if int(property.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE:crawl(v.get(property.name),path+"/"+String(property.name))
 elif v is Dictionary or v is Array:
  freezes[path]=v.is_read_only()
  if v is Array:types[path]=[v.get_typed_builtin(),String(v.get_typed_class_name()),v.get_typed_script().resource_path if v.get_typed_script()!=null else ""]
  else:types[path]=[v.get_typed_key_builtin(),String(v.get_typed_key_class_name()),v.get_typed_key_script().resource_path if v.get_typed_key_script()!=null else "",v.get_typed_value_builtin(),String(v.get_typed_value_class_name()),v.get_typed_value_script().resource_path if v.get_typed_value_script()!=null else ""]
  var bucket_key:=Vector2i(typeof(v),v.size())
  var bucket:Array=container_buckets.get(bucket_key,[])
  for row in bucket:
   if is_same(row[0],v):paths[path]=row[1];return
  bucket.append([v,path]);container_buckets[bucket_key]=bucket;container_count+=1;paths[path]=path
  if v is Dictionary:
   var keys:Array=v.keys();keys.sort_custom(func(a,b):return var_to_str(a)<var_to_str(b))
   for key in keys:crawl(v[key],path+"/"+var_to_str(key))
  else:
   for i in v.size():crawl(v[i],path+"/"+str(i))
func topology(value:Dictionary)->Dictionary:
 res_ids={};container_buckets={};container_count=0;paths={};external={};freezes={};types={}
 crawl(value,"root")
 var r={"aliases":paths,"external":external,"freeze":freezes,"types":types,"resource_count":res_ids.size(),"container_count":container_count}
 res_ids={};container_buckets={};container_count=0;paths={};external={};freezes={};types={}
 return r
func checked(env:Dictionary,seed:Dictionary,row:Dictionary)->bool:
 if not env.is_read_only() or not env.has_all(["dynamic","density","strategy"]) or not Dynamic.verify(env.dynamic):return false
 var dense:bool=seed.director in [Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]
 var base:Dictionary=env.density if dense else env.dynamic
 if dense:
  if not Density.verify(base) or is_same(base.base,env.dynamic) or base.base.receipts!=env.dynamic.receipts:return false
 elif not env.density.is_empty():return false
 if not Recipe.verify(env.strategy,base,seed) or env.strategy.source_signature!=row.source_signature or env.strategy.total_q!=int(row.total_q):return false
 for manifest in [env.dynamic,base,env.strategy]:
  if not Catalog.new(manifest.encounter,Field.CLASSIC).errors.is_empty():return false
 return true
# The runtime's optimized plain-resource snapshots must produce byte-for-
# byte identical sorted canonical facts, even when the editor running this
# independent package generator normally takes the generic reference path.
func leaf_parity(graph:Dictionary)->bool:
 return JSON.stringify(Sig._facts(graph,true),"",true)==JSON.stringify(Sig._facts(graph,false),"",true)
func measure()->void:
 if not Scope.cyclic_active() or OS.get_environment("RC7_CERTIFIED_GENERATOR")!="isolated-exact-build":fail("Expected isolated generator");return
 var args:=OS.get_cmdline_user_args()
 if args.size()!=2 or not Dynamic.NormalRecipes.has(args[0]):fail("Expected route and output directory");return
 var route:String=args[0];var out:String=args[1]
 var count:=0
 var profile_detail:=OS.get_environment("STARFALL_CERT_PHASE_TIMINGS")=="1"
 for row in Bank.rows():
  if row.route!=route:continue
  var t:=Time.get_ticks_usec()
  var point:=t
  var details:Dictionary={}
  var seed:=Seed.derive(row.root,StringName(row.director))
  var expert:bool=seed.director in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN]
  var dense:bool=seed.director in [Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]
  var enemy:="%016x"%seed.enemy
  if profile_detail:details["seed_setup_ms"]=ms(point);point=Time.get_ticks_usec()
  var dynamic:=Dynamic.compile(route,enemy,"r38_expert" if expert else Dynamic.NormalRecipes[route],false,false,20)
  if not dynamic.get("ok",false):fail("Dynamic "+row.root);return
  if profile_detail:details["dynamic_compile_ms"]=ms(point);point=Time.get_ticks_usec()
  var density:=Density.compile(route,enemy,expert,expert,false,false,20) if dense else {}
  if dense and not density.get("ok",false):fail("Density "+row.root);return
  if profile_detail:details["density_compile_ms"]=ms(point);point=Time.get_ticks_usec()
  var strategy:=Recipe.compile(density if dense else dynamic,seed)
  if not strategy.get("ok",false):fail("Strategy "+row.root);return
  if profile_detail:details["strategy_compile_ms"]=ms(point);point=Time.get_ticks_usec()
  var envelope:={"dynamic":dynamic,"density":density,"strategy":strategy};envelope.make_read_only()
  if not checked(envelope,seed,row):fail("Independent source verification "+row.root);return
  if profile_detail:details["original_checked_ms"]=ms(point);point=Time.get_ticks_usec()
  if not leaf_parity(envelope):fail("Original static leaf facts "+row.root);return
  if profile_detail:details["original_leaf_ms"]=ms(point);point=Time.get_ticks_usec()
  var proof_ms:=ms(t);t=Time.get_ticks_usec()
  var graph:=Codec.new();var bytes:=graph.encode(envelope)
  if bytes.is_empty():fail("Encode "+row.root+": "+graph.error);return
  var encode_ms:=ms(t);var digest:=Codec._digest(bytes)
  graph=null;t=Time.get_ticks_usec()
  var loader:=Codec.new();var decoded:=loader.decode(bytes,digest)
  if decoded.is_empty():fail("Decode "+row.root+": "+loader.error);return
  loader=null
  var decode_ms:=ms(t);t=Time.get_ticks_usec()
  if profile_detail:point=Time.get_ticks_usec()
  var manifest_signature:=Sig.signature(envelope)
  var topology_before:=topology(envelope);var topology_after:=topology(decoded)
  if profile_detail:details["decoded_signature_topology_ms"]=ms(point);point=Time.get_ticks_usec()
  if Sig.signature(decoded)!=manifest_signature or topology_before!=topology_after or not checked(decoded,seed,row):fail("Independent decoded graph proof "+row.root);return
  if profile_detail:details["decoded_checked_ms"]=ms(point);point=Time.get_ticks_usec()
  if not leaf_parity(decoded):fail("Decoded static leaf facts "+row.root);return
  if profile_detail:details["decoded_leaf_ms"]=ms(point);point=Time.get_ticks_usec()
  # Re-encode decoded canonical graph, checking byte determinism in addition
  # to exact aliases, types, freezes and independent source signatures.
  var reencode:=Codec.new();var rebuilt:=reencode.encode(decoded)
  if rebuilt!=bytes:fail("Noncanonical graph encoding "+row.root+": "+reencode.error);return
  if profile_detail:details["reencode_ms"]=ms(point);point=Time.get_ticks_usec()
  var decoded_proof_ms:=ms(t)
  var file_name:String=route+"-"+row.root+".cgraph"
  var file:=FileAccess.open(out.path_join(file_name),FileAccess.WRITE)
  if file==null:fail("Artifact write");return
  file.store_buffer(bytes);file.close()
  var index_row:={"route":route,"director":String(seed.director),"root":seed.root,"enemy":str(seed.enemy),"loot":str(seed.loot),"recipe":dynamic.recipe,"mode":strategy.mode,"file":file_name,"codec":Codec.VERSION,"bytes":bytes.size(),"sha256":digest,"manifest_signature":manifest_signature,"dynamic_signature":Sig.signature(dynamic),"density_signature":Sig.signature(density) if dense else "","strategy_signature":Sig.signature(strategy),"dynamic_receipts":Sig.signature(dynamic.receipts),"density_receipts":Sig.signature(density.receipts) if dense else "","strategy_receipts":Sig.signature(strategy.receipts),"source_signature":strategy.source_signature,"total_q":strategy.total_q,"topology_signature":JSON.stringify(topology_before).sha256_text(),"alias_witnesses":topology_before.aliases.size(),"external_witnesses":topology_before.external.size()}
  count+=1
  print("CERTIFIED ROW ",JSON.stringify(index_row))
  print("CERTIFIED TIME ",JSON.stringify({"route":route,"root":seed.root,"proof_ms":proof_ms,"encode_ms":encode_ms,"decode_ms":decode_ms,"decoded_proof_ms":decoded_proof_ms}))
  if profile_detail:print("CERTIFIED PHASES ",JSON.stringify({"route":route,"root":seed.root,"phases_ms":details}))
  graph=null;loader=null;reencode=null
 print("CERTIFIED DONE ",route," count=",count)
 quit(int(count!=8))
