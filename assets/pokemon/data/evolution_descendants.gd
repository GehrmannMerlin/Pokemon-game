extends RefCounted

# Later-generation evolutions descended from the original Kanto Pokédex.
# Main-series fields are extracted from PKHeX personal tables; acquisition sources are recorded in docs/初代进化链后续形态试玩数据.md.
const SPECIES: Array[Dictionary] = [
	{
		"id": 169,
		"name": "叉字蝠",
		"form": 0,
		"types": [
			"poison",
			"flying"
		],
		"stage": 3,
		"version": "Legends: Arceus",
		"base_stats": [
			85,
			90,
			80,
			70,
			80,
			130
		],
		"base_exp": 268,
		"growth_group": "medium",
		"ability": "精神力",
		"hidden_ability": "穿透",
		"can_fly": true,
		"evolves_from": 42,
		"evolution_condition": "Golbat亲密度达到160以上后可选择进化。",
		"moves": [
			"cross_poison",
			"air_slash",
			"x_scissor",
			"gust"
		],
		"learn": [
			"Lv.25",
			"Lv.34",
			"招式教导（LA）",
			"Lv.1"
		]
	},
	{
		"id": 182,
		"name": "美丽花",
		"form": 0,
		"types": [
			"grass"
		],
		"stage": 3,
		"version": "Scarlet/Violet",
		"base_stats": [
			75,
			80,
			95,
			90,
			100,
			50
		],
		"base_exp": 245,
		"growth_group": "medium_slow",
		"ability": "叶绿素",
		"hidden_ability": "治愈之心",
		"can_fly": false,
		"evolves_from": 44,
		"evolution_condition": "对臭臭花使用日之石。",
		"moves": [
			"bullet_seed",
			"drain_punch",
			"magical_leaf",
			"play_rough"
		],
		"learn": [
			"TM（SV）",
			"TM（SV）",
			"TM（SV）",
			"TM（SV）"
		]
	},
	{
		"id": 186,
		"name": "蚊香蛙皇",
		"form": 0,
		"types": [
			"water"
		],
		"stage": 3,
		"version": "Scarlet/Violet",
		"base_stats": [
			90,
			75,
			75,
			90,
			100,
			70
		],
		"base_exp": 250,
		"growth_group": "medium_slow",
		"ability": "储水",
		"hidden_ability": "降雨",
		"can_fly": false,
		"evolves_from": 61,
		"evolution_condition": "蚊香蛙携带王者之证进行通讯交换。",
		"moves": [
			"hydro_pump",
			"ice_beam",
			"blizzard",
			"psychic"
		],
		"secondary_ability": "湿气",
		"learn": [
			"Lv.1",
			"TM（SV）",
			"TM（SV）",
			"TM（SV）"
		]
	},
	{
		"id": 196,
		"name": "太阳伊布",
		"form": 0,
		"types": [
			"psychic"
		],
		"stage": 2,
		"version": "Scarlet/Violet",
		"base_stats": [
			65,
			65,
			60,
			130,
			95,
			110
		],
		"base_exp": 184,
		"growth_group": "medium",
		"ability": "同步",
		"hidden_ability": "魔法镜",
		"can_fly": false,
		"evolves_from": 133,
		"evolution_condition": "伊布亲密度达到160以上，并在白天提升等级。",
		"moves": [
			"psyshock",
			"power_gem",
			"psychic",
			"psybeam"
		],
		"learn": [
			"TM（SV）",
			"TM（SV）",
			"Lv.40",
			"Lv.25"
		]
	},
	{
		"id": 197,
		"name": "月亮伊布",
		"form": 0,
		"types": [
			"dark"
		],
		"stage": 2,
		"version": "Scarlet/Violet",
		"base_stats": [
			95,
			65,
			110,
			60,
			130,
			65
		],
		"base_exp": 184,
		"growth_group": "medium",
		"ability": "同步",
		"hidden_ability": "精神力",
		"can_fly": false,
		"evolves_from": 133,
		"evolution_condition": "伊布亲密度达到160以上，并在夜晚提升等级。",
		"moves": [
			"dark_pulse",
			"crunch",
			"thief",
			"bite"
		],
		"learn": [
			"Lv.40",
			"TM（SV）",
			"TM（SV）",
			"Lv.1"
		]
	},
	{
		"id": 199,
		"name": "呆呆王",
		"form": 0,
		"types": [
			"water",
			"psychic"
		],
		"stage": 2,
		"version": "Scarlet/Violet",
		"base_stats": [
			95,
			75,
			80,
			100,
			110,
			30
		],
		"base_exp": 172,
		"growth_group": "medium",
		"ability": "迟钝",
		"hidden_ability": "再生力",
		"can_fly": false,
		"evolves_from": 79,
		"evolution_condition": "关都形态呆呆兽携带王者之证进行通讯交换。",
		"moves": [
			"psyshock",
			"power_gem",
			"fire_blast",
			"ice_punch"
		],
		"secondary_ability": "我行我素",
		"evolution_parent_form": "关都形态前身",
		"learn": [
			"TM（SV）",
			"Lv.1",
			"TM（SV）",
			"TM（SV）"
		]
	},
	{
		"id": 208,
		"name": "大钢蛇",
		"form": 0,
		"types": [
			"steel",
			"ground"
		],
		"stage": 2,
		"version": "Legends: Arceus",
		"base_stats": [
			75,
			85,
			200,
			55,
			65,
			30
		],
		"base_exp": 179,
		"growth_group": "medium",
		"ability": "坚硬脑袋",
		"hidden_ability": "强行",
		"can_fly": false,
		"evolves_from": 95,
		"evolution_condition": "在《传说 阿尔宙斯》中对大岩蛇使用金属膜。",
		"moves": [
			"iron_tail",
			"fire_fang",
			"high_horsepower",
			"flash_cannon"
		],
		"secondary_ability": "结实",
		"learn": [
			"Lv.43",
			"招式教导（LA）",
			"Lv.34",
			"招式教导（LA）"
		]
	},
	{
		"id": 212,
		"name": "巨钳螳螂",
		"form": 0,
		"types": [
			"bug",
			"steel"
		],
		"stage": 2,
		"version": "Scarlet/Violet",
		"base_stats": [
			70,
			130,
			100,
			55,
			80,
			65
		],
		"base_exp": 175,
		"growth_group": "medium",
		"ability": "虫之预感",
		"hidden_ability": "轻金属",
		"can_fly": false,
		"evolves_from": 123,
		"evolution_condition": "飞天螳螂携带金属膜进行通讯交换。",
		"moves": [
			"metal_claw",
			"bug_buzz",
			"close_combat",
			"skitter_smack"
		],
		"secondary_ability": "技术高手",
		"learn": [
			"Lv.12",
			"TM（SV）",
			"TM（SV）",
			"TM（SV）"
		]
	},
	{
		"id": 230,
		"name": "刺龙王",
		"form": 0,
		"types": [
			"water",
			"dragon"
		],
		"stage": 3,
		"version": "Scarlet/Violet",
		"base_stats": [
			75,
			95,
			95,
			95,
			95,
			85
		],
		"base_exp": 270,
		"growth_group": "medium",
		"ability": "悠游自如",
		"hidden_ability": "湿气",
		"can_fly": false,
		"evolves_from": 117,
		"evolution_condition": "海刺龙携带龙之鳞片进行通讯交换。",
		"moves": [
			"water_pulse",
			"twister",
			"bubble_beam",
			"blizzard"
		],
		"secondary_ability": "狙击手",
		"learn": [
			"Lv.37",
			"Lv.1",
			"Lv.25",
			"TM（SV）"
		]
	},
	{
		"id": 233,
		"name": "多边兽Ⅱ",
		"form": 0,
		"types": [
			"normal"
		],
		"stage": 2,
		"version": "Scarlet/Violet",
		"base_stats": [
			85,
			80,
			90,
			105,
			95,
			60
		],
		"base_exp": 181,
		"growth_group": "medium",
		"ability": "复制",
		"hidden_ability": "分析",
		"can_fly": false,
		"evolves_from": 137,
		"evolution_condition": "多边兽携带升级数据进行通讯交换。",
		"moves": [
			"psybeam",
			"charge_beam",
			"ice_beam",
			"thunderbolt"
		],
		"secondary_ability": "下载",
		"evolves_to": 474,
		"evolutions": [
			{
				"id": 474,
				"trade": true,
				"held_item": "可疑补丁"
			}
		],
		"learn": [
			"Lv.20",
			"TM（SV）",
			"TM（SV）",
			"TM（SV）"
		]
	},
	{
		"id": 242,
		"name": "幸福蛋",
		"form": 0,
		"types": [
			"normal"
		],
		"stage": 3,
		"version": "Scarlet/Violet",
		"base_stats": [
			255,
			10,
			10,
			75,
			135,
			55
		],
		"base_exp": 635,
		"growth_group": "fast",
		"ability": "自然回复",
		"hidden_ability": "治愈之心",
		"can_fly": false,
		"evolves_from": 113,
		"evolution_condition": "吉利蛋亲密度达到160以上后提升等级。",
		"moves": [
			"disarming_voice",
			"thunderbolt",
			"fire_blast",
			"psychic"
		],
		"secondary_ability": "天恩",
		"learn": [
			"Lv.1",
			"TM（SV）",
			"TM（SV）",
			"TM（SV）"
		]
	},
	{
		"id": 462,
		"name": "自爆磁怪",
		"form": 0,
		"types": [
			"electric",
			"steel"
		],
		"stage": 3,
		"version": "Scarlet/Violet",
		"base_stats": [
			70,
			70,
			115,
			130,
			90,
			60
		],
		"base_exp": 268,
		"growth_group": "medium",
		"ability": "磁力",
		"hidden_ability": "分析",
		"can_fly": true,
		"evolves_from": 82,
		"evolution_condition": "对三合一磁怪使用雷之石。",
		"moves": [
			"flash_cannon",
			"charge_beam",
			"spark",
			"thunder_shock"
		],
		"secondary_ability": "结实",
		"learn": [
			"Lv.34",
			"TM（SV）",
			"Lv.20",
			"Lv.1"
		]
	},
	{
		"id": 463,
		"name": "大舌舔",
		"form": 0,
		"types": [
			"normal"
		],
		"stage": 2,
		"version": "Legends: Arceus",
		"base_stats": [
			110,
			85,
			95,
			80,
			95,
			50
		],
		"base_exp": 180,
		"growth_group": "medium",
		"ability": "我行我素",
		"hidden_ability": "无关天气",
		"can_fly": false,
		"evolves_from": 108,
		"evolution_condition": "在《传说 阿尔宙斯》中，学会滚动后可选择进化。",
		"moves": [
			"double_edge",
			"aqua_tail",
			"ice_beam",
			"thunder_punch"
		],
		"secondary_ability": "迟钝",
		"learn": [
			"Lv.25",
			"招式教导（LA）",
			"招式教导（LA）",
			"招式教导（LA）"
		]
	},
	{
		"id": 464,
		"name": "超甲狂犀",
		"form": 0,
		"types": [
			"ground",
			"rock"
		],
		"stage": 3,
		"version": "Scarlet/Violet",
		"base_stats": [
			115,
			140,
			130,
			55,
			55,
			40
		],
		"base_exp": 268,
		"growth_group": "slow",
		"ability": "避雷针",
		"hidden_ability": "舍身",
		"can_fly": false,
		"evolves_from": 112,
		"evolution_condition": "对钻角犀兽使用护具。",
		"moves": [
			"rock_blast",
			"drill_run",
			"earthquake",
			"shadow_claw"
		],
		"secondary_ability": "坚硬岩石",
		"learn": [
			"Lv.30",
			"Lv.35",
			"Lv.47",
			"TM（SV）"
		]
	},
	{
		"id": 465,
		"name": "巨蔓藤",
		"form": 0,
		"types": [
			"grass"
		],
		"stage": 2,
		"version": "Legends: Arceus",
		"base_stats": [
			100,
			100,
			125,
			110,
			50,
			50
		],
		"base_exp": 187,
		"growth_group": "medium",
		"ability": "叶绿素",
		"hidden_ability": "再生力",
		"can_fly": false,
		"evolves_from": 114,
		"evolution_condition": "在《传说 阿尔宙斯》中，学会原始之力后可选择进化。",
		"moves": [
			"rock_slide",
			"bulldoze",
			"aerial_ace",
			"sludge_bomb"
		],
		"secondary_ability": "叶子防守",
		"learn": [
			"招式教导（LA）",
			"招式教导（LA）",
			"招式教导（LA）",
			"Lv.52"
		]
	},
	{
		"id": 466,
		"name": "电击魔兽",
		"form": 0,
		"types": [
			"electric"
		],
		"stage": 3,
		"version": "Scarlet/Violet",
		"base_stats": [
			75,
			123,
			67,
			95,
			85,
			95
		],
		"base_exp": 270,
		"growth_group": "medium",
		"ability": "电气引擎",
		"hidden_ability": "干劲",
		"can_fly": false,
		"evolves_from": 125,
		"evolution_condition": "电击兽携带电力增幅器进行通讯交换。",
		"moves": [
			"thunder",
			"ice_punch",
			"low_sweep",
			"earthquake"
		],
		"learn": [
			"Lv.58",
			"TM（SV）",
			"TM（SV）",
			"TM（SV）"
		]
	},
	{
		"id": 467,
		"name": "鸭嘴炎兽",
		"form": 0,
		"types": [
			"fire"
		],
		"stage": 3,
		"version": "Scarlet/Violet",
		"base_stats": [
			75,
			95,
			67,
			125,
			95,
			83
		],
		"base_exp": 270,
		"growth_group": "medium",
		"ability": "火焰之躯",
		"hidden_ability": "干劲",
		"can_fly": false,
		"evolves_from": 126,
		"evolution_condition": "鸭嘴火兽携带熔岩增幅器进行通讯交换。",
		"moves": [
			"heat_wave",
			"flare_blitz",
			"thunder_punch",
			"psychic"
		],
		"learn": [
			"TM（SV）",
			"TM（SV）",
			"TM（SV）",
			"TM（SV）"
		]
	},
	{
		"id": 470,
		"name": "叶伊布",
		"form": 0,
		"types": [
			"grass"
		],
		"stage": 2,
		"version": "Scarlet/Violet",
		"base_stats": [
			65,
			110,
			130,
			60,
			65,
			95
		],
		"base_exp": 184,
		"growth_group": "medium",
		"ability": "叶子防守",
		"hidden_ability": "叶绿素",
		"can_fly": false,
		"evolves_from": 133,
		"evolution_condition": "对伊布使用叶之石。",
		"moves": [
			"leaf_blade",
			"x_scissor",
			"seed_bomb",
			"razor_leaf"
		],
		"learn": [
			"Lv.50",
			"TM（SV）",
			"TM（SV）",
			"Lv.1"
		]
	},
	{
		"id": 471,
		"name": "冰伊布",
		"form": 0,
		"types": [
			"ice"
		],
		"stage": 2,
		"version": "Scarlet/Violet",
		"base_stats": [
			65,
			60,
			110,
			130,
			95,
			65
		],
		"base_exp": 184,
		"growth_group": "medium",
		"ability": "雪隐",
		"hidden_ability": "冰冻之躯",
		"can_fly": false,
		"evolves_from": 133,
		"evolution_condition": "对伊布使用冰之石。",
		"moves": [
			"ice_beam",
			"blizzard",
			"snowscape",
			"ice_shard"
		],
		"learn": [
			"TM（SV）",
			"Lv.50",
			"Lv.35",
			"Lv.20"
		]
	},
	{
		"id": 474,
		"name": "多边兽Ｚ",
		"form": 0,
		"types": [
			"normal"
		],
		"stage": 3,
		"version": "Scarlet/Violet",
		"base_stats": [
			85,
			80,
			70,
			135,
			75,
			90
		],
		"base_exp": 268,
		"growth_group": "medium",
		"ability": "适应力",
		"hidden_ability": "分析",
		"can_fly": false,
		"evolves_from": 233,
		"evolution_condition": "多边兽Ⅱ携带升级数据进行通讯交换。",
		"moves": [
			"dark_pulse",
			"psyshock",
			"thunder",
			"shadow_ball"
		],
		"secondary_ability": "下载",
		"learn": [
			"TM（SV）",
			"TM（SV）",
			"TM（SV）",
			"TM（SV）"
		]
	},
	{
		"id": 700,
		"name": "仙子伊布",
		"form": 0,
		"types": [
			"fairy"
		],
		"stage": 2,
		"version": "Scarlet/Violet",
		"base_stats": [
			95,
			65,
			65,
			110,
			130,
			60
		],
		"base_exp": 184,
		"growth_group": "medium",
		"ability": "迷人之躯",
		"hidden_ability": "妖精皮肤",
		"can_fly": false,
		"evolves_from": 133,
		"evolution_condition": "伊布亲密度达到160以上，学会妖精属性招式后提升等级。",
		"moves": [
			"play_rough",
			"disarming_voice",
			"dazzling_gleam",
			"shadow_ball"
		],
		"learn": [
			"TM（SV）",
			"Lv.1",
			"TM（SV）",
			"TM（SV）"
		]
	},
	{
		"id": 863,
		"name": "喵头目",
		"form": 0,
		"types": [
			"steel"
		],
		"stage": 2,
		"version": "Scarlet/Violet",
		"base_stats": [
			70,
			110,
			100,
			50,
			60,
			50
		],
		"base_exp": 154,
		"growth_group": "medium",
		"ability": "战斗盔甲",
		"hidden_ability": "钢之意志",
		"can_fly": false,
		"evolves_from": 52,
		"evolution_condition": "伽勒尔形态喵喵达到Lv.28后提升等级。",
		"moves": [
			"metal_claw",
			"close_combat",
			"iron_head",
			"hone_claws"
		],
		"secondary_ability": "硬爪",
		"evolution_parent_form": "必须是伽勒尔形态喵喵",
		"learn": [
			"Lv.16",
			"TM（SV）",
			"Lv.1",
			"Lv.1"
		]
	},
	{
		"id": 865,
		"name": "葱游兵",
		"form": 0,
		"types": [
			"fighting"
		],
		"stage": 2,
		"version": "Sword/Shield",
		"base_stats": [
			62,
			135,
			95,
			68,
			82,
			65
		],
		"base_exp": 177,
		"growth_group": "medium",
		"ability": "不屈之心",
		"hidden_ability": "胆量",
		"can_fly": false,
		"evolves_from": 83,
		"evolution_condition": "伽勒尔形态大葱鸭在一场战斗中命中3次会心一击。",
		"moves": [
			"leaf_blade",
			"close_combat",
			"poison_jab",
			"knock_off"
		],
		"evolution_parent_form": "必须是伽勒尔形态大葱鸭",
		"learn": [
			"Lv.55",
			"TM（SWSH）",
			"TM（SWSH）",
			"Lv.30"
		]
	},
	{
		"id": 900,
		"name": "劈斧螳螂",
		"form": 0,
		"types": [
			"bug",
			"rock"
		],
		"stage": 2,
		"version": "Scarlet/Violet",
		"base_stats": [
			70,
			135,
			95,
			45,
			70,
			85
		],
		"base_exp": 175,
		"growth_group": "medium",
		"ability": "虫之预感",
		"hidden_ability": "锋锐",
		"can_fly": false,
		"evolves_from": 123,
		"evolution_condition": "在《传说 阿尔宙斯》中对洗翠形态飞天螳螂使用黑奇石。",
		"moves": [
			"rock_slide",
			"rock_blast",
			"rock_tomb",
			"slash"
		],
		"secondary_ability": "强行",
		"evolution_parent_form": "必须是洗翠形态飞天螳螂",
		"evolution_version": "Legends: Arceus",
		"learn": [
			"Lv.36",
			"TM（SV）",
			"TM（SV）",
			"Lv.24"
		]
	},
	{
		"id": 979,
		"name": "弃世猴",
		"form": 0,
		"types": [
			"fighting",
			"ghost"
		],
		"stage": 3,
		"version": "Scarlet/Violet",
		"base_stats": [
			110,
			115,
			80,
			50,
			90,
			90
		],
		"base_exp": 268,
		"growth_group": "medium",
		"ability": "干劲",
		"hidden_ability": "不服输",
		"can_fly": false,
		"evolves_from": 57,
		"evolution_condition": "掌握愤怒之拳并在战斗中成功使用20次后提升等级。",
		"moves": [
			"shadow_claw",
			"cross_chop",
			"seed_bomb",
			"low_sweep"
		],
		"secondary_ability": "精神力",
		"learn": [
			"TM（SV）",
			"Lv.22",
			"TM（SV）",
			"TM（SV）"
		]
	}
]
