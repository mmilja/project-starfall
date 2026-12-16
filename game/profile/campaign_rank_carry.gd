extends RefCounted

## Current contiguous campaign only. Old records have no rank evidence and
## cannot mint a new live entry. This helper never supplies launch authority.
const NORMAL_BASE:=[3,6,8,8,9,9]
const EXPERT_BASE:=[8,11,13,14,14,14]
const VERSION:=1

static func valid(proof:Variant,authored:int,cap:int)->bool:
	if proof is not Dictionary or proof.size()!=5 or proof.get("version")!=VERSION or proof.get("cap")!=cap or proof.get("entry") is not int or proof.get("end") is not int or proof.get("prior") is not String:return false
	if proof.entry<authored or proof.entry>cap or proof.end<1 or proof.end>cap:return false
	if proof.prior.is_empty():return proof.entry==authored
	if proof.prior.length()!=32:return false
	for digit in proof.prior:
		if digit not in "0123456789abcdef":return false
	return true

static func linked(proof:Dictionary,authored:int,cap:int,previous:Dictionary,previous_receipt:String)->bool:
	if not valid(proof,authored,cap):return false
	if previous.is_empty():return previous_receipt.is_empty() and proof.prior.is_empty() and proof.entry==authored
	return previous.get("cap")==cap and previous.get("end") is int and previous.end>=1 and previous.end<=cap and not previous_receipt.is_empty() and proof.prior==previous_receipt and proof.entry==maxi(authored,previous.end)

static func capture(entry:int,end:int,cap:int,prior:String,authored:int)->Dictionary:
	var proof:Dictionary={"version":VERSION,"entry":entry,"end":end,"cap":cap,"prior":prior}
	if not valid(proof,authored,cap):return {}
	proof.make_read_only()
	return proof
