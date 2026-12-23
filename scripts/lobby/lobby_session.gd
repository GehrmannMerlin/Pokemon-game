extends RefCounted
## 玩家大厅会话视图：由正式对战档投影而来，只保留临时焦点与当前选择。
## 身份、编队、精灵与资产以正式存档为唯一真值；会话不直接写盘。

const Catalog = preload("res://scripts/lobby/lobby_catalog.gd")
const Profiles = preload("res://scripts/save/trainer_profiles.gd")
const MemberAssets = preload("res://scripts/lobby/member_assets.gd")

var mode_id := Catalog.DEFAULT_MODE_ID
var character_id := "brendan"
var outfit_id := "emerald"
var team_ids: Array[String] = []
var lead_id := ""
var return_focus := ""
var trainer_name := ""
var trainer_level := 1
var coins := 0
var tickets := 0
var members: Dictionary = {}
var save_data: Dictionary = {}


func _init() -> void:
	reset()


func reset() -> void:
	mode_id = Catalog.DEFAULT_MODE_ID
	character_id = "brendan"
	outfit_id = "emerald"
	team_ids = []
	lead_id = ""
	return_focus = ""
	trainer_name = ""
	trainer_level = 1
	coins = 0
	tickets = 0
	members = {}
	save_data = {}


func apply_save(save: Dictionary) -> void:
	save_data = save.duplicate(true)
	var trainer: Dictionary = save.get("trainer", {})
	trainer_name = String(trainer.get("nickname", ""))
	character_id = String(trainer.get("character_id", "brendan"))
	outfit_id = String(trainer.get("outfit_id", Profiles.default_outfit(character_id)))
	if not Profiles.has_character(character_id):
		character_id = "brendan"
	if not Profiles.has_outfit(character_id, outfit_id):
		outfit_id = Profiles.default_outfit(character_id)
	trainer_level = int(trainer.get("level", 1))
	var wallet: Dictionary = save.get("wallet", {})
	coins = int(wallet.get("coins", 0))
	tickets = int(wallet.get("tickets", 0))
	team_ids.clear()
	members.clear()
	var party: Dictionary = save.get("party", {})
	var collection: Dictionary = save.get("collection", {})
	for value: Variant in party.get("order", []):
		var uid := String(value)
		if not collection.has(uid):
			continue
		team_ids.append(uid)
		members[uid] = MemberAssets.member_view(uid, collection[uid])
	lead_id = String(party.get("lead_uid", ""))
	if not team_ids.has(lead_id) and not team_ids.is_empty():
		lead_id = team_ids[0]


func has_projection() -> bool:
	return not save_data.is_empty()


func select_mode(id: String) -> bool:
	if not Catalog.MODES.has(id):
		return false
	mode_id = id
	return_focus = "mode_" + id
	return true


func set_outfit(id: String) -> bool:
	if not Profiles.has_outfit(character_id, id):
		return false
	outfit_id = id
	if is_instance_valid(self) and not save_data.is_empty():
		var trainer: Dictionary = save_data.get("trainer", {})
		trainer["outfit_id"] = outfit_id
	return true


func set_character(char_id: String) -> bool:
	if not Profiles.has_character(char_id):
		return false
	character_id = char_id
	if not Profiles.has_outfit(character_id, outfit_id):
		outfit_id = Profiles.default_outfit(character_id)
	return true


func set_lead(id: String) -> bool:
	if not team_ids.has(id):
		return false
	lead_id = id
	return true


func member(id: String) -> Dictionary:
	return members.get(id, {})


func lead_member() -> Dictionary:
	return member(Catalog.lead_of(team_ids, lead_id))


## 把指定队员移到队首并设为首发，其余队员保持相对顺序；拒绝增删或重复。
func apply_team_order(ordered_ids: Array, new_lead: String) -> bool:
	if ordered_ids.size() != team_ids.size():
		return false
	var seen := {}
	var next: Array[String] = []
	for value in ordered_ids:
		var id := String(value)
		if seen.has(id) or not team_ids.has(id):
			return false
		seen[id] = true
		next.append(id)
	if not next.has(new_lead):
		return false
	team_ids = next
	lead_id = new_lead
	return true


func team_snapshot() -> Array[String]:
	return team_ids.duplicate()
