extends RefCounted
## Explicit source-authorized production pool keys, independently checked
## in the fast static proof and all three existing full route suites.
const EXPECTED:=[
	"colony_barge:heavy",
	"colony_mender:heavy",
	"colony_mine:base,heavy_shape,light_health,light_shape",
	"colony_tender:base,heavy_shape,light_health,light_shape",
	"fleet_orders:base,heavy_shape,light_shape",
	"fleet_screen:base,heavy_shape,light_shape",
	"gantry_rail:base,heavy_shape,light_health,light_shape",
	"gantry_rail:base,heavy_shape,light_shape",
	"gantry_rail:fast_path,light",
	"gantry_rail:heavy",
	"hive_assembly:base,heavy_shape,light_shape",
	"hive_assembly:heavy",
	"hive_cross:base,heavy_shape,light_shape",
	"hive_cross:heavy",
	"lens_cross:base,heavy_shape,light_shape",
	"lens_cross:heavy",
	"lens_escort:base,heavy_shape,light_shape",
	"lens_escort:heavy",
	"nebula_cross:base,heavy_shape,light_health,light_shape",
	"nebula_cross:fast_path,light",
	"nebula_cross:heavy",
	"nebula_reentry:base,heavy_shape,light_health,light_shape",
	"nebula_reentry:fast_path,light",
	"patrol_pair:base,heavy_shape,light_health,light_shape",
	"patrol_pair:base,heavy_shape,light_shape",
	"patrol_pair:fast_path,light",
	"patrol_pair:heavy",
	"picket_patrol:base,heavy_shape,light_health,light_shape",
	"picket_sweep:fast_path,light",
	"pincer_dive:base,heavy_shape,light_health,light_shape",
	"pincer_dive:base,heavy_shape,light_shape",
	"pincer_dive:fast_path,light",
	"relay_choice:base,heavy_shape,light_shape",
	"relay_tight:base,heavy_shape,light_health,light_shape",
	"relay_tight:base,heavy_shape,light_shape",
	"relay_tight:heavy",
	"side_pressure:base,heavy_shape,light_health,light_shape",
	"side_pressure:base,heavy_shape,light_shape",
	"side_pressure:fast_path,light",
	"side_pressure:heavy",
]

static func matches(groups:Dictionary)->bool:
	if groups.size()!=EXPECTED.size():return false
	for key in EXPECTED:
		if not groups.has(key):return false
	return true
