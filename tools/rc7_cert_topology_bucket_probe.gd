extends SceneTree
## Optional comparison on actual certified graphs; never a source proof substitute.
const Codec:=preload("res://rc/certified_source_graph.gd")
func _initialize()->void:call_deferred("measure")
func die(message:String)->void:
 printerr("TOPOLOGY BUCKET FAIL ",message);quit(1)
func implementation(path:String)->RefCounted:
 var code:=GDScript.new()
 code.source_code=FileAccess.get_file_as_string(path)
 if code.reload()!=OK:return null
 return code.new()
func measure()->void:
 var args:=OS.get_cmdline_user_args()
 if args.size()!=3:die("Expected reference, bucket candidate and verified graph directory");return
 var oracle:=implementation(args[0]);var candidate:=implementation(args[1]);var directory:String=args[2]
 if oracle==null or candidate==null:die("Could not compile generator topology implementation");return
 # Equal-content distinct containers must not collapse, while shared identity
 # must remain aliased. The two implementations must preserve exact types.
 var shared:Array=[1,2];var distinct:Array=[1,2]
 var controls:Dictionary={"a":shared,"b":shared,"c":distinct}
 var before:Dictionary=oracle.call("topology",controls);var after:Dictionary=candidate.call("topology",controls)
 if before!=after or JSON.stringify(before)!=JSON.stringify(after) or before.container_count!=3:
  die("Actual identity negative control");return
 print("TOPOLOGY BUCKET CONTROL containers=3 exact=true")
 var index:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("index.json")))
 if index.get("entries",[]).size()!=48:die("Expected exact 48 root index");return
 var count:=0
 for row in index.entries:
  var graph:=Codec.new();var bytes:=FileAccess.get_file_as_bytes(directory.path_join(String(row.file)))
  var env:=graph.decode(bytes,String(row.sha256))
  if env.is_empty():die("Actual decoded graph "+String(row.root));return
  var reference:Dictionary=oracle.call("topology",env);var canonical:=JSON.stringify(reference)
  if canonical.sha256_text()!=row.topology_signature or reference.aliases.size()!=int(row.alias_witnesses) or reference.external.size()!=int(row.external_witnesses):
   die("Actual independent prior topology witness "+String(row.root));return
  var observed:Array=[]
  # Counterbalance both orders on every immutable actual graph. Equality and
  # serialization are outside the measured topology invocation itself.
  for arm:int in [0,1,1,0]:
   var impl:RefCounted=oracle if arm==0 else candidate
   var t:=Time.get_ticks_usec();var result:Dictionary=impl.call("topology",env)
   var elapsed:=Time.get_ticks_usec()-t
   if result!=reference or JSON.stringify(result)!=canonical:
    die("Topology canonical bytes differ "+String(row.root));return
   observed.append(elapsed)
  print("TOPOLOGY BUCKET ROW ",JSON.stringify({"route":row.route,"root":row.root,"mode":row.mode,"topology_signature":row.topology_signature,"aliases":reference.aliases.size(),"external":reference.external.size(),"containers":reference.container_count,"arms_usec":observed}))
  count+=1
 if count!=48:die("Incomplete exact graph coverage");return
 print("TOPOLOGY BUCKET DONE roots=",count," failures=0");quit()
