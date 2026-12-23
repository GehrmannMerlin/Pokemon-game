extends RefCounted
## 玩家大厅的静态演示资料：训练家、编队、玩法、功能入口与弹层文案。
## 所有显示文本集中在这里，绘制代码只按 ID 取字段，不比较中文按钮字串。

const TRAINER_NAME := "佑树"
const TRAINER_LEVEL := 1
const TRAINER_NAME_EN := "BRENDAN"
const COINS := 0
const TICKETS := 0
const MEMBER_LEVEL := 50

const DEFAULT_MODE_ID := "gym"
const DEFAULT_OUTFIT_ID := "emerald"
const DEFAULT_TEAM_IDS: Array[String] = ["0257", "0254", "0282", "0376", "0160", "0724"]
const DEFAULT_LEAD_ID := "0257"

const MODE_ORDER: Array[String] = ["gym", "league", "endless", "training"]

## 玩法表。preview_lines 仅用于预览弹层，不写入战斗或地图。
const MODES := {
	"gym": {
		"id": "gym",
		"name": "道馆挑战",
		"icon": "gym",
		"summary": "未开始",
		"action": "挑战道馆",
		"hint": "",
		"preview_title": "紫堇道馆  铁旋",
		"preview_lines": [
			"下一站  紫堇道馆",
			"馆主  铁旋",
			"目标  第三枚徽章",
		],
		"preview_note": "本期仅展示道馆挑战预览，不进入道馆对战，也不发放徽章。",
	},
	"league": {
		"id": "league",
		"name": "联盟挑战",
		"icon": "league",
		"summary": "未开始",
		"action": "挑战联盟",
		"hint": "",
		"preview_title": "丰缘联盟",
		"preview_lines": [
			"当前尚未开始联盟挑战",
			"正式战绩将在后续版本接入",
		],
		"preview_note": "本期仅展示联盟挑战预览，不进入联盟对战。",
	},
	"training": {
		"id": "training",
		"name": "训练场",
		"icon": "training",
		"summary": "自由练习",
		"action": "进入训练",
		"hint": "",
		"preview_title": "训练场",
		"preview_lines": [
			"练习目标  自由测试招式与走位",
			"环境  无胜负压力的练习场地",
		],
		"preview_note": "本期仅展示训练场预览，不运行训练逻辑。",
	},
	"endless": {
		"id": "endless",
		"name": "无尽挑战",
		"icon": "endless",
		"summary": "车轮战",
		"action": "开始挑战",
		"hint": "使用当前编队连续迎战随机训练家",
		"preview_title": "无尽挑战",
		"preview_lines": [
			"使用当前编队连续迎战随机训练家",
			"战胜一名训练家后继续下一场",
		],
		"preview_note": "无尽挑战直接进入对战。",
	},
}

const FUNCTION_ORDER: Array[String] = ["dex", "recruit", "train", "bag", "shop"]

const FUNCTIONS := {
	"dex": {"id": "dex", "name": "图鉴", "icon": "book"},
	"recruit": {"id": "recruit", "name": "招募", "icon": "ball"},
	"train": {"id": "train", "name": "培养", "icon": "flask"},
	"bag": {"id": "bag", "name": "背包", "icon": "bag"},
	"shop": {"id": "shop", "name": "商店", "icon": "shop"},
}

const SETTINGS_ENTRY := {
	"id": "settings",
	"name": "设置",
	"icon": "gear",
	"title": "设置",
	"lines": [
		"设置功能将在后续版本开放。",
		"当前可在大厅中切换玩法、首发、编队与训练家形象。",
	],
	"note": "本期仅展示入口说明，不写入存档或系统配置。",
}

## 功能入口的信息面板文案。每个入口只展示说明与演示数据，不提供支付、抽取或保存。
const INFO_PANELS := {
	"recruit": {
		"title": "招募",
		"icon": "ball",
		"intro": "",
		"lines": [
			"初始六只自选已在首次进入时完成。",
			"重复招募会转换为金币，正式招募流程将在后续版本接入。",
		],
		"note": "本期仅展示招募说明，不消耗招募券，也不开放招募。",
	},
	"train": {
		"title": "培养",
		"icon": "flask",
		"intro": "",
		"lines": [
			"努力值  通过培养提升对应能力的基础数值",
			"个体值  决定每只精灵的先天资质",
			"性格  影响精灵的能力成长倾向",
			"特性  精灵的被动能力，可在战斗配置中查看",
		],
		"note": "本期仅展示培养入口说明，不开放培养消耗与属性写入。",
	},
	"bag": {
		"title": "背包",
		"icon": "bag",
		"intro": "",
		"lines": [
			"背包用于查看已持有的培养道具与携带物。",
			"携带物在战斗中的效果由现有战斗配置处理。",
		],
		"note": "本期仅展示背包用途，不开放道具使用、转移或交易。",
	},
	"shop": {
		"title": "商店",
		"icon": "shop",
		"intro": "",
		"lines": [
			"商店用于使用金币购买培养道具与补给。",
			"金币通过剧情、对战与重复招募转化获得。",
		],
		"note": "本期仅展示商店用途，不开放购买与支付。",
	},
}

## 训练家形象：三张同为佑树，默认绿宝石。
## avatar_region 为 80 × 80 原图中的头像裁切区域（像素）。
const OUTFIT_ORDER: Array[String] = ["classic", "emerald", "rs"]

const OUTFITS := {
	"classic": {
		"id": "classic",
		"label": "经典",
		"texture": "res://assets/ui/lobby/trainers/brendan.png",
		"fallback": "res://assets/trainers/entrance/brendan.png",
		"avatar_region": Rect2(20, 5, 42, 42),
		"foot_anchor": Vector2(44.5, 77.0),
		"blurb": "红白帽衫  丰缘旅行最初的造型",
	},
	"emerald": {
		"id": "emerald",
		"label": "绿宝石",
		"texture": "res://assets/ui/lobby/trainers/brendan-e.png",
		"fallback": "res://assets/trainers/entrance/brendan.png",
		"avatar_region": Rect2(24, 7, 40, 40),
		"foot_anchor": Vector2(44.5, 79.0),
		"blurb": "白色头发与绿色头带  当前默认造型",
	},
	"rs": {
		"id": "rs",
		"label": "红蓝宝石",
		"texture": "res://assets/ui/lobby/trainers/brendan-rs.png",
		"fallback": "res://assets/trainers/entrance/brendan.png",
		"avatar_region": Rect2(14, 7, 42, 42),
		"foot_anchor": Vector2(42.5, 79.0),
		"blurb": "红黑衣装与金色饰边  丰缘双版本造型",
	},
}

## 六位演示队员。sprites 目录与编号按项目现有资源登记，只用于大厅展示。
const TEAM_MEMBERS := {
	"0257": {
		"id": "0257", "dex": "0257", "name": "火焰鸡", "level": MEMBER_LEVEL,
		"portrait": "res://assets/pokemon/portraits/0257.png",
		"sprite": "res://assets/pokemon/sprites/hoenn/0257/combat-idle.png",
	},
	"0254": {
		"id": "0254", "dex": "0254", "name": "蜥蜴王", "level": MEMBER_LEVEL,
		"portrait": "res://assets/pokemon/portraits/0254.png",
		"sprite": "res://assets/pokemon/sprites/hoenn/0254/combat-idle.png",
	},
	"0282": {
		"id": "0282", "dex": "0282", "name": "沙奈朵", "level": MEMBER_LEVEL,
		"portrait": "res://assets/pokemon/portraits/0282.png",
		"sprite": "res://assets/pokemon/sprites/hoenn/0282/combat-idle.png",
	},
	"0376": {
		"id": "0376", "dex": "0376", "name": "巨金怪", "level": MEMBER_LEVEL,
		"portrait": "res://assets/pokemon/portraits/0376.png",
		"sprite": "res://assets/pokemon/sprites/hoenn/0376/combat-idle.png",
	},
	"0160": {
		"id": "0160", "dex": "0160", "name": "大力鳄", "level": MEMBER_LEVEL,
		"portrait": "res://assets/pokemon/portraits/0160.png",
		"sprite": "res://assets/pokemon/sprites/starters/0160/combat-idle.png",
	},
	"0724": {
		"id": "0724", "dex": "0724", "name": "狙射树枭", "level": MEMBER_LEVEL,
		"portrait": "res://assets/pokemon/portraits/0724.png",
		"sprite": "res://assets/pokemon/sprites/starters/0724/combat-idle.png",
	},
}

## 精灵动作图集的单帧尺寸与脚底锚点（八向待机、行走与其他动作共用）。
const SPRITE_FRAME_SIZE := Vector2i(128, 128)
const SPRITE_FOOT_ANCHOR := Vector2(64.0, 83.0)
const LEAD_DISPLAY_HEIGHT := 225.0
const LEAD_DISPLAY_MAX_WIDTH := 232.0


static func mode(id: String) -> Dictionary:
	return MODES.get(id, MODES[DEFAULT_MODE_ID])


static func member(id: String) -> Dictionary:
	return TEAM_MEMBERS.get(id, {})


static func outfit(id: String) -> Dictionary:
	return OUTFITS.get(id, OUTFITS[DEFAULT_OUTFIT_ID])


static func function_entry(id: String) -> Dictionary:
	return FUNCTIONS.get(id, {})


static func lead_of(team_ids: Array, lead_id: String) -> String:
	if team_ids.has(lead_id):
		return lead_id
	if not team_ids.is_empty():
		return String(team_ids[0])
	return DEFAULT_LEAD_ID
