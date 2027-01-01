extends SceneTree
# Diagnostic only. Inputs are independently verified exact graph bytes.
const Codec:=preload("res://rc/certified_source_graph.gd")
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
func _initialize()->void:call_deferred("measure")
func fail(message:String)->void:printerr("C06 ALIAS FAIL ",message);quit(1)
func _hash(value:Variant)->String:return JSON.stringify(value,"",true).sha256_text()
func _serial(env:Dictionary)->Array:
 return [Sig.signature(env.dynamic),Sig.signature(env.density) if not env.density.is_empty() else "",Sig.signature(env.strategy),Sig.signature(env.dynamic.receipts),Sig.signature(env.density.receipts) if not env.density.is_empty() else "",Sig.signature(env.strategy.receipts)]
func _candidate(env:Dictionary,_expected_manifest:String)->Array:
 var dense:bool=not env.density.is_empty()
 var base:Dictionary=env.density if dense else env.dynamic
 if not is_same(env.strategy.get("base"),base):return _serial(env)
 var allow_schema:=OS.has_feature("starfall_rc7_l42_cyclic") and not OS.has_feature("editor")
 var strategy_facts:Dictionary=Sig._facts(env.strategy,allow_schema)
 var density_facts:Dictionary=strategy_facts.base if dense else {}
 var dynamic_facts:Dictionary=Sig._facts(env.dynamic,allow_schema) if dense else strategy_facts.base
 return [_hash(dynamic_facts),_hash(density_facts) if dense else "",_hash(strategy_facts),_hash(dynamic_facts.receipts),_hash(density_facts.receipts) if dense else "",_hash(strategy_facts.receipts)]
func measure()->void:
 var args:=OS.get_cmdline_user_args()
 if args.size()!=2:fail("Expected independently verified manifest JSON and graph root directory");return
 var index:Array=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
 var out:=args[1]
 var root_count:=0
 for row in index:
  var graph:=Codec.new()
  var env:=graph.decode(FileAccess.get_file_as_bytes(out.path_join(String(row.route)).path_join("out").path_join(String(row.file))),String(row.sha256))
  if env.is_empty():fail("Cannot decode exact verified graph");return
  var expected:Array=[row.dynamic_signature,row.density_signature,row.strategy_signature,row.dynamic_receipts,row.density_receipts,row.strategy_receipts]
  if Sig.signature(env)!=row.manifest_signature or _serial(env)!=expected or _candidate(env,row.manifest_signature)!=expected:fail("Exact replay mismatch "+row.root);return
  # The independently derived dense Dynamic source is never substituted
  # with its content-related density.base. A different but equal base must
  # use the serial path and still produce the exact current hashes.
  var distinct:=env.duplicate()
  distinct.strategy=env.strategy.duplicate()
  distinct.strategy.base=env.strategy.base.duplicate()
  if is_same(distinct.strategy.base,env.strategy.base) or _candidate(distinct,row.manifest_signature)!=_serial(distinct):fail("Distinct base fallback");return
  distinct.strategy.base.total_q=int(distinct.strategy.base.total_q)+1
  if _candidate(distinct,row.manifest_signature)!=_serial(distinct) or _serial(distinct)==expected:fail("Distinct altered base fallback");return
  if not env.density.is_empty():
   var changed:=env.duplicate()
   changed.dynamic=env.dynamic.duplicate()
   changed.dynamic.total_q=int(changed.dynamic.total_q)+1
   if _candidate(changed,row.manifest_signature)!=_serial(changed) or _serial(changed)==expected:fail("Independently derived dense Dynamic source");return
  var arms:Array=[]
  for arm:int in [0,1,1,0]:
   var start:=Time.get_ticks_usec()
   var actual:Array=_serial(env) if arm==0 else _candidate(env,row.manifest_signature)
   arms.append(Time.get_ticks_usec()-start)
   if actual!=expected:fail("Timed exact digest mismatch "+row.root);return
  print("C06 ALIAS ROW ",JSON.stringify({"route":row.route,"root":row.root,"mode":row.mode,"source_signature":row.source_signature,"total_q":row.total_q,"hashes":expected,"manifest":row.manifest_signature,"arms_us":arms}))
  root_count+=1
 if root_count!=index.size():fail("Incomplete exact replay");return
 print("C06 ALIAS DONE roots=",root_count," distinct_base_controls=",root_count," failures=0");quit()
