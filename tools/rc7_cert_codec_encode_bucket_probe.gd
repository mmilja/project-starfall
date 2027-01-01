extends SceneTree
const Codec:=preload("res://rc/certified_source_graph.gd")
func _initialize()->void:call_deferred("measure")
func fail(s:String)->void:
 printerr("ENCODE BUCKET FAIL ",s);quit(1)
func measure()->void:
 var args:=OS.get_cmdline_user_args()
 if args.size()!=2:fail("Expected candidate source and prior certified graph directory");return
 var code:=GDScript.new();code.source_code=FileAccess.get_file_as_string(args[0]);if code.reload()!=OK:fail("Candidate cannot compile");return
 var dir:String=args[1]
 var index:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("index.json")))
 if index.get("entries",[]).size()!=48:fail("Wrong graph scope");return
 # Equal-content distinct containers and shared identity must not collapse.
 var shared:Array=[1,2];var distinct:Array=[1,2]
 var controls:Dictionary={"a":shared,"b":shared,"c":distinct};controls.make_read_only()
 var baseline_control:=Codec.new().encode(controls)
 var candidate=code.new();var candidate_control:PackedByteArray=candidate.encode(controls)
 var recovered:=Codec.new().decode(candidate_control,Codec._digest(candidate_control))
 if candidate_control!=baseline_control or not is_same(recovered.a,recovered.b) or is_same(recovered.a,recovered.c):fail("Distinct/shared control");return
 print("ENCODE BUCKET CONTROL exact=true")
 for row in index.entries:
  var data:=FileAccess.get_file_as_bytes(dir.path_join(String(row.file)))
  var env:=Codec.new().decode(data,String(row.sha256))
  if env.is_empty():fail("Prior graph decode "+row.root);return
  var observed:Array=[]
  for arm:int in [0,1,1,0]:
   var impl:RefCounted=Codec.new() if arm==0 else code.new()
   var t:=Time.get_ticks_usec()
   var out:PackedByteArray=impl.call("encode",env)
   observed.append(Time.get_ticks_usec()-t)
   if out!=data:fail("Exact graph bytes differ "+row.root+": "+impl.get("error"));return
  print("ENCODE BUCKET ROW ",JSON.stringify({"route":row.route,"root":row.root,"sha256":row.sha256,"graph_bytes":data.size(),"arms_usec":observed}))
 print("ENCODE BUCKET DONE roots=48 failures=0");quit()
