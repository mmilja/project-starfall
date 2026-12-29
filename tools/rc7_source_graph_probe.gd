extends SceneTree
## Isolated nonbanking feasibility experiment. Run only through the temporary
## profile runner; no reconstructed graph is admitted to a scene or runtime.
const Scope=preload("res://rc/private_scope.gd")
const Bank=preload("res://rc/rc7_cyclic_seed_bank.gd")
const Dynamic=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density=preload("res://combat/pressure/bullet_campaign_library.gd")
const Recipe=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Grammar=preload("res://combat/strategy/strategy_grammar.gd")
const Seed=preload("res://combat/core_attempt_seed.gd")
const Sig=preload("res://combat/pressure/hardening_pacing.gd")
const Catalog=preload("res://combat/encounters/encounter_catalog.gd")
const Field=preload("res://combat/combat_field.gd")
var codec_script:Script
var typ:Dictionary={}
var res_ids:Dictionary={}
var containers:Array=[]
var paths:Dictionary={}
var external:Dictionary={}
var freezes:Dictionary={}
func _initialize():call_deferred("measure")
func ms(t:int)->float:return (Time.get_ticks_usec()-t)/1000.0
func fail(why:String):printerr("ARTIFACT FAIL ",why);quit(1)
func crawl(value:Variant,path:String)->void:
 if value is Resource:
  var id:int=value.get_instance_id()
  if res_ids.has(id):paths[path]=res_ids[id];return
  res_ids[id]=path;paths[path]=path
  if value.resource_path.begins_with("res://"):external[path]=value.resource_path
  if value.get_script()==null:return
  for property in value.get_property_list():
   if (int(property.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE)!=0:crawl(value.get(property.name),path+"/"+String(property.name))
 elif value is Dictionary or value is Array:
  freezes[path]=value.is_read_only()
  if value is Array:typ[path]=[value.get_typed_builtin(),value.get_typed_class_name(),value.get_typed_script().resource_path if value.get_typed_script()!=null else ""]
  else:typ[path]=[value.get_typed_key_builtin(),value.get_typed_key_class_name(),value.get_typed_key_script().resource_path if value.get_typed_key_script()!=null else "",value.get_typed_value_builtin(),value.get_typed_value_class_name(),value.get_typed_value_script().resource_path if value.get_typed_value_script()!=null else ""]
  for row in containers:
   if is_same(row[0],value):paths[path]=row[1];return
  containers.append([value,path]);paths[path]=path
  if value is Dictionary:
   var keys:Array=value.keys();keys.sort_custom(func(a,b):return var_to_str(a)<var_to_str(b))
   for key in keys:crawl(value[key],path+"/"+var_to_str(key))
  else:
   for i in value.size():crawl(value[i],path+"/"+str(i))
func topology(value:Dictionary)->Dictionary:
 res_ids={};containers=[];paths={};external={};freezes={};typ={}
 crawl(value,"root")
 var r={"aliases":paths,"external":external,"freeze":freezes,"types":typ,"resource_count":res_ids.size(),"container_count":containers.size()}
 res_ids={};containers=[];paths={};external={};freezes={};typ={}
 return r
func measure():
 var args:=OS.get_cmdline_user_args()
 if not Scope.cyclic_active() or OS.get_environment("RC7_GRAPH_DIAGNOSTIC")!="generated-disposable" or args.size()!=2 or args[0] not in ["build","load"] or args[1] not in [Seed.NORMAL,Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]:fail("isolated diagnostic arguments required");return
 codec_script=load(OS.get_environment("GRAPH_CODEC"))
 if codec_script==null:fail("diagnostic helper unavailable");return
 var mode:String=args[1]
 var row:Dictionary=Bank.rows().filter(func(x):return x.route=="final_armada" and x.director==mode)[0]
 var name:String="user://"+mode+".res"
 var reference:String="user://rc7-experimental-graph-"+mode+".json"
 name="user://rc7-experimental-graph-"+mode+".res"
 if args[0]=="build":
  var seed:=Seed.derive(row.root,StringName(row.director))
  var expert:bool=seed.director in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN]
  var dense:bool=seed.director in [Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]
  var enemy:="%016x"%seed.enemy
  var t:=Time.get_ticks_usec()
  var base:=Density.compile(row.route,enemy,expert,expert,false,false,20) if dense else Dynamic.compile(row.route,enemy,"r38_expert" if expert else Dynamic.NormalRecipes[row.route],false,false,20)
  if not base.get("ok",false):fail("base");return
  var strategy:=Recipe.compile(base,seed)
  if not strategy.get("ok",false) or strategy.source_signature!=row.source_signature or strategy.total_q!=int(row.total_q):fail("strategy");return
  var compile_ms:=ms(t);t=Time.get_ticks_usec()
  if not Grammar.verify(strategy):fail("independent strategy verify");return
  var verify_ms:=ms(t)
  var topo:=topology(strategy)
  var ref:Dictionary={"signature":Sig.signature(strategy),"source":strategy.source_signature,"root":row.root,"q":strategy.total_q,"receipts":Sig.signature(strategy.receipts),"topology":topo}
  var codec:RefCounted=codec_script.new()
  t=Time.get_ticks_usec();var payload:Resource=codec.pack(strategy);var encode_ms:=ms(t)
  if payload==null:fail(codec.error);return
  t=Time.get_ticks_usec();var err:=ResourceSaver.save(payload,name,ResourceSaver.FLAG_COMPRESS);var save_ms:=ms(t)
  if err!=OK:fail("save error "+str(err));return
  ref.artifact_sha256=FileAccess.get_sha256(name)
  var f:=FileAccess.open(reference,FileAccess.WRITE);f.store_string(JSON.stringify(ref));f.close()
  print("ARTIFACT BUILD ",JSON.stringify({"mode":mode,"compile_ms":compile_ms,"verify_ms":verify_ms,"save_ms":save_ms,"encode_ms":encode_ms,"size":FileAccess.get_file_as_bytes(name).size(),"resources":topo.resource_count,"containers":topo.container_count,"alias_entries":topo.aliases.size(),"externals":topo.external.size()}))
 else:
  var ref:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(reference))
  # Only this runner's freshly generated local graph is read. This hash is
  # not a trust root, release certificate, or supported external file format.
  if ref.get("root")!=row.root or ref.get("source")!=row.source_signature or int(ref.get("q",0))!=int(row.total_q) or FileAccess.get_sha256(name)!=ref.get("artifact_sha256"):fail("generated artifact identity");return
  for i in 2:
   var before:=Performance.get_monitor(Performance.MEMORY_STATIC)
   var t:=Time.get_ticks_usec();var payload:=ResourceLoader.load(name,"Resource",ResourceLoader.CACHE_MODE_IGNORE);var load_ms:=ms(t)
   if payload==null:fail("load");return
   var codec:RefCounted=codec_script.new()
   t=Time.get_ticks_usec();var strategy:Dictionary=codec.unpack(payload);var decode_ms:=ms(t)
   if not codec.error.is_empty():fail(codec.error);return
   codec=null;payload=null
   t=Time.get_ticks_usec();var signature:=Sig.signature(strategy);var signature_ms:=ms(t)
   t=Time.get_ticks_usec();var catalog:=Catalog.new(strategy.encounter,Field.CLASSIC);var current_sig:=Sig.signature(strategy.encounter);var receipt_sig:=Sig.signature(strategy.receipts);var checks_ms:=ms(t)
   var after:=Performance.get_monitor(Performance.MEMORY_STATIC)
   var topo:=topology(strategy)
   var diffs:=0;var examples:Array=[]
   for path in ref.topology.aliases:
    if topo.aliases.get(path)!=ref.topology.aliases[path]:
     diffs+=1
     if examples.size()<5:examples.append([path,ref.topology.aliases[path],topo.aliases.get(path)])
   var freeze_diffs:=0
   for path in ref.topology.freeze:
    if topo.freeze.get(path)!=ref.topology.freeze[path]:freeze_diffs+=1
   var type_diffs:=0
   for path in ref.topology.types:
    var old:Array=ref.topology.types[path]
    var now:Variant=topo.types.get(path)
    var same:bool=now is Array and now.size()==old.size()
    if same:
     for j in old.size():
      if (int(old[j])!=int(now[j]) if j%3==0 else String(old[j])!=String(now[j])):same=false;break
    if not same:type_diffs+=1
   var external_diffs:=0
   for path in ref.topology.external:
    if topo.external.get(path)!=ref.topology.external[path]:external_diffs+=1
   t=Time.get_ticks_usec()
   var independent:bool=Recipe.verify(strategy,strategy.base,Seed.derive(row.root,StringName(row.director)))
   var verify_ms:=ms(t)
   print("ARTIFACT LOAD ",JSON.stringify({"independent_verify":independent,"independent_verify_ms":verify_ms,"mode":mode,"iteration":i,"load_ms":load_ms,"decode_ms":decode_ms,"whole_sig_ms":signature_ms,"catalog_source_receipt_ms":checks_ms,"retained_static_bytes":after-before,"whole_sig_match":signature==ref.signature,"source_sig_match":current_sig==ref.source,"receipt_sig_match":receipt_sig==ref.receipts,"q_match":strategy.total_q==int(ref.q),"catalog_ok":catalog.errors.is_empty(),"alias_entries":topo.aliases.size(),"alias_differences":diffs,"alias_examples":examples,"freeze_differences":freeze_diffs,"type_differences":type_diffs,"external_differences":external_diffs,"original_alias_entries":ref.topology.aliases.size(),"original_external_entries":ref.topology.external.size()}))
   if not independent or signature!=ref.signature or current_sig!=ref.source or receipt_sig!=ref.receipts or strategy.total_q!=int(ref.q) or not catalog.errors.is_empty() or diffs!=0 or freeze_diffs!=0 or type_diffs!=0 or external_diffs!=0 or topo.aliases.size()!=ref.topology.aliases.size() or topo.external.size()!=ref.topology.external.size() or topo.freeze.size()!=ref.topology.freeze.size() or topo.types.size()!=ref.topology.types.size():fail("round-trip equivalence");return
   catalog=null;strategy={};payload=null
 quit()
