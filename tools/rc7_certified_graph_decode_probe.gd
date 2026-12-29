extends SceneTree
## Local/builder diagnostic: exercise the exact decoder on all generated
## artifacts and confirm the complete independent reference signatures.
## This does not install a live scene, and is not a substitute for generation.
const Codec:=preload("res://rc/certified_source_graph.gd")
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Field:=preload("res://combat/combat_field.gd")
func _initialize()->void:call_deferred("measure")
func measure()->void:
 var args:=OS.get_cmdline_user_args()
 if args.size()!=2 or OS.get_environment("RC7_CERTIFIED_GENERATOR")!="isolated-exact-build":quit(2);return
 var log_path:String=args[0];var out:String=args[1];var count:=0
 for line in FileAccess.get_file_as_string(log_path).split("\n"):
  if not line.begins_with("CERTIFIED ROW "):continue
  var row:Dictionary=JSON.parse_string(line.substr(14))
  var decoder:=Codec.new();var t:=Time.get_ticks_usec()
  var graph:=decoder.decode(FileAccess.get_file_as_bytes(out.path_join(row.file)),row.sha256)
  if graph.is_empty():printerr("DECODE FAIL ",row.root," ",decoder.error);quit(1);return
  decoder=null
  var load_ms:float=(Time.get_ticks_usec()-t)/1000.0;t=Time.get_ticks_usec()
  var ok:bool=Sig.signature(graph)==row.manifest_signature and Sig.signature(graph.dynamic)==row.dynamic_signature and Sig.signature(graph.strategy)==row.strategy_signature and graph.strategy.seed.root==row.root and graph.strategy.source_signature==row.source_signature and graph.strategy.total_q==int(row.total_q) and Catalog.new(graph.strategy.encounter,Field.CLASSIC).errors.is_empty()
  if not graph.density.is_empty():ok=ok and not is_same(graph.dynamic,graph.density.base) and Sig.signature(graph.density)==row.density_signature
  if not ok:printerr("DECODE FAIL signature/alias ",row.root);quit(1);return
  count+=1
  print("DECODE ROOT ",row.root," load_ms=",load_ms," proof_ms=",(Time.get_ticks_usec()-t)/1000.0)
 print("DECODE DONE count=",count)
 quit(int(count!=8))
