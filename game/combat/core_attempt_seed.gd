extends RefCounted
## Fixture-only immutable attempt identity. Future directors may consume the enemy seed;
## the authored Orbital pilot does not read it.
const VERSION := 1
const DIRECTOR := &"orbital_fixed_v1"
const COLONY := &"colony_qualification_v1"
const NORMAL := &"normal_campaign_contract_v1"
const EXPERT := &"expert_foundation_contract_v1"
const BULLET := &"bullet_hell_pressure_contract_v1"
var _last_root := ""

func allocate(director := DIRECTOR) -> Dictionary:
	var root := Crypto.new().generate_random_bytes(16).hex_encode()
	while root == _last_root or root.is_empty():
		root = Crypto.new().generate_random_bytes(16).hex_encode()
	_last_root = root
	return derive(root, director)

static func derive(root: String, director := DIRECTOR) -> Dictionary:
	if root.length() != 32 or director not in [DIRECTOR, COLONY, NORMAL, EXPERT, BULLET]:
		return {}
	for digit in root:
		if not digit in "0123456789abcdef":
			return {}
	var record := {"version": VERSION, "root": root, "director": director,
		"enemy": _stream(root, "bullet:attack" if director == BULLET else ("expert:attack" if director == EXPERT else "attack")),
		"loot": _stream(root, "bullet:recovery" if director == BULLET else ("expert:recovery" if director == EXPERT else "recovery"))}
	record.make_read_only()
	return record

static func _stream(root: String, domain: String) -> int:
	# Positive 60-bit integer; avoid parsing a signed 64-bit overflow.
	return ("starfall:attempt:%d:%s:%s" % [VERSION, domain, root]).sha256_text().left(15).hex_to_int()

static func reproduce(record: Dictionary) -> Dictionary:
	var root: Variant = record.get("root")
	if not root is String:
		return {}
	var director: Variant = record.get("director")
	if not director is StringName:
		return {}
	var expected := derive(root, director)
	return expected if not expected.is_empty() and expected == record else {}
