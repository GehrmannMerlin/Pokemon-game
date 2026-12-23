extends RefCounted
## Move traits for current loadouts. Named tags can be overridden by explicit move metadata.
const DETAILS := {
	6: "阻止自爆类招式和诱爆。",
	12: "免疫着迷、挑衅和威吓。",
	19: "阻止对方攻击招式施加的追加效果。",
	20: "免疫混乱和威吓。",
	22: "入场时使对手物攻降低一级。",
	29: "阻止对方降低自己的能力。",
	35: "阻止对手降低命中率，忽略对手闪避提升。",
	36: "入场时复制对方可复制的特性，换下恢复。",
	37: "有效物攻 ×2。",
	39: "免疫畏缩和威吓。",
	43: "免疫声音类招式。",
	51: "阻止对手降低命中率，忽略对手闪避提升。",
	52: "阻止对方降低自己的物攻。",
	55: "物攻 ×1.5，物理招式常规命中率 ×0.8。",
	64: "吸取自身 HP 的对手改为失去相应 HP。",
	78: "免疫电属性招式，速度提高一级。",
	87: "吸水回复 1/4 最大 HP，雨天每 10 秒回复 1/8，晴天每 10 秒损失 1/8，受到的火属性伤害 ×1.25。",
	89: "拳类招式威力 ×1.2。",
	91: "本系加成从 1.5 倍提高至 2 倍。",
	92: "随机多段招式采用最大段数。",
	99: "双方跳过常规命中率检定，仍须实际接触目标且可闪避。",
	101: "单段威力不超过 60 的招式威力 ×1.5。",
	102: "晴天免疫主要异常状态。",
	104: "攻击时忽略可被破格的防御特性。",
	106: "被接触招式击倒时，令攻击者损失最大 HP 的 1/4。",
	109: "攻防和命中判定忽略对手相应能力阶级。",
	110: "属性效果不佳时，招式伤害 ×2。",
	113: "普通和格斗招式可命中幽灵属性，免疫威吓。",
	120: "符合条件的反伤招式威力 ×1.2。",
	121: "阿尔宙斯与制裁光砾随携带的石板改变属性。未携带石板时为一般属性。",
	125: "有适用追加效果的招式威力 ×1.3，取消该追加效果。",
	126: "能力阶级变化方向反转。",
	145: "阻止对方降低自己的物防。",
	147: "针对自己的变化招式基础命中率上限为 50%。",
	150: "入场时自动变身为可变身的对手，保留自身 HP，换下恢复。",
	151: "攻击可穿过替身、反射壁、光墙和极光幕。",
	156: "反弹适用的变化招式，反弹不能再次反弹。",
	168: "每次入场首次成功出招前变为该招式的单一属性。",
	171: "免疫球类和弹类招式。",
	181: "接触招式威力 ×1.3。",
	182: "普通招式变成妖精属性，伤害招式威力 ×1.2。",
	203: "自己的攻击不触发接触判定。",
	204: "声音招式变为水属性。",
	236: "每次入场首次成功出招前变为该招式的单一属性。",
	252: "钢属性招式威力 ×1.5。",
	256: "在场期间压制可压制的其他特性。",
	292: "切割招式威力 ×1.5。",
}
## 以招式显式标签优先，旧配招按名称回退，核对表见三期验收/招式标签.csv。
const CONTACT := [
	"下压踢", "下盘踢", "乱击", "乱抓", "二连击", "二连踢", "以牙还牙", "修长之角", "冰冻拳", "冰冻牙",
	"击掌奇袭", "剧毒牙", "劈开", "劈瓦", "勇鸟猛攻", "十万马力", "十字剪", "十字劈", "十字毒刃", "双倍奉还",
	"双刃头锤", "双翼", "发劲", "叶刃", "吸取之吻", "吸取拳", "咬住", "咬碎", "啄", "啄钻",
	"啄食", "嚣张", "圣剑", "大闹一番", "头锤", "嬉闹", "小偷", "居合劈", "弹跳", "强力鞭打",
	"彗星拳", "影子偷袭", "急速折返", "恶意追击", "惊吓", "意念头锤", "抓", "抓狂", "报仇", "拍击",
	"拍落", "挖洞", "挣扎", "摔打", "撕裂爪", "撞击", "攀瀑", "暗影拳", "暗影潜袭", "暗影爪",
	"暗袭要害", "木槌", "杂技", "毒击", "毒尾", "水流喷射", "水流尾", "水流裂破", "汲取", "波动冲",
	"泰山压顶", "深渊突刺", "渴望", "滚动", "潜水", "潜灵奇袭", "火焰拳", "火焰牙", "火焰踢", "火焰轮",
	"点到为止", "燕返", "爆裂拳", "爬击", "猛扑", "猛撞", "珍藏", "电光", "电光一闪", "画龙点睛",
	"疯狂伏特", "百万吨重拳", "百万吨重踢", "直冲钻", "真气拳", "硬撑", "碎岩", "移花接木", "突袭", "突飞猛扑",
	"紧束", "终极冲击", "翅膀攻击", "臂锤", "致命针刺", "舌舔", "舍身冲撞", "花瓣舞", "蓄能焰袭", "藤鞭",
	"虫咬", "蛮力", "蛮干", "蟹钳锤", "角撞", "贝壳刃", "超级角击", "踩踏", "近身战", "连斩",
	"逆鳞", "重磅冲撞", "金属爪", "钢翼", "铁头", "铁尾", "闪焰冲锋", "雷电拳", "雷电牙", "音速拳",
	"飞翔", "飞膝踢", "龙之俯冲", "龙尾", "龙爪",
]
const SOUND := ["魅惑之声","虫鸣","高音","打鼾","灭亡之歌","吼叫","超音波","金属音"]
const PUNCH := [
	"冰冻拳", "吸取拳", "彗星拳", "暗影拳", "火焰拳", "爆裂拳", "百万吨重拳", "真气拳", "突飞猛扑", "臂锤",
	"雷电拳", "音速拳",
]
const SLICE := ["劈开","十字剪","十字毒刃","叶刃","居合劈","暗袭要害","燕返","空气之刃","空气利刃","精神利刃","贝壳刃","飞叶快刀"]
const BULLET := ["岩石爆击","暗影球","污泥炸弹","波导弹","真气弹","种子机关枪","种子炸弹","能量球"]
const REFLECT := ["吐丝","撒娇","泼沙","烟幕","迷人","哈欠","催眠术","蘑菇孢子","睡眠粉","剧毒","鬼火","电磁波","麻痹粉","毒粉","奇异之光","超音波","寄生种子","挑衅","再来一次","定身法","无理取闹","回复封锁","黑色目光","怨恨"]
const SECONDARY := ["三重攻击","充电光束","冰冻之风","冰冻光束","冰冻拳","加农光炮","十万伏特","十字毒刃",
	"原始之力","发劲","咬住","咬碎","喷射火焰","大字爆炎","头锤","嬉闹","岩崩","岩石封锁","幻象光线","念力",
	"恶之波动","打雷","攀瀑","暗影球","暴风","暴风雪","极光束","毒击","毒尾","毒针","水之波动","水流裂破",
	"污泥攻击","污泥波","污泥炸弹","泡沫光线","泥巴射击","泰山压顶","溶解液","火焰拳","火焰踢","火焰轮","火花",
	"热风","爬击","电光","电击","真气弹","空气之刃","精神强念","能量球","舌舔","蓄能焰袭","虫鸣","贝壳刃",
	"踩踏","金属爪","钢翼","铁头","铁尾","闪焰冲锋","雷电拳","龙之俯冲","龙卷风","火焰牙","雷电牙","下盘踢","重踏"]
const BREAKABLE := [4,5,6,7,8,10,11,12,15,17,18,19,20,21,25,26,29,31,35,39,40,41,43,47,51,52,60,63,72,73,75,77,78,81,85,86,87,102,109,111,114,116,122,126,134,135,136,140,142,145,147,156,157,171,179]
const UNSUPPRESSIBLE := [121,210,256]
const NO_TRACE := [0,36,121,150,210,256,282,306]
const GUARDS := {52:"attack",145:"defense",35:"accuracy",51:"accuracy"}


static func defender(source_id: int, target_id: int, target_protected := false) -> int:
	if source_id == 104 and not target_protected and target_id in BREAKABLE:
		return 0
	return target_id


static func sound(move: Dictionary) -> bool:
	return move.get("sound",move.get("name","") in SOUND)


static func contact(id: int, move: Dictionary) -> bool:
	return id != 203 and move.get("contact",move.get("name","") in CONTACT)


static func explosive(move: Dictionary) -> bool:
	return move.get("explosive",move.get("name","") in ["自爆","大爆炸","惊爆大头","薄雾炸裂"])


static func converted(id: int, move: Dictionary) -> Dictionary:
	if move.get("struggle",false): return move
	var fairy: bool = id == 182 and move.type == "normal"
	var normalized: bool = id == 96
	var watery: bool = id == 204 and sound(move)
	if not fairy and not normalized and not watery: return move
	var copy := move.duplicate()
	copy.type = "fairy" if fairy else ("normal" if normalized else "water")
	if fairy: copy["pixilate"] = true
	if normalized: copy["normalize"] = true
	return copy


static func forced(id: int, m: Dictionary) -> bool:
	if id != 125 or m.category == "status": return false
	var meta: Dictionary = m.get("official_secondary",{})
	return m.get("sheer_force",m.get("name","") in SECONDARY or m.has("target_stages") or
		m.has("target_attack_stages_on_hit") or m.has("ailment") or meta.get("flinch_chance",0)>0 or meta.get("ailment_chance",0)>0)


static func power(id: int, m: Dictionary, single_power: float) -> float:
	var name: String = m.get("name","")
	match id:
		89: return 1.2 if m.get("punch",name in PUNCH) else 1.0
		120: return 1.2 if m.get("recoil_fraction",0.0)>0 or name in ["猛撞","舍身冲撞","闪焰冲锋"] else 1.0
		125: return 1.3 if forced(id,m) else 1.0
		173: return 1.5 if m.get("bite",name in ["咬住","咬碎","冰冻牙","火焰牙","雷电牙"]) else 1.0
		181: return 1.3 if contact(id,m) else 1.0
		178: return 1.5 if m.get("pulse",false) else 1.0
		292: return 1.5 if m.get("slicing",name in SLICE) else 1.0
		101: return 1.5 if single_power > 0 and single_power <= 60 else 1.0
		252: return 1.5 if m.type == "steel" else 1.0
		182: return 1.2 if m.get("pixilate",false) else 1.0
		96: return 1.2 if m.get("normalize",false) else 1.0
	return 1.0


static func stage_delta(id: int, stat: String, delta: int, opposing: bool) -> int:
	if id == 126: return -delta
	if opposing and delta < 0 and (id in [29,73] or GUARDS.get(id,"") == stat): return 0
	if id == 86: return delta * 2
	return delta


static func inaccurate_stage(source, target, target_id: int) -> int:
	var accuracy: int = 0 if target_id == 109 else source.stages.accuracy
	var evasion: int = 0 if source.ability_id == 109 else target.stages.evasion
	if source.ability_id in [35,51]: evasion = mini(0,evasion)
	return clampi(accuracy-evasion,-6,6)
