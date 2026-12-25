extends RefCounted
## Native mechanics adaptations for locally previewed third-party animation frames.
## Original move data and learnset eligibility remain authoritative.
const PATCHES := {
	"ingrain": {"status_effect":"ingrain","grounded_only":true,"healing":true},
	"ice_spinner": {"kind":"dash","locked_dash":true,"dash_tracking":true,"dash_speed":2000.0,"dash_style":"ice_spinner","requires_height_contact":true,"no_dash_armor":true,"strike_delay_frames":7},
	"hypnosis": {},
	"hex": {"hex_status_power":true},
	"acid_spray": {"target_stages":{"special_defense":-2},"stage_chance":100,"official_secondary":{"stat_chance":100}},
	"nasty_plot": {},
	"rock_tomb": {},
	"reflect": {},
	"inferno": {"ailment":"灼伤","effect_chance":100,"official_secondary":{"ailment_chance":100}},
	"ancient_power": {},
	"night_shade": {"fixed_level_damage":true},
	"heavy_slam": {"kind":"dash","locked_dash":true,"dash_tracking":true,"dash_speed":1900.0,"dash_style":"heavy_slam","requires_height_contact":true,"no_dash_armor":true,"contact":true,"aerial":true,"strike_delay_frames":7},
	"sand_tomb": {"kind":"projectile","speed":1900.0,"width":32.0,"contact":false,"ailment":"束缚","effect_chance":100,"primary_ailment":true,"sheer_force":false},
	"feather_dance": {},
	"bulk_up": {},
	"tailwind": {"status_effect":"tailwind","self_stages":{},"effect_text":"我方场地顺风，速度乘2，持续40秒。"},
}
static func adapt(id:String,base:Dictionary)->Dictionary:
	if not PATCHES.has(id):return base
	var move:=base.duplicate(true)
	move.merge(PATCHES[id],true)
	move["pac_preview"]=true
	move.erase("placeholder_fx")
	return move
