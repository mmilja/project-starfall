extends RefCounted
## Persisted source price revisions are separate from encounter schema
## versions. A new sector price must not make previously banked records
## unreadable. Each revision has a per-route/per-mode exact price; new
## evidence is captured only from the already authenticated live manifest.
const Price:=preload("res://combat/pressure/quarter_pricing.gd")
const ROUTES:=["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]
const MODES:=["normal","expert","bullet","expert_bullet"]
const V1:=[
	[720,841,831,1128,1356,1477],
	[765,862,871,1196,1428,1560],
	[875,1033,1180,1542,1891,1896],
	[1090,1338,1644,2114,2566,2444],
]
# A zero cell is not a released revision, not a wildcard.
const V2:=[
	[0,859,841,1195,1394,1312],
	[0,880,881,1262,1466,1395],
	[0,1065,1195,1617,1951,1710],
	[0,1379,1663,2187,2636,2237],
]
const CURRENT:=[1,2,2,2,2,2]
# Mode-specific version 3: Expert tactical prices. Other modes keep
# their prior receipts until their independent calibration passes.
const V3:=[
	[0,0,0,0,0,0],
	[769,884,882,1269,1472,1396],
	[879,1078,1221,1635,2008,1734],
	[1098,1389,1668,2242,2658,2255],
]
# Only the separately exported RC7 L41 profile may bank these revision-19
# prices. Exact paid source table verified for each campaign domain and route.
const V4:=[
	[2126,3546,4408,4509,5226,6522],
	[2174,3554,4450,4580,5299,6609],
	[2592,4302,5693,5806,6980,7909],
	[3081,5116,7220,7498,8966,9536],
]
const Scope:=preload("res://rc/private_scope.gd")

static func current_version(mode:String,index:int)->int:
	var m:=MODES.find(mode)
	if m<0 or index<0 or index>=ROUTES.size():return 0
	return 3 if V3[m][index]>0 else CURRENT[index]


static func expected(mode:String,index:int,version:int)->int:
	var m:=MODES.find(mode)
	if m<0 or index<0 or index>=ROUTES.size():return 0
	if version==5:return preload("res://rc/rc7_cyclic_bank_prices.gd").price(ROUTES[index],mode)
	return V1[m][index] if version==1 else (V2[m][index] if version==2 else (V3[m][index] if version==3 else (V4[m][index] if version==4 else 0)))

static func valid(evidence:Variant,mode:String,index:int)->bool:
	if evidence is not Dictionary or evidence.size()!=3 or evidence.get("version") is not int or evidence.get("total_q") is not int or evidence.get("source") is not String or evidence.source.length()!=64:return false
	for digit in evidence.source:
		if digit not in "0123456789abcdef":return false
	# Previously released Normal v1 accepted a bounded source total. Do
	# not invalidate those saves. All new revised rows use the exact table.
	if mode=="normal" and index>=0 and index<ROUTES.size() and evidence.version==1:return evidence.total_q>=1 and evidence.total_q<=Price.MAX_Q
	if evidence.version==4 and not Scope.rc7_active():return false
	if evidence.version==5 and not Scope.cyclic_active():return false
	var q:=expected(mode,index,evidence.version)
	return q>0 and evidence.total_q==q

static func capture(manifest:Dictionary)->Dictionary:
	var route:=ROUTES.find(String(manifest.get("route","")))
	var mode:=String(manifest.get("mode",""))
	if not manifest.get("ok",false) or route<0:return {}
	var revision:int=manifest.get("base",{}).get("pressure_revision",0)
	if revision==19 and not Scope.rc7_active():return {}
	if revision==20 and not Scope.cyclic_active():return {}
	var version:=5 if revision==20 else (4 if revision==19 else current_version(mode,route))
	var q:=expected(mode,route,version)
	if q<=0 or manifest.get("total_q")!=q:return {}
	var evidence:={"version":version,"source":manifest.get("source_signature",""),"total_q":q}
	if not valid(evidence,mode,route):return {}
	evidence.make_read_only();return evidence
