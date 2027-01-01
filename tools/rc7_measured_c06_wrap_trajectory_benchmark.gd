extends SceneTree
## Optional CPU-only replay of actual instrumented title/settings/Hangar wrap calls.
## Output cache is diagnostic; no font mutation/invalidation authority claimed.
const CAP:=32
func _initialize()->void:call_deferred("measure")
static func wrap_original(text:String,font:Font,font_size:int,width:float)->String:
	var wrapped:=PackedStringArray()
	for paragraph in text.split("\n"):
		var line:=""
		for word in paragraph.split(" ",false):
			var next:=word if line.is_empty() else line+" "+word
			if not line.is_empty() and font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width:
				wrapped.append(line)
				line=word
			else:
				line=next
		wrapped.append(line)
	return "\n".join(wrapped)
func replay(rows:Array,font:Font,cache_enabled:bool)->Dictionary:
	var cache:Dictionary={};var hits:=0;var output:=PackedStringArray()
	for row:Dictionary in rows:
		var result:String
		var key:=[row.text,int(row.font_size),float(row.width)]
		if cache_enabled and cache.has(key):
			hits+=1;result=cache[key]
		else:
			result=wrap_original(row.text,font,int(row.font_size),float(row.width))
			if cache_enabled:
				if cache.size()>=CAP:cache.erase(cache.keys()[0])
				cache[key]=result
		if result!=row.output:return {"ok":false,"row":row,"result":result}
		output.append(result)
	return {"ok":true,"hits":hits,"count":output.size(),"sha":JSON.stringify(output).sha256_text()}
func measure()->void:
	if not OS.has_feature("starfall_rc7_l42_cyclic") or OS.get_cmdline_user_args().size()!=1:
		printerr("Exact PCK and one instrumented actual trace logfile required");quit(2);return
	var rows:Array=[];var trace_usec:=0
	var trace:=FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])
	if "CAMPAIGN TABS checks=7936 failures=0" not in trace:
		printerr("Incomplete actual 7936-check UI evidence");quit(2);return
	for line:String in trace.split("\n"):
		if not line.begins_with("WRAP TRACE "):continue
		var row:Variant=JSON.parse_string(line.substr(11))
		if not row is Dictionary or not row.get("fallback",false):printerr("Unexpected actual non-fallback font; replay not authoritative");quit(2);return
		trace_usec+=int(row.elapsed_us);rows.append(row)
	if rows.is_empty():printerr("Missing actual trace");quit(2);return
	var font:=ThemeDB.fallback_font
	var a:=replay(rows,font,false);var b:=replay(rows,font,true)
	if not a.ok or not b.ok or a.sha!=b.sha:printerr("Exact actual output mismatch ",a," / ",b);quit(1);return
	var elapsed:Array=[]
	for fast in [false,true,true,false,true,false,false,true]:
		var t:=Time.get_ticks_usec()
		for _rep in 30:
			var r:=replay(rows,font,fast)
			if not r.ok or r.sha!=a.sha:printerr("Timed output mismatch");quit(1);return
		elapsed.append(Time.get_ticks_usec()-t)
	print("WRAP REPLAY "+JSON.stringify({"count":rows.size(),"actual_wrap_us":trace_usec,"font":font.get_class(),"cap":CAP,"hits":b.hits,"exact_output_sha":a.sha,"timed_us":elapsed,"repeats_per_arm":30,"failures":0}))
	quit()
