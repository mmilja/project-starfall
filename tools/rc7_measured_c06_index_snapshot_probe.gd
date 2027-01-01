extends SceneTree
# Diagnostic only. Inputs are independently verified exact graph bytes.
const Codec:=preload("res://rc/certified_source_graph.gd")
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
func _initialize()->void:call_deferred("measure")
func fail(message:String)->void:printerr("C06 SIX FAIL ",message);quit(1)
func _hash(value:Variant)->String:return JSON.stringify(value,"",true).sha256_text()
func _serial(env:Dictionary)->Array:
 return [Sig.signature(env.dynamic),Sig.signature(env.density) if not env.density.is_empty() else "",Sig.signature(env.strategy),Sig.signature(env.dynamic.receipts),Sig.signature(env.density.receipts) if not env.density.is_empty() else "",Sig.signature(env.strategy.receipts)]
func _candidate(env:Dictionary,expected_manifest:String)->Array:
 var allow_schema:=OS.has_feature("starfall_rc7_l42_cyclic") and not OS.has_feature("editor")
 var facts:Dictionary=Sig._facts(env,allow_schema)
 if _hash(facts)!=expected_manifest:return []
 return [_hash(facts.dynamic),_hash(facts.density) if not env.density.is_empty() else "",_hash(facts.strategy),_hash(facts.dynamic.receipts),_hash(facts.density.receipts) if not env.density.is_empty() else "",_hash(facts.strategy.receipts)]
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
  # The manifest hash is intentionally recomputed by the candidate on the
  # fresh snapshot, not borrowed from an earlier verification.
  if not _candidate(env,"0".repeat(64)).is_empty():fail("Wrong manifest accepted");return
  var arms:Array=[]
  for arm:int in [0,1,1,0]:
   var start:=Time.get_ticks_usec()
   var actual:Array=_serial(env) if arm==0 else _candidate(env,row.manifest_signature)
   arms.append(Time.get_ticks_usec()-start)
   if actual!=expected:fail("Timed exact digest mismatch "+row.root);return
  print("C06 SIX ROW ",JSON.stringify({"route":row.route,"root":row.root,"mode":row.mode,"source_signature":row.source_signature,"total_q":row.total_q,"hashes":expected,"manifest":row.manifest_signature,"arms_us":arms}))
  root_count+=1
 if root_count!=index.size():fail("Incomplete exact replay");return
 print("C06 SIX DONE roots=",root_count," manifest_negative_controls=",root_count," failures=0");quit()
