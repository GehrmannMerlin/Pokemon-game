extends RefCounted
## Battle presentation only. X scales native texels, Y scales body-relative VFX sockets.
const Metrics = preload("res://assets/pokemon/data/starter_body_metrics.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const REFERENCE_DM := 15.0
# Offline review: opaque V2 width, height and art-directed minimum readable extent
# at the same fixed training camera, in screen pixels. Not a per-viewport resizer.
# Horizontal/low poses are read partly by width, not forced to stand as tall.
const BROAD_PROFILE_WEIGHT := 0.82
const REVIEW := {
	# Gen 1
	1: Vector3(18.534, 15.886, 24), # 妙蛙种子
	2: Vector3(20.299, 17.651, 32), # 妙蛙草
	3: Vector3(53.741, 47.770, 46), # 妙蛙花
	4: Vector3(17.651, 18.534, 24), # 小火龙
	5: Vector3(20.299, 20.299, 32), # 火恐龙
	6: Vector3(42.931, 41.450, 40), # 喷火龙
	7: Vector3(20.299, 16.769, 24), # 杰尼龟
	8: Vector3(16.769, 21.182, 32), # 卡咪龟
	9: Vector3(45.797, 47.493, 44), # 水箭龟
	# Gen 2
	152: Vector3(18.534, 17.651, 24), # 菊草叶
	153: Vector3(24.712, 25.594, 34), # 月桂叶
	154: Vector3(42.425, 43.888, 42), # 大竺葵
	155: Vector3(16.769, 15.886, 23), # 火球鼠
	156: Vector3(21.182, 12.356, 30), # 火岩鼠
	157: Vector3(34.048, 38.489, 38), # 火暴兽
	158: Vector3(20.299, 19.416, 25), # 小锯鳄
	159: Vector3(22.064, 22.064, 33), # 蓝鳄
	160: Vector3(59.818, 57.949, 50), # 大力鳄
	# Gen 3
	252: Vector3(16.769, 19.416, 24), # 木守宫
	253: Vector3(22.064, 22.064, 32), # 森林蜥蜴
	254: Vector3(44.639, 41.450, 40), # 蜥蜴王
	255: Vector3(15.004, 18.534, 23), # 火稚鸡
	256: Vector3(12.356, 22.947, 32), # 力壮鸡
	257: Vector3(32.877, 47.821, 45), # 火焰鸡
	258: Vector3(16.769, 15.886, 23), # 水跃鱼
	259: Vector3(14.121, 19.416, 32), # 沼跃鱼
	260: Vector3(36.574, 36.574, 42), # 巨沼怪
	# Gen 4
	387: Vector3(17.651, 17.651, 25), # 草苗龟
	388: Vector3(20.299, 20.299, 34), # 树林龟
	389: Vector3(65.375, 53.641, 50), # 土台龟
	390: Vector3(14.121, 17.651, 24), # 小火焰猴
	391: Vector3(17.651, 22.947, 31), # 猛火猴
	392: Vector3(22.652, 27.371, 39), # 烈焰猴
	393: Vector3(14.121, 16.769, 24), # 波加曼
	394: Vector3(14.121, 22.064, 32), # 波皇子
	395: Vector3(30.397, 42.832, 42), # 帝王拿波
	# Gen 5
	495: Vector3(21.182, 16.769, 24), # 藤藤蛇
	496: Vector3(23.829, 22.947, 31), # 青藤蛇
	497: Vector3(36.251, 38.936, 38), # 君主蛇
	498: Vector3(18.534, 16.769, 25), # 暖暖猪
	499: Vector3(20.299, 21.182, 34), # 炒炒猪
	500: Vector3(35.111, 39.012, 44), # 炎武王
	501: Vector3(12.356, 16.769, 24), # 水水獭
	502: Vector3(12.356, 20.299, 31), # 双刃丸
	503: Vector3(43.347, 35.219, 40), # 大剑鬼
	# Gen 6
	650: Vector3(11.473, 19.416, 24), # 哈力栗
	651: Vector3(21.182, 22.947, 33), # 胖胖哈力
	652: Vector3(34.135, 40.231, 43), # 布里卡隆
	653: Vector3(23.829, 19.416, 25), # 火狐狸
	654: Vector3(16.769, 23.829, 32), # 长尾火狐
	655: Vector3(23.163, 36.574, 40), # 妖火红狐
	656: Vector3(12.356, 14.121, 23), # 呱呱泡蛙
	657: Vector3(22.947, 20.299, 30), # 呱头蛙
	658: Vector3(24.382, 37.928, 37), # 甲贺忍蛙
	# Gen 7
	722: Vector3(15.886, 15.886, 23), # 木木枭
	723: Vector3(15.004, 21.182, 31), # 投羽枭
	724: Vector3(20.899, 39.012, 38), # 狙射树枭
	725: Vector3(16.769, 15.886, 24), # 火斑喵
	726: Vector3(24.712, 24.712, 32), # 炎热喵
	727: Vector3(32.916, 43.888, 42), # 炽焰咆哮虎
	728: Vector3(15.886, 14.121, 23), # 球球海狮
	729: Vector3(22.064, 20.299, 32), # 花漾海狮
	730: Vector3(52.117, 43.888, 42), # 西狮海壬
	# Gen 8
	810: Vector3(14.121, 16.769, 24), # 敲音猴
	811: Vector3(17.651, 27.360, 34), # 啪咚猴
	812: Vector3(52.625, 51.203, 50), # 轰擂金刚猩
	813: Vector3(9.708, 20.299, 25), # 炎兔儿
	814: Vector3(12.356, 21.182, 32), # 腾蹴小将
	815: Vector3(15.570, 35.932, 40), # 闪焰王牌
	816: Vector3(15.004, 19.416, 24), # 泪眼蜥
	817: Vector3(17.651, 22.064, 30), # 变涩蜥
	818: Vector3(28.613, 44.964, 42), # 千面避役
}
static var _ash_factor := -1.0

static func resolve(entry: Dictionary, arena_default: float) -> Vector2:
	var old: float = arena_default * float(entry.get("visual_scale", 1.0))
	var id := int(entry.get("playtest_id", entry.id))
	# Ash and all unrelated forms remain precisely on their prior presentation path.
	if id == 49701: id = 497
	elif int(entry.get("form", 0)) != 0: return Vector2(old, old)
	if not REVIEW.has(id) or not Metrics.ROWS.has(id): return Vector2(old, old)
	var stage := int(entry.get("stage", 0))
	if stage not in [1, 2, 3]: return Vector2(old, old)
	var baseline := Vector2(old, old)
	if stage == 3:
		if _ash_factor < 0.0:
			_ash_factor = float(Roster.get_species(65802)["visual_scale"])
		var row: Vector3 = Metrics.ROWS[id]
		var target := arena_default * _ash_factor * Metrics.REFERENCE_IDLE_PX * row.x / REFERENCE_DM
		var texel := target / row.z
		baseline = Vector2(texel, texel * row.y / Metrics.REFERENCE_IDLE_PX)
	var profile: Vector3 = REVIEW[id]
	var measured_extent := maxf(profile.y, profile.x * BROAD_PROFILE_WEIGHT)
	# One static gain per species, shared by both atlas axes and the body VFX
	# socket. No changes to camera, gameplay hitboxes, world units or every-frame pose.
	return baseline * maxf(1.0, profile.z / measured_extent)
